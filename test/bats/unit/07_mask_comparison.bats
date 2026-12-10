#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "MaskComparison: ros2 interface show finds vision_interfaces/msg/MaskComparison" {
  run ros2 interface show vision_interfaces/msg/MaskComparison
  [ "${status}" -eq 0 ]
}

@test "MaskComparison: top-level fields match the spec" {
  assert_fields_match_fixture MaskComparison
}
