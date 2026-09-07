#!/usr/bin/env bash
# ==============================================================================
# ROS 2 Humble Clean Installation Script for Ubuntu 22.04 LTS (Jammy Jellyfish)
# Author: Bhanu Vignesh Naidu Ganeshna
# Description: Automated, idempotent installation of ROS 2 Humble Desktop & Dev Tools
# ==============================================================================

set -euo pipefail

# ANSI color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

INSTALL_TYPE="desktop" # default: desktop; can be overridden by argument "base"

if [[ "${1:-}" == "--base" ]]; then
    INSTALL_TYPE="base"
fi

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}        🚀 ROS 2 Humble Clean Installation & Setup Initializer        ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# 1. System Verification
echo -e "\n${YELLOW}[1/7] Verifying System Architecture and OS Distribution...${NC}"
if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    if [[ "${UBUNTU_CODENAME:-}" != "jammy" ]]; then
        echo -e "${RED}⚠️ Warning: This script is optimized for Ubuntu 22.04 (jammy). Detected: ${VERSION:-Unknown}.${NC}"
        echo -e "${YELLOW}Proceeding, but ensure repository compatibility.${NC}"
    else
        echo -e "${GREEN}✓ Verified Ubuntu 22.04 LTS (${UBUNTU_CODENAME}).${NC}"
    fi
else
    echo -e "${RED}❌ Error: /etc/os-release not found. Non-Linux/Non-Ubuntu environment.${NC}"
    exit 1
fi

# 2. Locale Configuration
echo -e "\n${YELLOW}[2/7] Configuring UTF-8 System Locale...${NC}"
sudo apt update -y
sudo apt install -y locales
sudo locale-gen en_US en_US.UTF-8
sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
export LANG=en_US.UTF-8
echo -e "${GREEN}✓ System locale configured to en_US.UTF-8.${NC}"

# 3. Enable Universe Repository & Install Prerequisite Utilities
echo -e "\n${YELLOW}[3/7] Enabling Ubuntu Universe Repository & Installing Key Utilities...${NC}"
sudo apt install -y software-properties-common curl gnupg lsb-release
sudo add-apt-repository -y universe
echo -e "${GREEN}✓ Universe repository enabled.${NC}"

# 4. Authorize ROS 2 Official GPG Key & APT Repository
echo -e "\n${YELLOW}[4/7] Setting Up ROS 2 GPG Key and APT Sources...${NC}"
sudo mkdir -p /etc/apt/keyrings
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null
echo -e "${GREEN}✓ ROS 2 APT repository successfully added.${NC}"

# 5. Package Installation
echo -e "\n${YELLOW}[5/7] Installing ROS 2 Packages (Target: ros-humble-${INSTALL_TYPE})...${NC}"
sudo apt update -y

if [[ "${INSTALL_TYPE}" == "desktop" ]]; then
    sudo apt install -y ros-humble-desktop
else
    sudo apt install -y ros-humble-ros-base
fi

# Install developer tools (colcon, rosdep, vcstool, git)
sudo apt install -y ros-dev-tools python3-colcon-common-extensions python3-rosdep python3-pip
echo -e "${GREEN}✓ ROS 2 Humble packages and developer tools installed successfully.${NC}"

# 6. Initialize & Update rosdep
echo -e "\n${YELLOW}[6/7] Initializing and Updating rosdep Database...${NC}"
if [[ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]]; then
    sudo rosdep init || true
fi
rosdep update
echo -e "${GREEN}✓ rosdep database updated.${NC}"

# 7. Environment Sourcing & Shell Configuration
echo -e "\n${YELLOW}[7/7] Configuring Shell Environment (~/.bashrc)...${NC}"
SOURCE_LINE="source /opt/ros/humble/setup.bash"
if ! grep -Fxq "${SOURCE_LINE}" "${HOME}/.bashrc"; then
    echo "" >> "${HOME}/.bashrc"
    echo "# ROS 2 Humble Automatic Environment Sourcing" >> "${HOME}/.bashrc"
    echo "${SOURCE_LINE}" >> "${HOME}/.bashrc"
    echo "export ROS_DOMAIN_ID=0" >> "${HOME}/.bashrc"
    echo "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp" >> "${HOME}/.bashrc"
    echo -e "${GREEN}✓ Appended ROS 2 Humble sourcing & domain configuration to ~/.bashrc.${NC}"
else
    echo -e "${GREEN}✓ ~/.bashrc already configured with ROS 2 Humble sourcing.${NC}"
fi

echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}🎉 CONGRATULATIONS! ROS 2 Humble Clean Setup is 100% Complete!${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e "To start using ROS 2 in your current terminal session, run:"
echo -e "    ${YELLOW}source ~/.bashrc${NC}"
echo -e "To verify your active ROS 2 environment, run:"
echo -e "    ${YELLOW}ros2 doctor --report${NC}"
echo -e "To test publisher-subscriber communication, run:"
echo -e "    Terminal 1: ${YELLOW}ros2 run demo_nodes_py talker${NC}"
echo -e "    Terminal 2: ${YELLOW}ros2 run demo_nodes_py listener${NC}"
echo -e "${BLUE}======================================================================${NC}"
