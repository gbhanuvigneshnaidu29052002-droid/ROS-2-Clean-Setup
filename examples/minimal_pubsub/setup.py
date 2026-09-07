from setuptools import find_packages, setup

package_name = "minimal_pubsub"

setup(
    name=package_name,
    version="0.1.0",
    packages=find_packages(exclude=["test"]),
    data_files=[
        ("share/ament_index/resource_index/packages", ["resource/" + package_name]),
        ("share/" + package_name, ["package.xml"]),
    ],
    install_requires=["setuptools"],
    zip_safe=True,
    maintainer="Bhanu Vignesh Naidu Ganeshna",
    maintainer_email="233530392+gbhanuvigneshnaidu29052002-droid@users.noreply.github.com",
    description="Clean, standard minimal publisher and subscriber verification package for ROS 2",
    license="MIT",
    tests_require=["pytest"],
    entry_points={
        "console_scripts": [
            "talker = minimal_pubsub.publisher_member_function:main",
            "listener = minimal_pubsub.subscriber_member_function:main",
        ],
    },
)
