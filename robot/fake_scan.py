#!/usr/bin/env python3
"""Fake 360-degree LiDAR for testing without the robot.

Publishes sensor_msgs/LaserScan on /scan: walls ~3 m away everywhere, and an
object straight ahead at `front_distance` metres.

    python3 fake_scan.py
    ros2 param set /fake_scan front_distance 0.2     # obstacle 20 cm ahead
    ros2 param set /fake_scan front_distance 2.0     # clear again
"""
import math

import rclpy
from rclpy.node import Node
from rclpy.qos import qos_profile_sensor_data
from sensor_msgs.msg import LaserScan


class FakeScan(Node):
    def __init__(self):
        super().__init__("fake_scan")
        self.declare_parameter("front_distance", 2.0)
        self.pub = self.create_publisher(LaserScan, "/scan", qos_profile_sensor_data)
        self.create_timer(0.1, self.tick)

    def tick(self):
        n = 360
        msg = LaserScan()
        msg.header.stamp = self.get_clock().now().to_msg()
        msg.header.frame_id = "laser"
        msg.angle_min = -math.pi
        msg.angle_max = math.pi
        msg.angle_increment = 2 * math.pi / n
        msg.range_min = 0.12
        msg.range_max = 12.0
        front = float(self.get_parameter("front_distance").value)
        ranges = []
        for i in range(n):
            a = msg.angle_min + i * msg.angle_increment
            ranges.append(front if abs(a) < math.radians(20) else 3.0)
        msg.ranges = ranges
        self.pub.publish(msg)


def main():
    rclpy.init()
    node = FakeScan()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        if rclpy.ok():
            rclpy.shutdown()


if __name__ == "__main__":
    main()
