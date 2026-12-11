#!/usr/bin/env bats

setup() {
  load test_helper
}

@test "image: build-worker publishes under image_name vision_interfaces (CI and release unchanged)" {
  run python3 -I "${BATS_TEST_DIRNAME}/lib/ci_check.py" "${VI_SRC}" build-worker-image-name
  [ "${status}" -eq 0 ]
}
