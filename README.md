# ROS 2 Clean Setup

<p align="center">
  <img src="https://img.shields.io/badge/ROS%202-Humble%20Hawksbill-blue?style=for-the-badge&logo=ros" alt="ROS 2 Humble">
  <img src="https://img.shields.io/badge/Ubuntu-22.04%20LTS-orange?style=for-the-badge&logo=ubuntu" alt="Ubuntu 22.04">
  <img src="https://img.shields.io/badge/Python-3.10%2B-green?style=for-the-badge&logo=python" alt="Python 3.10+">
  <img src="https://img.shields.io/badge/Docker-Ready-2496ED?style=for-the-badge&logo=docker" alt="Docker Ready">
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="License MIT">
  <img src="https://img.shields.io/badge/Build-Passing-brightgreen?style=for-the-badge" alt="Build Passing">
</p>

An enterprise-ready, fully idempotent setup toolkit and environment manager for **ROS 2 Humble Hawksbill** on **Ubuntu 22.04 LTS (Jammy Jellyfish)**. This repository provides automated bootstrap scripts, DDS middleware configuration, workspace scaffolding, containerization (with GUI/X11 pass-through), diagnostics tools, and a 100% offline automated test suite.

---

## Table of Contents
- [Architecture Overview](#architecture-overview)
- [Key Features](#key-features)
- [Repository Structure](#repository-structure)
- [Quickstart Guide](#quickstart-guide)
  - [1. Automated Host Installation](#1-automated-host-installation)
  - [2. Environment Configuration](#2-environment-configuration)
  - [3. Workspace Scaffolding](#3-workspace-scaffolding)
  - [4. Verification with Diagnostics](#4-verification-with-diagnostics)
- [Docker Development](#docker-development)
  - [Building and Running the Container](#building-and-running-the-container)
  - [GUI and RViz2 Pass-Through](#gui-and-rviz2-pass-through)
- [DDS Middleware & Network Optimization](#dds-middleware--network-optimization)
- [System Diagnostics Utility](#system-diagnostics-utility)
- [Safe Cleanup & Purge](#safe-cleanup--purge)
- [Testing](#testing)
- [Contributing & Community](#contributing--community)
- [License](#license)

---

## Architecture Overview

```mermaid
graph TD
    A[System / Host OS: Ubuntu 22.04] --> B[scripts/install_ros2_humble.sh]
    B --> C[/opt/ros/humble Base / Desktop]
    C --> D[scripts/configure_environment.sh]
    D --> E[DDS RMW Selection: CycloneDDS / FastDDS]
    D --> F[ROS_DOMAIN_ID & Localhost Isolation]
    D --> G[Productivity Aliases & Colcon Hooks]
    E --> H[scripts/setup_workspace.sh]
    F --> H
    H --> I[Standard Overlay Workspace: ros2_ws]
    I --> J[examples/minimal_pubsub]
    A --> K[scripts/diagnose_ros2.py]
    K --> L[Automated Health Checks & JSON Report]
    A --> M[docker/Dockerfile & docker-compose.yml]
    M --> I
```

---

## Key Features

- 🚀 **Automated & Idempotent Host Setup**: One-click installation of ROS 2 Humble Desktop, dev tools (`colcon`, `rosdep`, `vcstool`), official GPG keyrings, and UTF-8 locales.
- ⚙️ **Shell Environment Tuner**: Idempotent configuration of `~/.bashrc` / `~/.zshrc` managing `ROS_DOMAIN_ID`, `RMW_IMPLEMENTATION`, `ROS_LOCALHOST_ONLY`, and colcon auto-completions.
- 🛠️ **Overlay Workspace Scaffolder**: Standardized directory structure (`src/`, `.gitignore`, `build.sh`, `env.sh`) with `--symlink-install` configured out of the box.
- 🔍 **Python Diagnostic Engine**: Self-contained, zero-dependency diagnostic CLI (`scripts/diagnose_ros2.py`) offering human-readable terminal output and machine-readable JSON schemas.
- 🐳 **Docker & Docker Compose**: Full containerized development environment with non-root user setup and seamless X11/GUI passthrough for tools like RViz2 and Gazebo.
- 🧪 **Standard Minimal Nodes**: Verified example ROS 2 package (`examples/minimal_pubsub`) with a publisher and subscriber pair.
- 🛡️ **Automated Test Suite**: 20 unit tests covering script syntax, idempotency, diagnostics logic, package manifests, and container definitions.

---

## Repository Structure

```
ROS-2-Clean-Setup/
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── bug_report.md
│   │   ├── feature_request.md
│   │   └── config.yml
│   ├── pull_request_template.md
│   └── workflows/
│       └── ci.yml
├── docker/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── entrypoint.sh
├── examples/
│   └── minimal_pubsub/
│       ├── minimal_pubsub/
│       │   ├── __init__.py
│       │   ├── publisher_member_function.py
│       │   └── subscriber_member_function.py
│       ├── resource/
│       │   └── minimal_pubsub
│       ├── package.xml
│       ├── setup.cfg
│       ├── setup.py
│       └── README.md
├── scripts/
│   ├── cleanup_ros2.sh
│   ├── configure_environment.sh
│   ├── diagnose_ros2.py
│   ├── install_ros2_humble.sh
│   └── setup_workspace.sh
├── tests/
│   ├── __init__.py
│   └── test_ros2_setup.py
├── .gitignore
├── CODE_OF_CONDUCT.md
├── CONTRIBUTING.md
├── LICENSE
├── README.md
└── SECURITY.md
```

---

## Quickstart Guide

### 1. Automated Host Installation

Run the clean installer on Ubuntu 22.04 LTS:

```bash
# Clone the toolkit
git clone https://github.com/gbhanuvigneshnaidu29052002-droid/ROS-2-Clean-Setup.git
cd ROS-2-Clean-Setup

# Execute the installation script (Installs Desktop + Dev Tools by default)
./scripts/install_ros2_humble.sh

# Or install base packages for headless/embedded devices:
./scripts/install_ros2_humble.sh --base
```

### 2. Environment Configuration

Configure your shell profile with domain isolation, CycloneDDS, and robotics shortcuts:

```bash
./scripts/configure_environment.sh --domain-id 0 --rmw rmw_cyclonedds_cpp
source ~/.bashrc
```

#### Included Convenience Aliases

| Alias | Command Executed | Purpose |
| :--- | :--- | :--- |
| `cb` | `colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release` | Rapid iterative build |
| `cbs` | `colcon build --symlink-install --packages-select` | Selective package build |
| `sros` | `source /opt/ros/humble/setup.bash` | Source underlay base |
| `sws` | `source ./install/setup.bash` | Source overlay workspace |
| `roskill` | `killall -9 gzserver gzclient robot_state_publisher rviz2` | Clean stuck nodes |

### 3. Workspace Scaffolding

Scaffold a clean overlay workspace at `~/ros2_ws` with the example package:

```bash
./scripts/setup_workspace.sh --path ~/ros2_ws --with-example
cd ~/ros2_ws
./build.sh
source env.sh
```

### 4. Verification with Diagnostics

Verify that all components, filesystems, and DDS sockets are active:

```bash
python3 scripts/diagnose_ros2.py
```

Sample output:
```
======================================================================
              🔍 ROS 2 Clean Setup Diagnostic Report                  
======================================================================
Overall Status: ✓ PASS
Target Distribution: humble

[✓ PASS] Operating System: Ubuntu 22.04 (x86_64)
[✓ PASS] ROS 2 Filesystem: /opt/ros/humble (Setup bash: found)
       ros2 CLI: /opt/ros/humble/bin/ros2
[✓ PASS] Shell Environment: Sourced
[✓ PASS] Developer Tools: colcon: OK, rosdep: OK, vcs: OK, git: OK, python3: OK
[✓ PASS] RMW Middleware: Active: rmw_cyclonedds_cpp
[✓ PASS] Network Discovery: Multicast: Enabled
======================================================================
```

---

## Docker Development

For non-Ubuntu systems, CI runners, or sandboxed environments, run ROS 2 via Docker:

### Building and Running the Container

```bash
cd docker
docker-compose up -d
docker-compose exec ros2-dev bash
```

### GUI and RViz2 Pass-Through

Enable local X11 forwarding before launching GUI nodes:

```bash
# Allow local container connections to X server
xhost +local:docker

# Inside the container
rviz2
```

---

## DDS Middleware & Network Optimization

ROS 2 relies on DDS (Data Distribution Service). This toolkit supports switching between FastDDS and CycloneDDS:

```bash
# Switch to CycloneDDS (Recommended for multi-robot fleets and high stability)
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp

# Switch to FastDDS (Default in ROS 2 Humble)
export RMW_IMPLEMENTATION=rmw_fastrtps_cpp
```

### Recommended Network Settings for High-Bandwidth Sensors (LiDAR / Cameras)

Increase kernel socket receive buffers for high-rate sensor streams:

```bash
sudo sysctl -w net.core.rmem_max=2147483647
sudo sysctl -w net.core.rmem_default=2147483647
```

---

## System Diagnostics Utility

The `diagnose_ros2.py` utility can be run in automated scripts or pipelines:

```bash
# Human-readable output
python3 scripts/diagnose_ros2.py

# Verbose inspection details
python3 scripts/diagnose_ros2.py -v

# JSON output for CI / monitoring integrations
python3 scripts/diagnose_ros2.py --json

# Return non-zero exit code on failure
python3 scripts/diagnose_ros2.py --check-only
```

---

## Safe Cleanup & Purge

To safely clean caches, remove old build artifacts, or completely purge ROS 2:

```bash
# Clean user caches only (~/.ros, ~/.colcon, logs)
./scripts/cleanup_ros2.sh --cache-only

# Dry run to inspect actions without modifying system
./scripts/cleanup_ros2.sh --purge --dry-run

# Full system purge (removes apt packages, sources, and keys)
./scripts/cleanup_ros2.sh --purge
```

---

## Testing

Run the automated test suite locally:

```bash
python3 -m unittest discover -s tests -v
```

All 20 unit tests run 100% offline without modifying system files:
- Diagnostic validation functions
- Shell script syntax (`bash -n`)
- Environment configuration idempotency
- Workspace directory scaffolding
- ROS 2 `package.xml` specification conformance
- Docker and Docker Compose definitions

---

## Contributing & Community

Contributions, issue reports, and feature requests are warmly welcomed! Please review:
- [CONTRIBUTING.md](CONTRIBUTING.md) for contribution rules and development workflows.
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) for community standards.
- [SECURITY.md](SECURITY.md) for vulnerability reporting guidelines.

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

Maintained by **Bhanu Vignesh Naidu Ganeshna** ([gbhanuvigneshnaidu29052002-droid](https://github.com/gbhanuvigneshnaidu29052002-droid)).
