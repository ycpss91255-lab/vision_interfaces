#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "ObjectGeometry: ros2 interface show finds vision_interfaces/msg/ObjectGeometry" {
  run ros2 interface show vision_interfaces/msg/ObjectGeometry
  [ "${status}" -eq 0 ]
}

@test "ObjectGeometry: top-level fields match the spec" {
  assert_fields_match_fixture ObjectGeometry
}
