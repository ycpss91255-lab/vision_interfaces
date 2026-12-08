#!/usr/bin/env bats
# Issue #1 second slice: vision_interfaces/msg/MaskComparisonArray.
# Expected top-level fields (type + name, in order): fixtures/MaskComparisonArray.fields

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "MaskComparisonArray: ros2 interface show finds vision_interfaces/msg/MaskComparisonArray" {
  run ros2 interface show vision_interfaces/msg/MaskComparisonArray
  [ "${status}" -eq 0 ]
}

@test "MaskComparisonArray: top-level fields match the spec" {
  assert_fields_match_fixture MaskComparisonArray
}
