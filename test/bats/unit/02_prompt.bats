#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "Prompt: ros2 interface show finds vision_interfaces/msg/Prompt" {
  run ros2 interface show vision_interfaces/msg/Prompt
  [ "${status}" -eq 0 ]
}

@test "Prompt: top-level fields match the spec" {
  assert_fields_match_fixture Prompt
}
