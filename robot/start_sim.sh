#!/usr/bin/env bash
# RoboPilot - start the whole SIMULATION in one go (turtlesim + rosbridge + fake LiDAR + node).
# Usage (in WSL):  bash start_sim.sh      Stop everything with Ctrl+C.
# Then run the app:  flutter run -d chrome   (Settings: host localhost, port 9090, Réel)

source /opt/ros/humble/setup.bash
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/4] Cleaning old processes..."
pkill -f turtlesim_node 2>/dev/null
pkill -f robopilot_node 2>/dev/null
pkill -f fake_scan 2>/dev/null
pkill -f rosbridge 2>/dev/null
ros2 daemon stop >/dev/null 2>&1
sleep 1

trap 'echo; echo "Stopping everything..."; kill $(jobs -p) 2>/dev/null; exit 0' INT TERM EXIT

echo "[2/4] Starting turtlesim, rosbridge (log: /tmp/rosbridge.log) and fake LiDAR..."
ros2 run turtlesim turtlesim_node &
ros2 launch rosbridge_server rosbridge_websocket_launch.xml > /tmp/rosbridge.log 2>&1 &
python3 "$DIR/fake_scan.py" &
sleep 4

echo "[3/4] Starting the RoboPilot node (obstacle guard ON)..."
echo "[4/4] Ready. Use the app now. Ctrl+C here stops everything."
echo "      Obstacle test:  ros2 param set /fake_scan front_distance 0.2   (back to 2.0 to clear)"
python3 "$DIR/robopilot_node.py" --ros-args \
  -p cmd_vel_topic:=/turtle1/cmd_vel \
  -p max_linear:=2.0 -p max_angular:=2.0
