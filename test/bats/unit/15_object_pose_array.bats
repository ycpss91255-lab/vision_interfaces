#!/usr/bin/env bats
# Issue #1 second slice: vision_interfaces/msg/ObjectPoseArray.
# Expected top-level fields (type + name, in order): fixtures/ObjectPoseArray.fields
# Element type fields: fixtures/ObjectPose.fields

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "ObjectPoseArray: ros2 interface show finds vision_interfaces/msg/ObjectPoseArray" {
  run ros2 interface show vision_interfaces/msg/ObjectPoseArray
  [ "${status}" -eq 0 ]
}

@test "ObjectPoseArray: top-level fields match the spec" {
  assert_fields_match_fixture ObjectPoseArray
}

@test "ObjectPoseArray: element type ObjectPose fields match the spec" {
  assert_fields_match_fixture ObjectPose
}
