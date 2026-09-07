# Security Policy

## Supported Distributions

We actively maintain security configurations and setup scripts for the following ROS 2 distributions:

| Distribution | Host OS | Support Status |
| :--- | :--- | :--- |
| **ROS 2 Humble Hawksbill** | Ubuntu 22.04 LTS | :white_check_mark: Primary Supported (LTS) |
| **ROS 2 Jazzy Jalisco** | Ubuntu 24.04 LTS | :white_check_mark: Supported |
| **ROS 2 Iron Irwini** | Ubuntu 22.04 LTS | :warning: Community Supported |

---

## Robotics & DDS Security Best Practices

When operating ROS 2 in multi-agent, educational, or industrial environments, consider the following security considerations:

### 1. DDS Network Isolation
- By default, DDS uses multicast discovery across local subnetworks. In shared or public Wi-Fi environments, any node with the same `ROS_DOMAIN_ID` can discover, subscribe to, or publish over your topics.
- For local testing or isolated development, set:
  ```bash
  export ROS_LOCALHOST_ONLY=1
  ```
- Assign distinct `ROS_DOMAIN_ID` (integer between 0 and 101) to separate robot fleets or individual developers.

### 2. SROS 2 (DDS-Security)
- In production environments requiring message authentication, encryption, or access control, enable SROS 2 / DDS-Security plugins.

### 3. Rosdep & APT Repository Verification
- All setup scripts in this toolkit verify official ROS GPG keys (`ros-archive-keyring.gpg`) and download from verified Open Robotics mirrors over HTTPS.
- Avoid running unverified third-party setup scripts with root privileges.

---

## Reporting a Vulnerability

If you discover a security vulnerability in any script, container configuration, or guideline in this repository, please report it privately:

- **Maintainer Contact**: Bhanu Vignesh Naidu Ganeshna
- **Email**: [233530392+gbhanuvigneshnaidu29052002-droid@users.noreply.github.com](mailto:233530392+gbhanuvigneshnaidu29052002-droid@users.noreply.github.com)

Please do **NOT** report security issues via public GitHub issues. We will review reports within 48 hours and work with you on a coordinated disclosure and patch.
