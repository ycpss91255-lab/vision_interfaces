#!/usr/bin/env bats
# Issue #1 acceptance (added in the issue comments): a minimal Rust crate
# can `use vision_interfaces::msg::Frame` and compiles, via the bindings
# rosidl_generator_rs generates when vision_interfaces is colcon-built.
#
# Integration / regression test. Recorded as found: on an image with Rust
# and rosidl_generator_rs (ros_node-rs devel) the package as it stands
# already yields the bindings -- rosidl_default_generators pulls the Rust
# generator in by itself -- so this spec passed with no GREEN change.
# setup.toml's BASE_IMAGE is ros_node-rs's shared Rust image
# (ghcr.io/ycpss91255-lab/ros_node-rs:main-rust-base), so this spec runs
# under `just test` and in CI. On an image without cargo or
# rosidl_generator_rs (e.g. plain ros:humble-ros-base, which has
# rosidl_generator_rs but no cargo) every test here FAILS on purpose with
# a message naming what is missing; it does not skip, since a skip would
# let `just test` pass.
#
# Fixture: test/fixtures/vi_rust_consumer (plain cargo crate, ros-env).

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
  # The repo is mounted read-only and cargo writes Cargo.lock beside the
  # manifest, so build a copy in the scratch workspace.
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
