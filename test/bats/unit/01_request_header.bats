#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "RequestHeader: ros2 interface show finds vision_interfaces/msg/RequestHeader" {
  run ros2 interface show vision_interfaces/msg/RequestHeader
  [ "${status}" -eq 0 ]
}

@test "RequestHeader: top-level fields match the spec" {
  assert_fields_match_fixture RequestHeader
}
