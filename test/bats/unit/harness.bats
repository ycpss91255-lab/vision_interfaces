#!/usr/bin/env bats
# Sanity check of the `just test` harness itself: the specs run inside a
# ROS 2 Humble container that has the tools the interface specs need.
# If these fail, a RED result elsewhere says nothing about the package.

@test "running on ROS 2 Humble" {
  [ "${ROS_DISTRO}" = "humble" ]
}

@test "colcon and ros2 are on PATH" {
  command -v colcon
  command -v ros2
}

@test "repo source is mounted at VI_SRC" {
  [ -f "${VI_SRC}/test/bats/unit/test_helper.bash" ]
}
