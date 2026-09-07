#!/usr/bin/env bash
set -e

# Source official ROS 2 distribution environment
if [ -f "/opt/ros/humble/setup.bash" ]; then
    source "/opt/ros/humble/setup.bash"
fi

# Source local workspace overlay if built
if [ -f "/home/rosdev/ros2_ws/install/setup.bash" ]; then
    source "/home/rosdev/ros2_ws/install/setup.bash"
fi

exec "$@"
