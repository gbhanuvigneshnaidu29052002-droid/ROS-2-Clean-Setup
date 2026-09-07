#!/usr/bin/env bash
# ==============================================================================
# ROS 2 Workspace Initializer & Scaffolder
# Author: Bhanu Vignesh Naidu Ganeshna
# Description: Sets up standard overlay workspace with symlink-install configuration
# ==============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

WS_PATH="${HOME}/ros2_ws"
WITH_EXAMPLE=false
ROS_DISTRO_TARGET="${ROS_DISTRO:-humble}"

print_usage() {
    cat << 'EOF'
Usage: setup_workspace.sh [OPTIONS]

Options:
  --path <path>      Target directory for the ROS 2 workspace (default: ~/ros2_ws)
  --with-example     Include a minimal publisher/subscriber sample package
  --distro <name>    Target ROS 2 distribution (default: humble or $ROS_DISTRO)
  -h, --help         Display this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --path)
            WS_PATH="$2"
            shift 2
            ;;
        --with-example)
            WITH_EXAMPLE=true
            shift
            ;;
        --distro)
            ROS_DISTRO_TARGET="$2"
            shift 2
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

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}             🛠️ ROS 2 Workspace Scaffolder & Setup                    ${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e "Workspace Path:      ${YELLOW}${WS_PATH}${NC}"
echo -e "Target Distribution: ${YELLOW}${ROS_DISTRO_TARGET}${NC}"
echo -e "With Example Node:   ${YELLOW}${WITH_EXAMPLE}${NC}"
echo -e "${BLUE}----------------------------------------------------------------------${NC}"

# 1. Create Workspace Directories
echo -e "\n${YELLOW}[1/4] Creating workspace directory hierarchy...${NC}"
mkdir -p "${WS_PATH}/src"
echo -e "${GREEN}✓ Created ${WS_PATH}/src${NC}"

# 2. Add Workspace Gitignore
echo -e "\n${YELLOW}[2/4] Generating standard workspace .gitignore...${NC}"
cat << 'EOF' > "${WS_PATH}/.gitignore"
# ROS 2 Colcon Build Artifacts
install/
build/
log/
.colcon/

# Python Cache
__pycache__/
*.py[cod]
*$py.class
.pytest_cache/

# IDE and Editor Files
.vscode/
.idea/
*.swp
*~
EOF
echo -e "${GREEN}✓ Generated ${WS_PATH}/.gitignore${NC}"

# 3. Add Build and Sourcing Helper Scripts
echo -e "\n${YELLOW}[3/4] Creating workspace helper scripts...${NC}"

cat << 'EOF' > "${WS_PATH}/build.sh"
#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

if [[ -f "/opt/ros/humble/setup.bash" ]]; then
    source /opt/ros/humble/setup.bash
fi

echo "Building ROS 2 workspace with symlink-install..."
colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release "$@"
echo "Build complete! Remember to run: source install/setup.bash"
EOF
chmod +x "${WS_PATH}/build.sh"

cat << 'EOF' > "${WS_PATH}/env.sh"
#!/usr/bin/env bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -f "/opt/ros/humble/setup.bash" ]]; then
    source /opt/ros/humble/setup.bash
fi

if [[ -f "${SCRIPT_DIR}/install/setup.bash" ]]; then
    source "${SCRIPT_DIR}/install/setup.bash"
    echo "Sourced overlay workspace at ${SCRIPT_DIR}"
else
    echo "Warning: ${SCRIPT_DIR}/install/setup.bash not found. Run ./build.sh first."
fi
EOF
chmod +x "${WS_PATH}/env.sh"
echo -e "${GREEN}✓ Generated build.sh and env.sh helper scripts.${NC}"

# 4. Optional Example Package
if [[ "${WITH_EXAMPLE}" == "true" ]]; then
    echo -e "\n${YELLOW}[4/4] Setting up minimal example package...${NC}"
    REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
    if [[ -d "${REPO_ROOT}/examples/minimal_pubsub" ]]; then
        cp -r "${REPO_ROOT}/examples/minimal_pubsub" "${WS_PATH}/src/"
        echo -e "${GREEN}✓ Copied minimal_pubsub package to ${WS_PATH}/src/${NC}"
    else
        echo -e "${YELLOW}Notice: ${REPO_ROOT}/examples/minimal_pubsub not found, skipping copy.${NC}"
    fi
else
    echo -e "\n${YELLOW}[4/4] Skipping example package setup.${NC}"
fi

echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}🎉 Workspace setup complete!${NC}"
echo -e "Location: ${YELLOW}${WS_PATH}${NC}"
echo -e "Quickstart:"
echo -e "  cd ${WS_PATH}"
echo -e "  ./build.sh"
echo -e "  source env.sh"
echo -e "${BLUE}======================================================================${NC}"
