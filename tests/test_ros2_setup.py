#!/usr/bin/env python3
"""
Unit tests for ROS 2 Clean Setup toolkit.
Tests diagnostics, script syntax, environment idempotency, workspace scaffolding,
and configuration files.
"""

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

# Ensure scripts directory is in sys.path to import diagnose_ros2
REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SCRIPTS_DIR = os.path.join(REPO_ROOT, "scripts")
if SCRIPTS_DIR not in sys.path:
    sys.path.insert(0, SCRIPTS_DIR)

import diagnose_ros2  # noqa: E402


class TestDiagnosticsModule(unittest.TestCase):
    """Test Python diagnostic checks in scripts/diagnose_ros2.py."""

    def test_check_os_structure(self):
        result = diagnose_ros2.check_os()
        self.assertIn("status", result)
        self.assertIn(result["status"], ["PASS", "WARN", "FAIL"])
        self.assertIn("system", result)
        self.assertIn("machine", result)
        self.assertIn("distro_name", result)

    def test_check_ros_installation_structure(self):
        result = diagnose_ros2.check_ros_installation("humble")
        self.assertIn("status", result)
        self.assertIn(result["status"], ["PASS", "FAIL"])
        self.assertEqual(result["target_distro"], "humble")
        self.assertIn("install_exists", result)
        self.assertIn("setup_bash_exists", result)

    def test_check_ros_installation_nonexistent(self):
        result = diagnose_ros2.check_ros_installation("nonexistent_distro_xyz")
        self.assertEqual(result["status"], "FAIL")
        self.assertFalse(result["install_exists"])
        self.assertFalse(result["setup_bash_exists"])

    def test_environment_variables_validity(self):
        result = diagnose_ros2.check_environment_variables()
        self.assertIn("status", result)
        self.assertIn("is_sourced", result)
        self.assertIn("domain_id_valid", result)
        self.assertIn("variables", result)

    def test_check_rmw_and_dds_structure(self):
        result = diagnose_ros2.check_rmw_and_dds()
        self.assertIn("status", result)
        self.assertIn("active_rmw", result)
        self.assertIsInstance(result.get("detected_rmws"), list)

    def test_check_developer_tools(self):
        result = diagnose_ros2.check_developer_tools()
        self.assertIn("status", result)
        self.assertIn("tools", result)
        self.assertIn("python3", result["tools"])
        self.assertTrue(result["tools"]["python3"]["available"])

    def test_check_network_multicast(self):
        result = diagnose_ros2.check_network_multicast()
        self.assertIn("status", result)
        self.assertIn("multicast_supported", result)
        self.assertIn("detected_ips", result)
        self.assertIsInstance(result["detected_ips"], list)

    def test_run_all_diagnostics(self):
        report = diagnose_ros2.run_all_diagnostics("humble")
        self.assertIn("overall_status", report)
        self.assertIn(report["overall_status"], ["PASS", "WARN", "FAIL"])
        self.assertIn("checks", report)
        self.assertIn("os", report["checks"])
        self.assertIn("ros_install", report["checks"])
        self.assertIn("environment", report["checks"])
        self.assertIn("rmw_dds", report["checks"])
        self.assertIn("dev_tools", report["checks"])
        self.assertIn("network", report["checks"])


class TestShellScripts(unittest.TestCase):
    """Verify bash script syntax, idempotency, and argument handling."""

    def test_bash_syntax_all_scripts(self):
        scripts = [
            os.path.join(REPO_ROOT, "scripts", "install_ros2_humble.sh"),
            os.path.join(REPO_ROOT, "scripts", "cleanup_ros2.sh"),
            os.path.join(REPO_ROOT, "scripts", "setup_workspace.sh"),
            os.path.join(REPO_ROOT, "scripts", "configure_environment.sh"),
            os.path.join(REPO_ROOT, "docker", "entrypoint.sh"),
        ]
        for script_path in scripts:
            with self.subTest(script=os.path.basename(script_path)):
                self.assertTrue(os.path.isfile(script_path), f"Missing script: {script_path}")
                res = subprocess.run(["bash", "-n", script_path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
                self.assertEqual(res.returncode, 0, f"Syntax error in {script_path}:\n{res.stderr}")

    def test_cleanup_script_dry_run(self):
        script = os.path.join(REPO_ROOT, "scripts", "cleanup_ros2.sh")
        res = subprocess.run([script, "--dry-run", "--cache-only"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(res.returncode, 0)
        self.assertIn("Cleanup & Maintenance Utility", res.stdout)
        self.assertIn("Cache-only cleanup complete", res.stdout)

    def test_cleanup_script_help(self):
        script = os.path.join(REPO_ROOT, "scripts", "cleanup_ros2.sh")
        res = subprocess.run([script, "--help"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(res.returncode, 0)
        self.assertIn("Usage: cleanup_ros2.sh", res.stdout)

    def test_configure_environment_dry_run(self):
        script = os.path.join(REPO_ROOT, "scripts", "configure_environment.sh")
        res = subprocess.run([script, "--dry-run", "--domain-id", "42", "--rmw", "rmw_cyclonedds_cpp"],
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(res.returncode, 0)
        self.assertIn("ROS_DOMAIN_ID=42", res.stdout)
        self.assertIn("RMW_IMPLEMENTATION=rmw_cyclonedds_cpp", res.stdout)

    def test_configure_environment_invalid_domain_id(self):
        script = os.path.join(REPO_ROOT, "scripts", "configure_environment.sh")
        res = subprocess.run([script, "--domain-id", "200"],
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("ROS_DOMAIN_ID must be an integer between 0 and 101", res.stdout + res.stderr)

    def test_configure_environment_idempotency(self):
        script = os.path.join(REPO_ROOT, "scripts", "configure_environment.sh")
        with tempfile.NamedTemporaryFile("w+", delete=False) as tmp:
            tmp_path = tmp.name
            tmp.write("# Existing user bashrc\nexport MY_VAR=1\n")

        try:
            # First run: writes config block
            res1 = subprocess.run([script, "--rc-file", tmp_path, "--domain-id", "10"],
                                  stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            self.assertEqual(res1.returncode, 0)

            with open(tmp_path, "r", encoding="utf-8") as f:
                content1 = f.read()
            self.assertEqual(content1.count("BEGIN ROS 2 CLEAN SETUP CONFIG"), 1)
            self.assertIn("ROS_DOMAIN_ID=10", content1)

            # Second run: updates domain ID without duplicating markers
            res2 = subprocess.run([script, "--rc-file", tmp_path, "--domain-id", "25"],
                                  stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            self.assertEqual(res2.returncode, 0)

            with open(tmp_path, "r", encoding="utf-8") as f:
                content2 = f.read()
            self.assertEqual(content2.count("BEGIN ROS 2 CLEAN SETUP CONFIG"), 1)
            self.assertEqual(content2.count("END ROS 2 CLEAN SETUP CONFIG"), 1)
            self.assertIn("ROS_DOMAIN_ID=25", content2)
            self.assertNotIn("ROS_DOMAIN_ID=10", content2)
        finally:
            if os.path.exists(tmp_path):
                os.remove(tmp_path)

    def test_setup_workspace_scaffolding(self):
        script = os.path.join(REPO_ROOT, "scripts", "setup_workspace.sh")
        tmp_ws = tempfile.mkdtemp(prefix="ros2_test_ws_")
        try:
            res = subprocess.run([script, "--path", tmp_ws, "--with-example"],
                                 stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            self.assertEqual(res.returncode, 0)
            self.assertTrue(os.path.isdir(os.path.join(tmp_ws, "src")))
            self.assertTrue(os.path.isfile(os.path.join(tmp_ws, ".gitignore")))
            self.assertTrue(os.path.isfile(os.path.join(tmp_ws, "build.sh")))
            self.assertTrue(os.path.isfile(os.path.join(tmp_ws, "env.sh")))
            self.assertTrue(os.path.isdir(os.path.join(tmp_ws, "src", "minimal_pubsub")))
        finally:
            shutil.rmtree(tmp_ws, ignore_errors=True)


class TestExamplePackage(unittest.TestCase):
    """Verify standard ROS 2 packaging conformance for examples/minimal_pubsub."""

    def setUp(self):
        self.pkg_dir = os.path.join(REPO_ROOT, "examples", "minimal_pubsub")

    def test_package_xml_validity(self):
        pkg_xml = os.path.join(self.pkg_dir, "package.xml")
        self.assertTrue(os.path.isfile(pkg_xml))
        tree = ET.parse(pkg_xml)
        root = tree.getroot()
        self.assertEqual(root.tag, "package")
        self.assertEqual(root.attrib.get("format"), "3")

        name = root.find("name")
        self.assertIsNotNone(name)
        self.assertEqual(name.text, "minimal_pubsub")

        build_type = root.find("export/build_type")
        self.assertIsNotNone(build_type)
        self.assertEqual(build_type.text, "ament_python")

    def test_setup_py_exists(self):
        setup_py = os.path.join(self.pkg_dir, "setup.py")
        self.assertTrue(os.path.isfile(setup_py))
        with open(setup_py, "r", encoding="utf-8") as f:
            content = f.read()
        self.assertIn("minimal_pubsub.publisher_member_function:main", content)
        self.assertIn("minimal_pubsub.subscriber_member_function:main", content)

    def test_node_implementations(self):
        pub_file = os.path.join(self.pkg_dir, "minimal_pubsub", "publisher_member_function.py")
        sub_file = os.path.join(self.pkg_dir, "minimal_pubsub", "subscriber_member_function.py")
        self.assertTrue(os.path.isfile(pub_file))
        self.assertTrue(os.path.isfile(sub_file))

        with open(pub_file, "r", encoding="utf-8") as f:
            pub_content = f.read()
        self.assertIn("class MinimalPublisher", pub_content)
        self.assertIn("create_publisher", pub_content)

        with open(sub_file, "r", encoding="utf-8") as f:
            sub_content = f.read()
        self.assertIn("class MinimalSubscriber", sub_content)
        self.assertIn("create_subscription", sub_content)


class TestDockerConfiguration(unittest.TestCase):
    """Verify Docker and Docker Compose configuration."""

    def test_dockerfile_contents(self):
        dockerfile = os.path.join(REPO_ROOT, "docker", "Dockerfile")
        self.assertTrue(os.path.isfile(dockerfile))
        with open(dockerfile, "r", encoding="utf-8") as f:
            content = f.read()
        self.assertIn("FROM ubuntu:22.04", content)
        self.assertIn("ros-humble-desktop", content)
        self.assertIn("ENTRYPOINT", content)

    def test_docker_compose_contents(self):
        compose_file = os.path.join(REPO_ROOT, "docker", "docker-compose.yml")
        self.assertTrue(os.path.isfile(compose_file))
        with open(compose_file, "r", encoding="utf-8") as f:
            content = f.read()
        self.assertIn("services:", content)
        self.assertIn("ros2-dev:", content)


if __name__ == "__main__":
    unittest.main()
