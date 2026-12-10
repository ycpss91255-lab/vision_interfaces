#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "SegmentationResult: ros2 interface show finds vision_interfaces/msg/SegmentationResult" {
  run ros2 interface show vision_interfaces/msg/SegmentationResult
  [ "${status}" -eq 0 ]
}

@test "SegmentationResult: top-level fields match the spec" {
  assert_fields_match_fixture SegmentationResult
}
