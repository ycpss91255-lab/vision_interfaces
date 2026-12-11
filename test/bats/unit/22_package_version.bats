#!/usr/bin/env bats

setup() {
  load test_helper
  CHECK="${BATS_TEST_DIRNAME}/lib/version_check.py"
}

pkg() {
  PKG="${BATS_TEST_TMPDIR}/package.xml"
  printf '<?xml version="1.0"?>\n<package format="3">\n  <name>vision_interfaces</name>\n  <version>%s</version>\n</package>\n' "$1" >"${PKG}"
}

@test "version: package.xml older than the latest v* tag fails" {
  pkg 0.1.0
  run python3 -I "${CHECK}" "${PKG}" v0.2.0
  [ "${status}" -eq 1 ]
  [[ "${output}" == *"0.1.0"* ]]
  [[ "${output}" == *"v0.2.0"* ]]
}

@test "version: package.xml equal to the latest v* tag passes" {
  pkg 0.2.0
  run python3 -I "${CHECK}" "${PKG}" v0.2.0
  [ "${status}" -eq 0 ]
}

@test "version: package.xml newer than the latest v* tag passes" {
  pkg 0.2.1
  run python3 -I "${CHECK}" "${PKG}" v0.2.0
  [ "${status}" -eq 0 ]
}

@test "version: components compare numerically, not as strings" {
  pkg 0.10.0
  run python3 -I "${CHECK}" "${PKG}" v0.9.0
  [ "${status}" -eq 0 ]
  pkg 0.9.0
  run python3 -I "${CHECK}" "${PKG}" v0.10.0
  [ "${status}" -eq 1 ]
}

@test "version: no v* tag yet passes" {
  pkg 0.1.0
  run python3 -I "${CHECK}" "${PKG}" ""
  [ "${status}" -eq 0 ]
}

@test "version: HEAD carries a v* tag that differs from package.xml fails" {
  pkg 0.3.0
  run python3 -I "${CHECK}" "${PKG}" v0.2.0 v0.2.0
  [ "${status}" -eq 1 ]
  [[ "${output}" == *"0.3.0"* ]]
  [[ "${output}" == *"v0.2.0"* ]]
}

@test "version: HEAD carries a v* tag equal to package.xml passes" {
  pkg 0.2.1
  run python3 -I "${CHECK}" "${PKG}" v0.2.1 v0.2.1
  [ "${status}" -eq 0 ]
}

@test "version: every v* tag on HEAD must equal package.xml" {
  pkg 0.2.1
  run python3 -I "${CHECK}" "${PKG}" v0.2.1 v0.2.0 v0.2.1
  [ "${status}" -eq 1 ]
}

@test "version: this repo's package.xml is not older than its latest v* tag nor different from a v* tag on HEAD" {
  [ -n "${VI_LATEST_TAG+set}" ]
  [ -n "${VI_HEAD_TAGS+set}" ]
  read -r -d "" -a head_tags <<<"${VI_HEAD_TAGS}" || true
  run python3 -I "${CHECK}" "${VI_SRC}/package.xml" "${VI_LATEST_TAG}" "${head_tags[@]}"
  [ "${status}" -eq 0 ]
}
