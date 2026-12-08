#!/usr/bin/env bats
# Issue #1 first slice: vision_interfaces/msg/Instance.
# Expected top-level fields (type + name, in order): fixtures/Instance.fields

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "Instance: ros2 interface show finds vision_interfaces/msg/Instance" {
  run ros2 interface show vision_interfaces/msg/Instance
  [ "${status}" -eq 0 ]
}

@test "Instance: top-level fields match the spec" {
  assert_fields_match_fixture Instance
}
