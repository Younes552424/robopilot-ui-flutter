#!/usr/bin/env python3
"""RoboPilot bridge node (ROS 2, rclpy) - v2 with LiDAR.

Receives simple JSON commands from the Flutter app (through rosbridge), turns
them into geometry_msgs/Twist velocity commands, and uses the robot's 2D LiDAR
(sensor_msgs/LaserScan) for an obstacle guard + a compact radar feed for the app.

App -> /robopilot/command (std_msgs/String), JSON examples:
    {"direction": "Avancer",  "speed": 25, "safe_mode": true}
    {"direction": "Gauche",   "speed": 30}
    {"direction": "STOP"}
    {"direction": "Reprendre"}

Node -> /robopilot/scan (std_msgs/String, ~5 Hz), JSON:
    {"n": 36, "bins": [1.2, null, ...], "front": 0.8, "blocked": false, "stopped": false}
    bins[0] = straight ahead, then counter-clockwise (bins[9] = left, bins[18] = behind,
    bins[27] = right). Values are metres, null = nothing seen in that 10-degree sector.

Safety built into this node (independent of the phone):
  * speed_cap_pct: hard cap set on the robot side (default 100).
  * safe_mode=true in a message caps the speed at 40 %.
  * Watchdog: no movement command for timeout_s -> ONE zero velocity, then silence.
    The app must resend the direction every 100-200 ms while a button is held.
  * STOP publishes zero at once and ignores directions until "Reprendre".
  * LiDAR guard: moving toward an obstacle closer than stop_dist -> zero velocity.
    If no scan data is received, the guard is OFF (a warning is logged).
  * On shutdown (Ctrl+C) it publishes zero.

Run (no colcon package needed):
    python3 robopilot_node.py
Test with turtlesim (no LiDAR) or with fake_scan.py:
    python3 robopilot_node.py --ros-args -p cmd_vel_topic:=/turtle1/cmd_vel
"""
import json
import math

import rclpy
from geometry_msgs.msg import Twist
from rclpy.node import Node
from rclpy.qos import qos_profile_sensor_data
from sensor_msgs.msg import LaserScan
from std_msgs.msg import String

SAFE_MODE_MAX_PCT = 40
N_BINS = 36  # 10 degrees per sector


def command_to_velocity(direction, speed_pct, max_linear, max_angular, strafe):
    """Pure function (easy to test). Returns (linear_x, linear_y, angular_z),
    or None if the direction is not a movement direction.

    ROS convention: +x forward, +y left, +angular_z = turn left (counter-clockwise).
    """
    ratio = max(0, min(100, speed_pct)) / 100.0
    lin = ratio * max_linear
    ang = ratio * max_angular
    d = direction.strip().lower()
    if d == "avancer":
        return (lin, 0.0, 0.0)
    if d == "reculer":
        return (-lin, 0.0, 0.0)
    if d == "gauche":
        return (0.0, lin, 0.0) if strafe else (0.0, 0.0, ang)
    if d == "droite":
        return (0.0, -lin, 0.0) if strafe else (0.0, 0.0, -ang)
    return None


def scan_to_bins(ranges, angle_min, angle_increment, range_min, range_max,
                 n_bins=N_BINS, angle_offset_rad=0.0):
    """Down-sample a LaserScan into n_bins sectors (nearest valid distance in each).
    Bin 0 is centred on the front (angle 0 after offset); bins go counter-clockwise.
    Returns a list of metres, None where nothing valid was seen."""
    bins = [None] * n_bins
    width = 2 * math.pi / n_bins
    for i, r in enumerate(ranges):
        if not math.isfinite(r) or r < range_min or r > range_max:
            continue
        a = angle_min + i * angle_increment + angle_offset_rad
        a = (a + width / 2) % (2 * math.pi)
        k = int(a // width) % n_bins
        if bins[k] is None or r < bins[k]:
            bins[k] = round(r, 2)
    return bins


def sector_min(bins, center, half):
    """Nearest distance in bins center-half .. center+half (wraps around)."""
    n = len(bins)
    vals = [bins[(center + k) % n] for k in range(-half, half + 1)]
    vals = [v for v in vals if v is not None]
    return min(vals) if vals else None


def obstacle_in_motion_direction(bins, velocity, stop_dist, half=3):
    """True if the robot is translating toward something closer than stop_dist."""
    n = len(bins)
    lx, ly, _ = velocity
    if lx > 0:
        center = 0
    elif lx < 0:
        center = n // 2
    elif ly > 0:
        center = n // 4
    elif ly < 0:
        center = 3 * n // 4
    else:
        return False  # pure rotation: no translation guard
    d = sector_min(bins, center, half)
    return d is not None and d < stop_dist


class RoboPilotBridge(Node):
    def __init__(self):
        super().__init__("robopilot_bridge")
        self.declare_parameter("cmd_vel_topic", "/cmd_vel")   # CHECK on the robot
        self.declare_parameter("scan_topic", "/scan")         # CHECK on the robot
        self.declare_parameter("command_topic", "/robopilot/command")
        self.declare_parameter("radar_topic", "/robopilot/scan")
        self.declare_parameter("max_linear", 0.2)      # m/s at 100 %
        self.declare_parameter("max_angular", 0.8)     # rad/s at 100 %
        self.declare_parameter("strafe", False)        # True: Gauche/Droite = sideways (mecanum)
        self.declare_parameter("speed_cap_pct", 100)   # hard cap on the robot side
        self.declare_parameter("timeout_s", 0.5)
        self.declare_parameter("rate_hz", 10.0)
        self.declare_parameter("lidar_guard", True)
        self.declare_parameter("stop_dist", 0.30)      # metres
        self.declare_parameter("min_valid_m", 0.12)    # ignore hits on the robot's own body
        self.declare_parameter("scan_angle_offset_deg", 0.0)  # if the LiDAR is mounted rotated
        self.declare_parameter("radar_rate_hz", 5.0)

        p = self.get_parameter
        self.max_linear = float(p("max_linear").value)
        self.max_angular = float(p("max_angular").value)
        self.strafe = bool(p("strafe").value)
        self.cap = int(p("speed_cap_pct").value)
        self.timeout = float(p("timeout_s").value)
        self.guard = bool(p("lidar_guard").value)
        self.stop_dist = float(p("stop_dist").value)
        self.min_valid = float(p("min_valid_m").value)
        self.angle_offset = math.radians(float(p("scan_angle_offset_deg").value))
        self.radar_period = 1.0 / float(p("radar_rate_hz").value)

        self.pub = self.create_publisher(Twist, p("cmd_vel_topic").value, 10)
        self.radar_pub = self.create_publisher(String, p("radar_topic").value, 10)
        self.create_subscription(String, p("command_topic").value, self.on_command, 10)
        # LaserScan is usually published BEST_EFFORT: use the sensor-data QoS,
        # otherwise a default (reliable) subscriber receives nothing.
        self.create_subscription(
            LaserScan, p("scan_topic").value, self.on_scan, qos_profile_sensor_data
        )
        self.create_timer(1.0 / float(p("rate_hz").value), self.on_timer)
        self.create_timer(2.0, self.check_scan_alive)

        self.target = (0.0, 0.0, 0.0)
        self.stopped = False
        self.moving = False
        self.blocked = False
        self.bins = None
        self.front = None
        self.scan_time = None
        self.last_radar = self.get_clock().now()
        self.last_cmd = self.get_clock().now()
        self.get_logger().info(
            f"Ready. cmd_vel -> {p('cmd_vel_topic').value}, "
            f"scan <- {p('scan_topic').value}, commands <- {p('command_topic').value}"
        )

    # ---------- publishing ----------
    def publish_velocity(self, v):
        msg = Twist()
        msg.linear.x, msg.linear.y, msg.angular.z = v
        self.pub.publish(msg)

    def publish_zero(self):
        self.publish_velocity((0.0, 0.0, 0.0))

    # ---------- LiDAR ----------
    def on_scan(self, msg):
        self.bins = scan_to_bins(
            msg.ranges, msg.angle_min, msg.angle_increment,
            max(msg.range_min, self.min_valid), msg.range_max,
            N_BINS, self.angle_offset,
        )
        self.front = sector_min(self.bins, 0, 3)
        now = self.get_clock().now()
        self.scan_time = now
        if (now - self.last_radar).nanoseconds / 1e9 >= self.radar_period:
            self.last_radar = now
            out = String()
            out.data = json.dumps({
                "n": N_BINS, "bins": self.bins, "front": self.front,
                "blocked": self.blocked, "stopped": self.stopped,
            })
            self.radar_pub.publish(out)

    def scan_is_fresh(self):
        if self.scan_time is None:
            return False
        return (self.get_clock().now() - self.scan_time).nanoseconds / 1e9 < 1.0

    def check_scan_alive(self):
        if self.guard and not self.scan_is_fresh():
            self.get_logger().warn(
                "No LiDAR data: obstacle guard is OFF (check scan_topic / QoS)",
                throttle_duration_sec=10.0,
            )

    # ---------- commands ----------
    def on_command(self, msg):
        try:
            data = json.loads(msg.data)
            direction = str(data["direction"])
            speed = int(data.get("speed", 0))
            safe = bool(data.get("safe_mode", False))
        except (ValueError, KeyError, TypeError) as exc:
            self.get_logger().warn(f"Ignoring bad command {msg.data!r}: {exc}")
            return

        d = direction.strip().lower()
        if d == "stop":
            self.stopped = True
            self.moving = False
            self.target = (0.0, 0.0, 0.0)
            self.publish_zero()
            self.get_logger().info("STOP")
            return
        if d == "reprendre":
            self.stopped = False
            self.get_logger().info("Reprendre")
            return
        if self.stopped:
            self.get_logger().warn("Stopped: ignoring direction (send Reprendre)")
            return

        speed = min(speed, self.cap)
        if safe:
            speed = min(speed, SAFE_MODE_MAX_PCT)
        vel = command_to_velocity(
            direction, speed, self.max_linear, self.max_angular, self.strafe
        )
        if vel is None:
            self.get_logger().warn(f"Unknown direction {direction!r}")
            return
        self.target = vel
        self.moving = True
        self.last_cmd = self.get_clock().now()

    def on_timer(self):
        if not self.moving:
            self.blocked = False
            return
        elapsed = (self.get_clock().now() - self.last_cmd).nanoseconds / 1e9
        if elapsed > self.timeout:
            self.publish_zero()
            self.moving = False
            self.blocked = False
            self.target = (0.0, 0.0, 0.0)
            self.get_logger().info("Watchdog: no command, stopped")
            return
        v = self.target
        if (self.guard and self.bins is not None and self.scan_is_fresh()
                and obstacle_in_motion_direction(self.bins, v, self.stop_dist)):
            if not self.blocked:
                self.get_logger().info("LiDAR guard: obstacle too close, blocking motion")
            self.blocked = True
            v = (0.0, 0.0, 0.0)
        else:
            self.blocked = False
        self.publish_velocity(v)


def main():
    rclpy.init()
    node = RoboPilotBridge()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        try:
            node.publish_zero()
        except Exception:
            pass
        node.destroy_node()
        if rclpy.ok():
            rclpy.shutdown()


if __name__ == "__main__":
    main()
