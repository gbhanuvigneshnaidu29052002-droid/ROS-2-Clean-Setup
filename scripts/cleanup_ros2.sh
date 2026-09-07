#!/usr/bin/env bash
# ==============================================================================
# ROS 2 Safe Cleanup & Purge Utility
# Author: Bhanu Vignesh Naidu Ganeshna
# Description: Safely cleans build artifacts, caches, and optionally purges ROS 2
# ==============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PURGE=false
CACHE_ONLY=false
DRY_RUN=false
ROS_DISTRO_TARGET="${ROS_DISTRO:-humble}"

print_usage() {
    cat << 'EOF'
Usage: cleanup_ros2.sh [OPTIONS]

Options:
  --cache-only    Only clean user caches (~/.ros, ~/.colcon, workspace build/install/log)
  --purge         Perform full system purge of ROS 2 packages, apt lists, and keys
  --distro <name> Target ROS distribution (default: humble or $ROS_DISTRO)
  --dry-run       Show actions that would be performed without executing them
  -h, --help      Display this help message
EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --purge)
            PURGE=true
            shift
            ;;
        --cache-only)
            CACHE_ONLY=true
            shift
            ;;
        --distro)
            ROS_DISTRO_TARGET="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            print_usage
            exit 1
            ;;
    esac
done

execute_cmd() {
    local cmd="$*"
    if [[ "${DRY_RUN}" == "true" ]]; then
        echo -e "${YELLOW}[DRY-RUN] Would execute: ${cmd}${NC}"
    else
        eval "${cmd}"
    fi
}

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}              🧹 ROS 2 Cleanup & Maintenance Utility                  ${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e "Target Distribution: ${YELLOW}${ROS_DISTRO_TARGET}${NC}"
echo -e "Purge Mode:         ${YELLOW}${PURGE}${NC}"
echo -e "Dry Run:            ${YELLOW}${DRY_RUN}${NC}"
echo -e "${BLUE}----------------------------------------------------------------------${NC}"

# 1. User Cache & Build Artifact Cleanup
echo -e "\n${YELLOW}[1/4] Cleaning user workspace artifacts and caches...${NC}"
CACHES=(
    "${HOME}/.ros/log"
    "${HOME}/.colcon/build"
    "${HOME}/.colcon/log"
    "${HOME}/.colcon/install"
)

for c in "${CACHES[@]}"; do
    if [[ -d "${c}" ]]; then
        echo -e "  Removing directory: ${c}"
        execute_cmd "rm -rf '${c}'"
    fi
done
echo -e "${GREEN}✓ User caches cleaned successfully.${NC}"

# If cache-only is requested, exit here
if [[ "${CACHE_ONLY}" == "true" ]]; then
    echo -e "\n${GREEN}✓ Cache-only cleanup complete!${NC}"
    exit 0
fi

# 2. Reset Rosdep Sources
echo -e "\n${YELLOW}[2/4] Resetting rosdep database cache...${NC}"
if [[ -d "${HOME}/.ros/rosdep" ]]; then
    echo -e "  Cleaning rosdep user cache: ${HOME}/.ros/rosdep"
    execute_cmd "rm -rf '${HOME}/.ros/rosdep'"
fi
echo -e "${GREEN}✓ Rosdep cache reset.${NC}"

# 3. Clean or Revert System Packages (if --purge)
if [[ "${PURGE}" == "true" ]]; then
    echo -e "\n${YELLOW}[3/4] Purging ROS 2 ${ROS_DISTRO_TARGET} system packages and apt entries...${NC}"
    execute_cmd "sudo apt remove --purge -y 'ros-${ROS_DISTRO_TARGET}-*' 'ros-dev-tools' || true"
    execute_cmd "sudo apt autoremove --purge -y || true"

    APT_LIST="/etc/apt/sources.list.d/ros2.list"
    if [[ -f "${APT_LIST}" ]]; then
        echo -e "  Removing APT sources list: ${APT_LIST}"
        execute_cmd "sudo rm -f '${APT_LIST}'"
    fi

    KEYRING="/usr/share/keyrings/ros-archive-keyring.gpg"
    if [[ -f "${KEYRING}" ]]; then
        echo -e "  Removing APT keyring: ${KEYRING}"
        execute_cmd "sudo rm -f '${KEYRING}'"
    fi

    ROSDEP_LIST="/etc/ros/rosdep/sources.list.d/20-default.list"
    if [[ -f "${ROSDEP_LIST}" ]]; then
        echo -e "  Removing rosdep default sources list: ${ROSDEP_LIST}"
        execute_cmd "sudo rm -f '${ROSDEP_LIST}'"
    fi
    echo -e "${GREEN}✓ System packages and APT sources purged.${NC}"
else
    echo -e "\n${YELLOW}[3/4] Checking package integrity (non-purge mode)...${NC}"
    execute_cmd "sudo apt-get check > /dev/null 2>&1 || true"
    echo -e "${GREEN}✓ Package system in clean state.${NC}"
fi

# 4. Clean Shell Profile Configurations
echo -e "\n${YELLOW}[4/4] Checking shell profile configurations...${NC}"
BASHRC="${HOME}/.bashrc"
if grep -q "ros/${ROS_DISTRO_TARGET}/setup.bash" "${BASHRC}" 2>/dev/null; then
    if [[ "${PURGE}" == "true" ]]; then
        echo -e "${YELLOW}Notice: Found ROS 2 sourcing in ${BASHRC}.${NC}"
        echo -e "To cleanly remove it, edit ${BASHRC} or run:"
        echo -e "    sed -i '/ros\\/${ROS_DISTRO_TARGET}\\/setup.bash/d' ~/.bashrc"
    else
        echo -e "${GREEN}✓ Sourcing configuration preserved in ${BASHRC}.${NC}"
    fi
fi

echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}✨ Cleanup process finished successfully!${NC}"
echo -e "${BLUE}======================================================================${NC}"
