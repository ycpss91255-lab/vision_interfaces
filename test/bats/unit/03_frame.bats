#!/usr/bin/env bats
# Issue #1 first slice: vision_interfaces/msg/Frame.
# Expected top-level fields (type + name, in order): fixtures/Frame.fields

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "Frame: ros2 interface show finds vision_interfaces/msg/Frame" {
  run ros2 interface show vision_interfaces/msg/Frame
  [ "${status}" -eq 0 ]
}

@test "Frame: top-level fields match the spec" {
  assert_fields_match_fixture Frame
}
