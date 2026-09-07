# Contributing to ROS 2 Clean Setup

Thank you for your interest in contributing to **ROS 2 Clean Setup**! This repository aims to provide the robotics community with robust, production-grade, idempotent scripts and container configurations for setting up and maintaining clean ROS 2 environments.

---

## Code of Conduct

All contributors and maintainers are expected to adhere to our [Code of Conduct](CODE_OF_CONDUCT.md). Please report any unacceptable behavior to [233530392+gbhanuvigneshnaidu29052002-droid@users.noreply.github.com](mailto:233530392+gbhanuvigneshnaidu29052002-droid@users.noreply.github.com).

---

## Getting Started

### 1. Fork & Clone

```bash
git clone https://github.com/<your-username>/ROS-2-Clean-Setup.git
cd ROS-2-Clean-Setup
```

### 2. Verify Your Environment

Run the built-in diagnostic utility to assess your system:

```bash
python3 scripts/diagnose_ros2.py
```

### 3. Run the Test Suite

Before making any changes, verify that the automated tests pass cleanly:

```bash
python3 -m unittest discover -s tests -v
```

---

## Development Guidelines

### Shell Scripting Standards (`scripts/*.sh`, `docker/*.sh`)

- Use `set -euo pipefail` at the start of all non-sourced scripts.
- Scripts intended for execution must be executable (`chmod +x`).
- Use clear color coding for outputs (info, warning, error, success).
- Keep operations **idempotent**: running a script repeatedly must not corrupt configurations, duplicate file lines, or fail unexpectedly.
- Validate script syntax:
  ```bash
  bash -n scripts/*.sh docker/*.sh
  ```

### Python Standards (`scripts/*.py`, `tests/*.py`, nodes)

- Follow **PEP 8** style guidelines and modern Python 3.10+ typing idioms.
- Diagnostics scripts must remain functional using only standard library modules to avoid circular dependencies during initial environment bootstrap.
- Provide comprehensive docstrings and type annotations.

### ROS 2 Distribution Target

- The primary supported LTS release is **ROS 2 Humble Hawksbill** on Ubuntu 22.04 LTS.
- Scripts should accommodate future LTS distributions (e.g., **Jazzy Jalisco** on Ubuntu 24.04 LTS) via parametrization (`--distro` flags).

---

## Testing Workflow

All changes must include tests or verify that existing tests pass:

```bash
# 1. Run unit test suite
python3 -m unittest discover -s tests -v

# 2. Run diagnostics in JSON mode
python3 scripts/diagnose_ros2.py --json

# 3. Test shell syntax
bash -n scripts/*.sh docker/entrypoint.sh
```

---

## Pull Request Guidelines

1. **Create a Feature Branch**:
   ```bash
   git checkout -b feature/dds-tuning-enhancements
   ```
2. **Commit with Conventional Commits**:
   - `feat: Add CycloneDDS fast-path buffer tuning`
   - `fix: Handle missing /etc/os-release gracefully in diagnostics`
   - `docs: Update architecture diagram in README`
   - `test: Add unit test for invalid domain ID validation`
3. **Open a Pull Request**:
   - Fill out the [Pull Request Template](.github/pull_request_template.md).
   - Ensure GitHub Actions CI passes without warnings.
