#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "MarkOffset: ros2 interface show finds vision_interfaces/msg/MarkOffset" {
  run ros2 interface show vision_interfaces/msg/MarkOffset
  [ "${status}" -eq 0 ]
}

@test "MarkOffset: top-level fields match the spec" {
  assert_fields_match_fixture MarkOffset
}

@test "MarkOffset: constants match the spec" {
  assert_constants_match_fixture MarkOffset
}
