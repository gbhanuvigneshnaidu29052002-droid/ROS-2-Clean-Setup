#!/usr/bin/env python3
"""
ROS 2 System & Environment Diagnostic Utility
Author: Bhanu Vignesh Naidu Ganeshna
Description: Comprehensive health checker for ROS 2 installations, RMW, DDS networking, and tools.
"""

import argparse
import json
import os
import platform
import shutil
import socket
import subprocess
import sys
from typing import Any, Dict, List


def get_os_release_info() -> Dict[str, str]:
    """Parse /etc/os-release to retrieve OS distribution information."""
    info: Dict[str, str] = {}
    if os.path.exists("/etc/os-release"):
        try:
            with open("/etc/os-release", "r", encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if line and not line.startswith("#") and "=" in line:
                        k, v = line.split("=", 1)
                        info[k] = v.strip('"\n')
        except Exception:
            pass
    return info


def check_os() -> Dict[str, Any]:
    """Check operating system and architecture compatibility."""
    os_info = get_os_release_info()
    machine = platform.machine()
    system = platform.system()
    distro_name = os_info.get("NAME", system)
    distro_version = os_info.get("VERSION_ID", platform.release())
    codename = os_info.get("UBUNTU_CODENAME", os_info.get("VERSION_CODENAME", "unknown"))

    # Compatible with Ubuntu 22.04 (jammy) or Linux x86_64/aarch64
    status = "PASS"
    details = []
    if system != "Linux":
        status = "WARN"
        details.append(f"Non-Linux system detected: {system}")
    if codename != "jammy" and "Ubuntu" in distro_name:
        status = "WARN"
        details.append(f"Recommended distribution for Humble is Ubuntu 22.04 (jammy), found: {codename}")

    return {
        "status": status,
        "system": system,
        "machine": machine,
        "distro_name": distro_name,
        "distro_version": distro_version,
        "codename": codename,
        "details": details,
    }


def check_ros_installation(target_distro: str = "humble") -> Dict[str, Any]:
    """Verify ROS 2 installation on the file system and PATH."""
    opt_ros_path = f"/opt/ros/{target_distro}"
    installed = os.path.isdir(opt_ros_path)
    setup_bash_exists = os.path.isfile(os.path.join(opt_ros_path, "setup.bash"))
    ros2_cli_path = shutil.which("ros2")

    cli_version = None
    if ros2_cli_path:
        try:
            res = subprocess.run([ros2_cli_path, "--help"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=5)
            if res.returncode == 0:
                cli_version = "available"
        except Exception:
            cli_version = "error_calling"

    status = "PASS" if (installed and setup_bash_exists) else "FAIL"
    return {
        "status": status,
        "target_distro": target_distro,
        "install_dir": opt_ros_path,
        "install_exists": installed,
        "setup_bash_exists": setup_bash_exists,
        "ros2_cli_path": ros2_cli_path,
        "ros2_cli_status": cli_version,
    }


def check_environment_variables() -> Dict[str, Any]:
    """Inspect ROS 2 related environment variables."""
    tracked_vars = [
        "ROS_DISTRO",
        "ROS_DOMAIN_ID",
        "RMW_IMPLEMENTATION",
        "ROS_LOCALHOST_ONLY",
        "AMENT_PREFIX_PATH",
        "CMAKE_PREFIX_PATH",
        "PYTHONPATH",
    ]

    env_data: Dict[str, Any] = {}
    for var in tracked_vars:
        env_data[var] = os.environ.get(var)

    domain_id = env_data.get("ROS_DOMAIN_ID")
    domain_id_valid = True
    if domain_id is not None:
        try:
            val = int(domain_id)
            if val < 0 or val > 101:
                domain_id_valid = False
        except ValueError:
            domain_id_valid = False

    is_sourced = bool(env_data.get("ROS_DISTRO") and env_data.get("AMENT_PREFIX_PATH"))

    return {
        "status": "PASS" if is_sourced else "WARN",
        "is_sourced": is_sourced,
        "domain_id_valid": domain_id_valid,
        "variables": env_data,
    }


def check_rmw_and_dds() -> Dict[str, Any]:
    """Check available DDS RMW implementations."""
    distro = os.environ.get("ROS_DISTRO", "humble")
    opt_ros = f"/opt/ros/{distro}"
    known_rmws = [
        "rmw_cyclonedds_cpp",
        "rmw_fastrtps_cpp",
        "rmw_connextdds",
    ]

    installed_rmws = []
    if os.path.isdir(opt_ros):
        # Look in lib directory or ament index
        lib_dir = os.path.join(opt_ros, "lib")
        if os.path.isdir(lib_dir):
            for rmw in known_rmws:
                # Check for rmw shared libraries or folders
                found = any(rmw in item for item in os.listdir(lib_dir))
                if found:
                    installed_rmws.append(rmw)

    active_rmw = os.environ.get("RMW_IMPLEMENTATION", "rmw_fastrtps_cpp (default)")

    return {
        "status": "PASS" if len(installed_rmws) > 0 or os.path.isdir(opt_ros) else "WARN",
        "active_rmw": active_rmw,
        "detected_rmws": installed_rmws,
    }


def check_developer_tools() -> Dict[str, Any]:
    """Check standard ROS 2 developer utilities on PATH."""
    tools = ["colcon", "rosdep", "vcs", "git", "python3"]
    results: Dict[str, Any] = {}
    missing = []

    for tool in tools:
        path = shutil.which(tool)
        results[tool] = {"available": path is not None, "path": path}
        if path is None and tool in ["colcon", "python3"]:
            missing.append(tool)

    status = "PASS" if len(missing) == 0 else "WARN"
    return {
        "status": status,
        "tools": results,
        "missing_critical": missing,
    }


def check_network_multicast() -> Dict[str, Any]:
    """Test network multicast capabilities for DDS discovery."""
    interfaces = []
    try:
        hostname = socket.gethostname()
        local_ips = socket.gethostbyname_ex(hostname)[2]
        interfaces.extend(local_ips)
    except Exception:
        interfaces.append("127.0.0.1")

    # Multicast test socket
    multicast_capable = True
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        s.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
        s.close()
    except Exception:
        multicast_capable = False

    return {
        "status": "PASS" if multicast_capable else "WARN",
        "multicast_supported": multicast_capable,
        "detected_ips": interfaces,
    }


def run_all_diagnostics(target_distro: str = "humble") -> Dict[str, Any]:
    """Run all health checks and aggregate results."""
    os_res = check_os()
    ros_res = check_ros_installation(target_distro)
    env_res = check_environment_variables()
    rmw_res = check_rmw_and_dds()
    tools_res = check_developer_tools()
    net_res = check_network_multicast()

    checks = {
        "os": os_res,
        "ros_install": ros_res,
        "environment": env_res,
        "rmw_dds": rmw_res,
        "dev_tools": tools_res,
        "network": net_res,
    }

    # Overall health calculation
    has_fail = any(c.get("status") == "FAIL" for c in checks.values())
    has_warn = any(c.get("status") == "WARN" for c in checks.values())

    if has_fail:
        overall_status = "FAIL"
    elif has_warn:
        overall_status = "WARN"
    else:
        overall_status = "PASS"

    return {
        "overall_status": overall_status,
        "target_distro": target_distro,
        "checks": checks,
    }


def print_human_report(report: Dict[str, Any], verbose: bool = False) -> None:
    """Print readable colored diagnostic report."""
    CYAN = "\033[0;36m"
    GREEN = "\033[0;32m"
    YELLOW = "\033[1;33m"
    RED = "\033[0;31m"
    RESET = "\033[0m"
    BOLD = "\033[1m"

    symbol_map = {
        "PASS": f"{GREEN}✓ PASS{RESET}",
        "WARN": f"{YELLOW}⚠️  WARN{RESET}",
        "FAIL": f"{RED}❌ FAIL{RESET}",
    }

    print(f"\n{CYAN}{BOLD}======================================================================{RESET}")
    print(f"{CYAN}{BOLD}              🔍 ROS 2 Clean Setup Diagnostic Report                  {RESET}")
    print(f"{CYAN}{BOLD}======================================================================{RESET}")
    print(f"Overall Status: {symbol_map.get(report['overall_status'], report['overall_status'])}")
    print(f"Target Distribution: {BOLD}{report['target_distro']}{RESET}\n")

    checks = report["checks"]

    # OS Check
    os_c = checks["os"]
    print(f"[{symbol_map[os_c['status']]}] Operating System: {os_c['distro_name']} {os_c['distro_version']} ({os_c['machine']})")
    if verbose and os_c.get("details"):
        for d in os_c["details"]:
            print(f"       Note: {d}")

    # ROS Install Check
    ros_c = checks["ros_install"]
    print(f"[{symbol_map[ros_c['status']]}] ROS 2 Filesystem: {ros_c['install_dir']} "
          f"(Setup bash: {'found' if ros_c['setup_bash_exists'] else 'missing'})")
    if ros_c.get("ros2_cli_path"):
        print(f"       ros2 CLI: {ros_c['ros2_cli_path']}")

    # Environment Check
    env_c = checks["environment"]
    print(f"[{symbol_map[env_c['status']]}] Shell Environment: "
          f"{'Sourced' if env_c['is_sourced'] else 'Not Sourced in current process'}")
    if verbose or not env_c["is_sourced"]:
        for k, v in env_c["variables"].items():
            print(f"       {k} = {v}")

    # Dev Tools Check
    tools_c = checks["dev_tools"]
    print(f"[{symbol_map[tools_c['status']]}] Developer Tools: "
          + ", ".join(f"{t}: {'OK' if v['available'] else 'Missing'}" for t, v in tools_c["tools"].items()))

    # RMW Check
    rmw_c = checks["rmw_dds"]
    print(f"[{symbol_map[rmw_c['status']]}] RMW Middleware: Active: {rmw_c['active_rmw']}")
    if rmw_c.get("detected_rmws"):
        print(f"       Installed RMW packages: {', '.join(rmw_c['detected_rmws'])}")

    # Network Check
    net_c = checks["network"]
    print(f"[{symbol_map[net_c['status']]}] Network Discovery: "
          f"Multicast: {'Enabled' if net_c['multicast_supported'] else 'Restricted'}")

    print(f"{CYAN}{BOLD}======================================================================{RESET}\n")


def main() -> int:
    parser = argparse.ArgumentParser(description="ROS 2 System and Environment Diagnostics")
    parser.add_argument("--distro", default="humble", help="Target ROS 2 distribution (default: humble)")
    parser.add_argument("--json", action="store_true", help="Output machine-readable JSON format")
    parser.add_argument("--verbose", "-v", action="store_true", help="Display verbose diagnostic details")
    parser.add_argument("--check-only", action="store_true", help="Exit with code 0 on PASS/WARN, 1 on FAIL")

    args = parser.parse_args()
    report = run_all_diagnostics(target_distro=args.distro)

    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print_human_report(report, verbose=args.verbose)

    if args.check_only:
        return 0 if report["overall_status"] != "FAIL" else 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
