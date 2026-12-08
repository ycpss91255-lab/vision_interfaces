#!/usr/bin/env bats
# Issue #1 acceptance: `colcon build` of vision_interfaces succeeds in
# the ROS 2 Humble container.

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "colcon build exits 0" {
  run cat "${VI_WS}/build.status"
  cat "${VI_WS}/build.log"
  [ "${output}" = "0" ]
}

@test "colcon found and installed the vision_interfaces package" {
  cat "${VI_WS}/build.log"
  [ -d "${VI_WS}/install/vision_interfaces" ]
  run ros2 pkg prefix vision_interfaces
  [ "${status}" -eq 0 ]
}
