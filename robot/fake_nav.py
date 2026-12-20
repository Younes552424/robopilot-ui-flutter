#!/usr/bin/env python3
"""Fake map + fake Nav2 for testing the app and robopilot_nav_bridge.py WITHOUT the robot.

Publishes:
  * /map (OccupancyGrid, transient local): a 6 x 6 m room with a box in it
  * TF map -> base_footprint (the fake robot's pose)
  * action server /navigate_to_pose (NavigateToPose): drives the fake robot in a
    STRAIGHT LINE to the goal at 0.3 m/s (no obstacle avoidance: it is a fake),
    with feedback and cancel support.

Needs: sudo apt install ros-<distro>-nav2-msgs   (small package)
Run:   python3 fake_nav.py
"""
import math
import time

import rclpy
from geometry_msgs.msg import TransformStamped
from nav2_msgs.action import NavigateToPose
from nav_msgs.msg import OccupancyGrid
from rclpy.action import ActionServer, CancelResponse, GoalResponse
from rclpy.callback_groups import ReentrantCallbackGroup
from rclpy.executors import MultiThreadedExecutor
from rclpy.node import Node
from rclpy.qos import DurabilityPolicy, QoSProfile, ReliabilityPolicy
from tf2_ros import TransformBroadcaster

SPEED = 0.3  # m/s


class FakeNav(Node):
    def __init__(self):
        super().__init__("fake_nav")
        cb = ReentrantCallbackGroup()
        qos = QoSProfile(depth=1, durability=DurabilityPolicy.TRANSIENT_LOCAL,
                         reliability=ReliabilityPolicy.RELIABLE)
        self.map_pub = self.create_publisher(OccupancyGrid, "/map", qos)
        self.tf = TransformBroadcaster(self)
        self.x, self.y, self.yaw = 0.0, 0.0, 0.0
        self.publish_map()
        self.create_timer(0.1, self.broadcast_tf, callback_group=cb)
        ActionServer(
            self, NavigateToPose, "navigate_to_pose", self.execute,
            goal_callback=lambda g: GoalResponse.ACCEPT,
            cancel_callback=lambda c: CancelResponse.ACCEPT,
            callback_group=cb,
        )
        self.get_logger().info("Fake map + fake Nav2 ready")

    def publish_map(self):
        w = h = 120
        m = OccupancyGrid()
        m.header.frame_id = "map"
        m.header.stamp = self.get_clock().now().to_msg()
        m.info.resolution = 0.05
        m.info.width, m.info.height = w, h
        m.info.origin.position.x = -3.0
        m.info.origin.position.y = -3.0
        m.info.origin.orientation.w = 1.0
        data = []
        for j in range(h):
            for i in range(w):
                wall = i in (0, w - 1) or j in (0, h - 1)
                box = 70 <= i < 85 and 60 <= j < 90
                data.append(100 if (wall or box) else 0)
        m.data = data
        self.map_pub.publish(m)

    def broadcast_tf(self):
        t = TransformStamped()
        t.header.stamp = self.get_clock().now().to_msg()
        t.header.frame_id = "map"
        t.child_frame_id = "base_footprint"
        t.transform.translation.x = self.x
        t.transform.translation.y = self.y
        t.transform.rotation.z = math.sin(self.yaw / 2.0)
        t.transform.rotation.w = math.cos(self.yaw / 2.0)
        self.tf.sendTransform(t)

    def execute(self, goal_handle):
        gx = goal_handle.request.pose.pose.position.x
        gy = goal_handle.request.pose.pose.position.y
        self.get_logger().info(f"Fake nav: going to ({gx:.2f}, {gy:.2f})")
        fb = NavigateToPose.Feedback()
        while True:
            if goal_handle.is_cancel_requested:
                goal_handle.canceled()
                self.get_logger().info("Fake nav: canceled")
                return NavigateToPose.Result()
            dx, dy = gx - self.x, gy - self.y
            dist = math.hypot(dx, dy)
            if dist < 0.05:
                break
            step = min(SPEED * 0.1, dist)
            self.yaw = math.atan2(dy, dx)
            self.x += step * dx / dist
            self.y += step * dy / dist
            fb.distance_remaining = float(dist)
            goal_handle.publish_feedback(fb)
            time.sleep(0.1)
        goal_handle.succeed()
        self.get_logger().info("Fake nav: arrived")
        return NavigateToPose.Result()


def main():
    rclpy.init()
    node = FakeNav()
    ex = MultiThreadedExecutor()
    ex.add_node(node)
    try:
        ex.spin()
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        if rclpy.ok():
            rclpy.shutdown()


if __name__ == "__main__":
    main()
