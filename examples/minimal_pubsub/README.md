# Minimal PubSub Example

This package provides a standardized, minimal publisher and subscriber verification pair for ROS 2 Humble.

## Building the Package

From your ROS 2 workspace root (e.g. `~/ros2_ws`):

```bash
# Source ROS 2 base environment
source /opt/ros/humble/setup.bash

# Build the package
colcon build --packages-select minimal_pubsub --symlink-install

# Source the overlay
source install/setup.bash
```

## Running the Nodes

### Terminal 1: Publisher
```bash
source install/setup.bash
ros2 run minimal_pubsub talker
```

### Terminal 2: Subscriber
```bash
source install/setup.bash
ros2 run minimal_pubsub listener
```
