#!/usr/bin/env bats
# Issue #1 acceptance: CI required check `gate` (ycpss91255-lab/.github#77).
# The workflow YAML is parsed (lib/ci_check.py, PyYAML), not grepped.

setup() {
  load test_helper
}

ci_check() {
  run python3 -I "${BATS_TEST_DIRNAME}/lib/ci_check.py" "${VI_SRC}" "$1"
  [ "${status}" -eq 0 ]
}

@test "ci: a plain job named gate exists in .github/workflows/" {
  ci_check exists
}

@test "ci: gate's workflow triggers on pull_request, push to main and merge_group" {
  ci_check triggers
}

@test "ci: gate runs if: always() and fails unless every needed job succeeded" {
  ci_check aggregates
}

@test "ci: gate needs a job that runs just test (test/bats/unit/)" {
  ci_check needs-just-test
}

@test "ci: gate needs a job that calls base's build-worker.yaml" {
  ci_check needs-build-worker
}

@test "ci: build-worker gets BASE_IMAGE from setup.toml via with.build_args" {
  ci_check build-worker-base-image
}

@test "ci: build-worker build_args carry every setup.toml build arg that differs from the Dockerfile ARG default" {
  ci_check build-worker-build-args
}

@test "ci: build-worker builds both linux/amd64 and linux/arm64 (D15)" {
  ci_check build-worker-platforms
}

@test "ci: on merge_group, build-worker gets merge_group_same_repo: 'true'" {
  ci_check build-worker-merge-group
}

@test "ci: the just test job sets timeout-minutes (<= build-worker's 120)" {
  ci_check unit-test-timeout
}
