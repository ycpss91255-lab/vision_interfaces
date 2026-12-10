#!/usr/bin/env bats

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
