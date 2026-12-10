#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

@test "ObjectGeometryArray: ros2 interface show finds vision_interfaces/msg/ObjectGeometryArray" {
  run ros2 interface show vision_interfaces/msg/ObjectGeometryArray
  [ "${status}" -eq 0 ]
}

@test "ObjectGeometryArray: top-level fields match the spec" {
  assert_fields_match_fixture ObjectGeometryArray
}

@test "ObjectGeometryArray: element type ObjectGeometry fields match the spec" {
  assert_fields_match_fixture ObjectGeometry
}
