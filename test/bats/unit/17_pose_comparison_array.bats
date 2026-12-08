#!/usr/bin/env bats
# Issue #1 second slice: vision_interfaces/msg/PoseComparisonArray.
# Expected top-level fields (type + name, in order): fixtures/PoseComparisonArray.fields
# Element type fields: fixtures/PoseComparison.fields

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "PoseComparisonArray: ros2 interface show finds vision_interfaces/msg/PoseComparisonArray" {
  run ros2 interface show vision_interfaces/msg/PoseComparisonArray
  [ "${status}" -eq 0 ]
}

@test "PoseComparisonArray: top-level fields match the spec" {
  assert_fields_match_fixture PoseComparisonArray
}

@test "PoseComparisonArray: element type PoseComparison fields match the spec" {
  assert_fields_match_fixture PoseComparison
}
