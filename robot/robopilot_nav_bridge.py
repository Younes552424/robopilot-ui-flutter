#!/usr/bin/env python3
"""RoboPilot navigation bridge (ROS 2, rclpy).

Lets the Flutter app (through rosbridge) SEE the map the robot built (SLAM),
SEE where the robot is, and SEND IT TO A POINT (Nav2). It does not do SLAM or
path planning itself: the robot's own SLAM + Nav2 stack does that. This node only
translates between that stack and small JSON messages the phone can handle.

Node -> app (all std_msgs/String carrying JSON):
  /robopilot/map  (every 2 s)  {"w","h","res","ox","oy","frame","data"}
        data = w*h characters, row-major, row 0 = BOTTOM of the map (y = oy).
        '#' occupied, '.' free, '?' unknown. Cell (i, j) centre in map frame:
        x = ox + (i + 0.5) * res,  y = oy + (j + 0.5) * res.
  /robopilot/pose (5 Hz)       {"x","y","yaw"}  robot pose in the map frame (metres, rad)
  /robopilot/nav_status (5 Hz) {"state","distance_remaining"}
        state: idle | navigating | canceling | succeeded | canceled | failed | rejected | error

App -> node:
  /robopilot/goal  {"x": 1.5, "y": -0.5, "yaw": 0.0}   go there
  /robopilot/goal  {"cancel": true}                    cancel the current goal

Run (on the robot, after its SLAM/navigation launch is running):
    python3 robopilot_nav_bridge.py --ros-args -p base_frame:=base_footprint
"""
import json
import math

import rclpy
from action_msgs.msg import GoalStatus
from nav_msgs.msg import OccupancyGrid
from rclpy.node import Node
from rclpy.qos import DurabilityPolicy, QoSProfile, ReliabilityPolicy
from std_msgs.msg import String
from tf2_ros import Buffer, TransformException, TransformListener

try:
    from rclpy.action import ActionClient
    from nav2_msgs.action import NavigateToPose
except ImportError:  # nav2_msgs not installed
    ActionClient = None
    NavigateToPose = None


def downsample_map(data, width, height, max_px=120):
    """Shrink an occupancy grid so its longest side is <= max_px cells.
    Returns (w2, h2, factor, chars). A block is '#' if ANY cell is occupied (>=65),
    else '.' if any cell is free (0), else '?'. Row 0 is the bottom row."""
    factor = max(1, math.ceil(max(width, height) / max_px))
    w2 = math.ceil(width / factor)
    h2 = math.ceil(height / factor)
    out = []
    for by in range(h2):
        for bx in range(w2):
            occ = free = False
            for y in range(by * factor, min((by + 1) * factor, height)):
                base = y * width
                for x in range(bx * factor, min((bx + 1) * factor, width)):
                    v = data[base + x]
                    if v >= 65:
                        occ = True
                    elif v == 0:
                        free = True
            out.append("#" if occ else ("." if free else "?"))
    return w2, h2, factor, "".join(out)


def yaw_to_quaternion(yaw):
    return (0.0, 0.0, math.sin(yaw / 2.0), math.cos(yaw / 2.0))


def quaternion_to_yaw(x, y, z, w):
    return math.atan2(2.0 * (w * z + x * y), 1.0 - 2.0 * (y * y + z * z))


class NavBridge(Node):
    def __init__(self):
        super().__init__("robopilot_nav_bridge")
        self.declare_parameter("map_topic", "/map")
        self.declare_parameter("map_qos_transient", True)   # set False if /map never arrives
        self.declare_parameter("map_frame", "map")
        self.declare_parameter("base_frame", "base_footprint")  # CHECK on the robot
        self.declare_parameter("action_name", "navigate_to_pose")
        self.declare_parameter("goal_topic", "/robopilot/goal")
        self.declare_parameter("map_out", "/robopilot/map")
        self.declare_parameter("pose_out", "/robopilot/pose")
        self.declare_parameter("status_out", "/robopilot/nav_status")
        self.declare_parameter("map_max_px", 120)
        p = self.get_parameter
        self.map_frame = p("map_frame").value
        self.base_frame = p("base_frame").value
        self.max_px = int(p("map_max_px").value)

        durability = (DurabilityPolicy.TRANSIENT_LOCAL if p("map_qos_transient").value
                      else DurabilityPolicy.VOLATILE)
        map_qos = QoSProfile(depth=1, durability=durability,
                             reliability=ReliabilityPolicy.RELIABLE)
        self.create_subscription(OccupancyGrid, p("map_topic").value, self.on_map, map_qos)
        self.create_subscription(String, p("goal_topic").value, self.on_goal, 10)
        self.map_pub = self.create_publisher(String, p("map_out").value, 1)
        self.pose_pub = self.create_publisher(String, p("pose_out").value, 10)
        self.status_pub = self.create_publisher(String, p("status_out").value, 10)

        self.tf_buffer = Buffer()
        self.tf_listener = TransformListener(self.tf_buffer, self)

        self.client = None
        if ActionClient is not None and NavigateToPose is not None:
            self.client = ActionClient(self, NavigateToPose, p("action_name").value)
        else:
            self.get_logger().error("nav2_msgs not found: goals disabled (map/pose still work)")

        self.map_json = None
        self.goal_handle = None
        self.state = "idle" if self.client else "error"
        self.dist = None
        self.create_timer(0.2, self.on_fast_timer)
        self.create_timer(2.0, self.on_slow_timer)
        self.get_logger().info("Nav bridge ready (map -> JSON, pose from TF, goals -> Nav2)")

    # ---------- map ----------
    def on_map(self, msg):
        info = msg.info
        w2, h2, factor, chars = downsample_map(
            msg.data, info.width, info.height, self.max_px)
        self.map_json = json.dumps({
            "w": w2, "h": h2, "res": round(info.resolution * factor, 4),
            "ox": round(info.origin.position.x, 3),
            "oy": round(info.origin.position.y, 3),
            "frame": self.map_frame, "data": chars,
        })
        self.publish_map()

    def publish_map(self):
        if self.map_json is not None:
            self.map_pub.publish(String(data=self.map_json))

    def on_slow_timer(self):
        self.publish_map()
        if self.map_json is None:
            self.get_logger().warn(
                "No /map received yet (is SLAM/navigation running? try -p map_qos_transient:=false)",
                throttle_duration_sec=10.0)

    # ---------- pose + status ----------
    def on_fast_timer(self):
        try:
            t = self.tf_buffer.lookup_transform(
                self.map_frame, self.base_frame, rclpy.time.Time())
            q = t.transform.rotation
            self.pose_pub.publish(String(data=json.dumps({
                "x": round(t.transform.translation.x, 3),
                "y": round(t.transform.translation.y, 3),
                "yaw": round(quaternion_to_yaw(q.x, q.y, q.z, q.w), 3),
            })))
        except TransformException:
            pass  # no transform yet (localisation not ready)
        self.status_pub.publish(String(data=json.dumps({
            "state": self.state,
            "distance_remaining": None if self.dist is None else round(self.dist, 2),
        })))

    # ---------- goals ----------
    def on_goal(self, msg):
        try:
            data = json.loads(msg.data)
            if data.get("cancel"):
                self.cancel_goal()
                return
            x, y = float(data["x"]), float(data["y"])
            yaw = float(data.get("yaw", 0.0))
        except (ValueError, KeyError, TypeError) as exc:
            self.get_logger().warn(f"Ignoring bad goal {msg.data!r}: {exc}")
            return
        self.send_goal(x, y, yaw)

    def send_goal(self, x, y, yaw):
        if self.client is None:
            self.state = "error"
            return
        if not self.client.server_is_ready():
            self.get_logger().warn("Nav2 action server not available (is navigation running?)")
            self.state = "error"
            return
        goal = NavigateToPose.Goal()
        goal.pose.header.frame_id = self.map_frame
        goal.pose.header.stamp = self.get_clock().now().to_msg()
        goal.pose.pose.position.x = x
        goal.pose.pose.position.y = y
        (goal.pose.pose.orientation.x, goal.pose.pose.orientation.y,
         goal.pose.pose.orientation.z, goal.pose.pose.orientation.w) = yaw_to_quaternion(yaw)
        self.get_logger().info(f"Goal -> x={x:.2f} y={y:.2f} yaw={yaw:.2f}")
        self.state = "navigating"
        self.dist = None
        fut = self.client.send_goal_async(goal, feedback_callback=self.on_feedback)
        fut.add_done_callback(self.on_goal_response)

    def on_goal_response(self, fut):
        handle = fut.result()
        if not handle.accepted:
            self.state = "rejected"
            self.get_logger().warn("Goal rejected by Nav2")
            return
        self.goal_handle = handle
        handle.get_result_async().add_done_callback(self.on_result)

    def on_feedback(self, fb_msg):
        self.dist = float(fb_msg.feedback.distance_remaining)

    def on_result(self, fut):
        status = fut.result().status
        if status == GoalStatus.STATUS_SUCCEEDED:
            self.state = "succeeded"
        elif status == GoalStatus.STATUS_CANCELED:
            self.state = "canceled"
        else:
            self.state = "failed"
        self.goal_handle = None
        self.get_logger().info(f"Navigation finished: {self.state}")

    def cancel_goal(self):
        if self.goal_handle is not None:
            self.state = "canceling"
            self.goal_handle.cancel_goal_async()
            self.get_logger().info("Cancel requested")


def main():
    rclpy.init()
    node = NavBridge()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        try:
            node.cancel_goal()  # never leave the robot driving to a goal on exit
        except Exception:
            pass
        node.destroy_node()
        if rclpy.ok():
            rclpy.shutdown()


if __name__ == "__main__":
    main()
