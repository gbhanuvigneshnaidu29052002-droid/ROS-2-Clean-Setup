#!/usr/bin/env bash
# ==============================================================================
# ROS 2 Environment Configuration & Shell Tuning Script
# Author: Bhanu Vignesh Naidu Ganeshna
# Description: Configures ROS 2 environment variables, RMW, aliases, and completions
# ==============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

DISTRO="humble"
DOMAIN_ID="0"
RMW="rmw_cyclonedds_cpp"
LOCALHOST_ONLY="0"
RC_FILE="${HOME}/.bashrc"
DRY_RUN=false

print_usage() {
    cat << 'EOF'
Usage: configure_environment.sh [OPTIONS]

Options:
  --distro <name>         ROS 2 distribution (default: humble)
  --domain-id <0-101>     ROS_DOMAIN_ID (default: 0)
  --rmw <implementation>  RMW middleware implementation (default: rmw_cyclonedds_cpp)
                          Options: rmw_cyclonedds_cpp, rmw_fastrtps_cpp
  --localhost-only <0|1>  Set ROS_LOCALHOST_ONLY (0=networked, 1=isolated, default: 0)
  --rc-file <path>        Target shell config file (default: ~/.bashrc)
  --dry-run               Print configuration block without modifying shell file
  -h, --help              Display this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --distro)
            DISTRO="$2"
            shift 2
            ;;
        --domain-id)
            DOMAIN_ID="$2"
            shift 2
            ;;
        --rmw)
            RMW="$2"
            shift 2
            ;;
        --localhost-only)
            LOCALHOST_ONLY="$2"
            shift 2
            ;;
        --rc-file)
            RC_FILE="$2"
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

# Validate Domain ID
if ! [[ "${DOMAIN_ID}" =~ ^[0-9]+$ ]] || [ "${DOMAIN_ID}" -lt 0 ] || [ "${DOMAIN_ID}" -gt 101 ]; then
    echo -e "${RED}Error: ROS_DOMAIN_ID must be an integer between 0 and 101. Got: ${DOMAIN_ID}${NC}"
    exit 1
fi

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}        ⚙️ ROS 2 Environment Configuration & Shell Tuner             ${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e "Target Shell RC:     ${YELLOW}${RC_FILE}${NC}"
echo -e "ROS Distro:          ${YELLOW}${DISTRO}${NC}"
echo -e "ROS Domain ID:       ${YELLOW}${DOMAIN_ID}${NC}"
echo -e "RMW Implementation:  ${YELLOW}${RMW}${NC}"
echo -e "Localhost Only:      ${YELLOW}${LOCALHOST_ONLY}${NC}"
echo -e "Dry Run:             ${YELLOW}${DRY_RUN}${NC}"
echo -e "${BLUE}----------------------------------------------------------------------${NC}"

# Generate the block
START_MARKER="### BEGIN ROS 2 CLEAN SETUP CONFIG ###"
END_MARKER="### END ROS 2 CLEAN SETUP CONFIG ###"

CONFIG_BLOCK=$(cat << EOF
${START_MARKER}
# Automated ROS 2 Environment Configuration
if [ -f "/opt/ros/${DISTRO}/setup.bash" ]; then
    source "/opt/ros/${DISTRO}/setup.bash"
fi

# Colcon argcomplete hook
if [ -f "/usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash" ]; then
    source "/usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash"
fi

# DDS Network & Discovery Settings
export ROS_DOMAIN_ID=${DOMAIN_ID}
export RMW_IMPLEMENTATION=${RMW}
export ROS_LOCALHOST_ONLY=${LOCALHOST_ONLY}

# Productivity Aliases for Robotics Engineers
alias cb='colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release'
alias cbs='colcon build --symlink-install --packages-select'
alias sros='source /opt/ros/${DISTRO}/setup.bash'
alias sws='source ./install/setup.bash'
alias roskill='killall -9 gzserver gzclient robot_state_publisher rviz2 2>/dev/null || true'
${END_MARKER}
EOF
)

if [[ "${DRY_RUN}" == "true" ]]; then
    echo -e "\n${YELLOW}[DRY-RUN] Proposed configuration block for ${RC_FILE}:${NC}"
    echo "${CONFIG_BLOCK}"
    exit 0
fi

touch "${RC_FILE}"

# If markers already exist, replace block; otherwise append
if grep -q "${START_MARKER}" "${RC_FILE}"; then
    echo -e "\n${YELLOW}Updating existing ROS 2 configuration block in ${RC_FILE}...${NC}"
    TEMP_FILE=$(mktemp)
    awk -v start="${START_MARKER}" -v end="${END_MARKER}" -v repl="${CONFIG_BLOCK}" '
        BEGIN { inside=0; printed=0 }
        $0 ~ start {
            if (!printed) { print repl; printed=1 }
            inside=1
            next
        }
        $0 ~ end {
            inside=0
            next
        }
        !inside { print $0 }
    ' "${RC_FILE}" > "${TEMP_FILE}"
    mv "${TEMP_FILE}" "${RC_FILE}"
else
    echo -e "\n${YELLOW}Appending ROS 2 configuration block to ${RC_FILE}...${NC}"
    echo "" >> "${RC_FILE}"
    echo "${CONFIG_BLOCK}" >> "${RC_FILE}"
fi

echo -e "${GREEN}✓ Successfully configured ${RC_FILE}!${NC}"
echo -e "Run ${YELLOW}source ${RC_FILE}${NC} to activate settings in current shell session."
