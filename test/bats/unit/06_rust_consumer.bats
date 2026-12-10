#!/usr/bin/env bats

RUST_IMAGE_MSG="this spec needs a BASE_IMAGE with the Rust toolchain (cargo) and rosidl_generator_rs, e.g. ghcr.io/ycpss91255-lab/ros_node-rs:main-rust-base; set BASE_IMAGE in setup.toml [[build.args]] (or setup.local.toml)"

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
}

require_rust_image() {
  local missing=()
  command -v cargo >/dev/null 2>&1 || missing+=(cargo)
  ros2 pkg prefix rosidl_generator_rs >/dev/null 2>&1 || missing+=(rosidl_generator_rs)
  if ((${#missing[@]})); then
    echo "missing in image: ${missing[*]}"
    echo "${RUST_IMAGE_MSG}"
    return 1
  fi
}

@test "rust: image has cargo and rosidl_generator_rs" {
  require_rust_image
}

@test "rust: colcon build generated share/vision_interfaces/rust" {
  require_rust_image
  local crate="${VI_WS}/install/vision_interfaces/share/vision_interfaces/rust"
  ls -R "${crate}" || true
  [ -f "${crate}/Cargo.toml" ]
  grep -rq 'struct Frame' "${crate}/src"
}

@test "rust: crate with use vision_interfaces::msg::Frame compiles and runs" {
  require_rust_image
  local crate="${VI_WS}/vi_rust_consumer"
  rm -rf "${crate}"
  cp -a "${VI_SRC}/test/fixtures/vi_rust_consumer" "${crate}"
  run env CARGO_RESOLVER_INCOMPATIBLE_RUST_VERSIONS=fallback \
    cargo run --quiet --manifest-path "${crate}/Cargo.toml" \
    --target-dir "${VI_WS}/cargo_target"
  echo "${output}"
  [ "${status}" -eq 0 ]
  [ "${output}" = "request_id=r1 frame_id=camera_color_optical_frame color=rgb8 depth=16UC1" ]
}
