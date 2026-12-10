#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "PoseComparison: ros2 interface show finds vision_interfaces/msg/PoseComparison" {
  run ros2 interface show vision_interfaces/msg/PoseComparison
  [ "${status}" -eq 0 ]
}

@test "PoseComparison: top-level fields match the spec" {
  assert_fields_match_fixture PoseComparison
}
