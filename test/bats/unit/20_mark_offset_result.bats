#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "MarkOffsetResult: ros2 interface show finds vision_interfaces/msg/MarkOffsetResult" {
  run ros2 interface show vision_interfaces/msg/MarkOffsetResult
  [ "${status}" -eq 0 ]
}

@test "MarkOffsetResult: top-level fields match the spec" {
  assert_fields_match_fixture MarkOffsetResult
}

@test "MarkOffsetResult: constants match the spec" {
  assert_constants_match_fixture MarkOffsetResult
}
