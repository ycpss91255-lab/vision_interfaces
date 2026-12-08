#!/usr/bin/env bats
# Issue #1 first slice: vision_interfaces/msg/RequestHeader.
# Expected top-level fields (type + name, in order): fixtures/RequestHeader.fields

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
