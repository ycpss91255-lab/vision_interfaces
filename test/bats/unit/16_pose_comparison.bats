#!/usr/bin/env bats
# Issue #1 second slice: vision_interfaces/msg/PoseComparison.
# Expected top-level fields (type + name, in order): fixtures/PoseComparison.fields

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
