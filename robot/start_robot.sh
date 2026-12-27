#!/usr/bin/env bash
# RoboPilot - start rosbridge + the command node ON THE REAL ROBOT.
# Usage (on the robot):  bash start_robot.sh <velocity-topic> [scan-topic]
#   e.g.  bash start_robot.sh /cmd_vel /scan
# FIRST: wheels OFF THE GROUND. Fill in the topics from ROBOT_DAY.md sections 3 and 7.
# Stop with Ctrl+C (the node sends zero velocity before exiting).
#
# If Hiwonder needs its own workspace sourced for their messages/drivers, add that line here too
# (CHECK their docs), for example:  source ~/ros2_ws/install/setup.bash

VEL_TOPIC="${1:?Give the velocity topic, e.g. /cmd_vel}"
SCAN_TOPIC="${2:-/scan}"
SPEED_CAP="${SPEED_CAP:-30}"       # hard speed cap in percent (raise only when sure)
STRAFE="${STRAFE:-false}"          # true = Gauche/Droite move sideways (mecanum)

source /opt/ros/${ROS_DISTRO:-humble}/setup.bash
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

pkill -f robopilot_node 2>/dev/null
pkill -f rosbridge 2>/dev/null
sleep 1
trap 'echo; echo "Stopping..."; kill $(jobs -p) 2>/dev/null; exit 0' INT TERM EXIT

echo "Starting rosbridge (log: /tmp/rosbridge.log)..."
ros2 launch rosbridge_server rosbridge_websocket_launch.xml > /tmp/rosbridge.log 2>&1 &
sleep 4

echo "Starting node: velocity=$VEL_TOPIC scan=$SCAN_TOPIC cap=${SPEED_CAP}% strafe=$STRAFE"
echo "App: Settings -> host <this robot's IP>, port 9090, Réel."
python3 "$DIR/robopilot_node.py" --ros-args \
  -p cmd_vel_topic:="$VEL_TOPIC" \
  -p scan_topic:="$SCAN_TOPIC" \
  -p speed_cap_pct:="$SPEED_CAP" \
  -p strafe:="$STRAFE" \
  -p max_linear:=0.2 -p max_angular:=0.8
