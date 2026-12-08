#!/usr/bin/env bats
# Issue #1: vision_interfaces/msg/Prompt. No RequestHeader since the
# second slice: a prompt is an external pipeline input published by name.
# Expected top-level fields (type + name, in order): fixtures/Prompt.fields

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
