#!/usr/bin/env bats
# Issue #1 second slice: vision_interfaces/msg/ObjectPose.
# Expected top-level fields (type + name, in order): fixtures/ObjectPose.fields

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "ObjectPose: ros2 interface show finds vision_interfaces/msg/ObjectPose" {
  run ros2 interface show vision_interfaces/msg/ObjectPose
  [ "${status}" -eq 0 ]
}

@test "ObjectPose: top-level fields match the spec" {
  assert_fields_match_fixture ObjectPose
}
