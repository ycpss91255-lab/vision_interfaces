#!/usr/bin/env bats

setup_file() {
  load test_helper
  vi_build_once
}

setup() {
  load test_helper
  cd "${VI_SRC}"
}

run_e2e() {
  run timeout 90s python3 script/local/e2e.py --expected "$1"
  if [ "${status}" -eq 124 ]; then
    echo "e2e.py timed out after 90s  NG" >&2
    return 1
  fi
}

@test "e2e: the local recipe runs the executable host script" {
  grep -A1 -E '^e2e:[[:space:]]*$' script/local/justfile.local |
    grep -Eq '^[[:space:]]+@?\./script/local/e2e\.sh[[:space:]]*$'
  [ -x script/local/e2e.sh ]
}

@test "e2e: example contains only small synthetic input and expected YAML with four message types" {
  python3 - <<'PY'
import math
from pathlib import Path

import yaml

root = Path("example")
assert {p.name for p in root.iterdir()} == {"messages.yaml", "expected.yaml"}
for path in root.iterdir():
    assert path.is_file() and not path.is_symlink()
    assert 0 < path.stat().st_size <= 64 * 1024
    data = yaml.safe_load(path.read_text())
    prompt = data["Prompt"]
    assert prompt["name"] and prompt["image"]["data"]
    assert data["SegmentationResult"]["prompt_name"]
    marks = data["MarkOffsetResult"]["marks"]
    assert math.isfinite(marks[0]["dx"])
    assert any(isinstance(v, float) and math.isnan(v) for m in marks for v in m.values())
    assert data["ObjectPoseArray"]["poses"]
PY
}

@test "e2e: received fields including NaN match and the final line is E2E PASS" {
  run_e2e example/expected.yaml
  [ "${status}" -eq 0 ]
  [ "${lines[-1]}" = "E2E PASS" ]
  [[ "${output}" != *"  NG"* ]]
  local field
  for field in 'Prompt.name' 'SegmentationResult.prompt_name' 'ObjectPoseArray.poses[0].instance_id'; do
    awk -v key="${field}" '$1 == key && /  actual=.+  expected=.+  tol=.+  OK$/ { found=1 } END { exit !found }' <<<"${output}"
  done
  awk '$1 == "MarkOffsetResult.marks[0].dx" && /  actual=.+  expected=.+  tol=.+  OK$/ &&
       substr($4, 5) + 0 == 1e-6 { found=1 } END { exit !found }' <<<"${output}"
  grep -Ei '^MarkOffsetResult\.marks\[[0-9]+\]\.[a-z_]+  actual=nan  expected=nan  tol=.+  OK$' <<<"${output}"
}

@test "e2e: changing one expected offset reports NG, ends with E2E FAIL and exits nonzero" {
  local bad="${BATS_TEST_TMPDIR}/expected.yaml"
  python3 - "${bad}" <<'PY'
import sys
from pathlib import Path

import yaml

data = yaml.safe_load(Path("example/expected.yaml").read_text())
data["MarkOffsetResult"]["marks"][0]["dx"] += 1.0
Path(sys.argv[1]).write_text(yaml.safe_dump(data))
PY
  run_e2e "${bad}"
  [ "${status}" -ne 0 ]
  [ "${lines[-1]}" = "E2E FAIL" ]
  grep -E '^MarkOffsetResult\.marks\[0\]\.dx  actual=.+  expected=.+  tol=.+  NG$' <<<"${output}"
}

run_fake_e2e() {
  local repo="${BATS_TEST_TMPDIR}/repo"
  local bin="${BATS_TEST_TMPDIR}/bin"
  trace="${BATS_TEST_TMPDIR}/events"
  : >"${trace}"
  mkdir -p "${repo}/script/local" "${bin}"
  cp script/local/e2e.sh "${repo}/script/local/"
  printf '#!/usr/bin/env bash\n' >"${repo}/script/build.sh"
  cat >>"${repo}/script/build.sh" <<'EOF'
echo build >>"${TRACE}"
if [[ "${FAIL_AT}" == build ]]; then
  echo "build failed" >&2
  exit 2
fi
EOF
  printf '#!/usr/bin/env bash\n' >"${bin}/docker"
  cat >>"${bin}/docker" <<'EOF'
case "$1 ${2:-}" in
  "network create")
    echo "create ${!#}" >>"${TRACE}"
    if [[ "${FAIL_AT}" == create ]]; then
      echo "network create failed" >&2
      exit 3
    fi
    echo "${!#}" >"${TRACE}.network"
    [[ "${FAIL_AT}" != after_create ]] || exit 4
    ;;
  "network inspect")
    grep -Fxq -- "${!#}" "${TRACE}.network"
    ;;
  "network rm"|"network remove")
    grep -Fxq -- "${!#}" "${TRACE}.network" || exit 1
    [[ "${FAIL_AT}" != compare_rm ]] || exit 6
    rm "${TRACE}.network"
    echo "remove ${!#}" >>"${TRACE}"
    ;;
  "compose "*)
    [[ " $* " == *" run "* ]] || exit 1
    echo "run ${NETWORK_MODE}" >>"${TRACE}"
    if [[ "${FAIL_AT}" == compare* ]]; then
      echo "{}" >"${TRACE}.expected"
      timeout 90s python3 "${VI_SRC}/script/local/e2e.py" --expected "${TRACE}.expected"
      exit
    fi
    [[ "${FAIL_AT}" != run ]] || exit 5
    echo "E2E PASS"
    ;;
  "ps "*) exit 0 ;;
  *) exit 1 ;;
esac
EOF
  chmod +x "${repo}/script/build.sh" "${bin}/docker"
  run env PATH="${bin}:${PATH}" TRACE="${trace}" FAIL_AT="$1" "${repo}/script/local/e2e.sh"
  cat "${trace}"
}

assert_e2e_failure() {
  [ "${status}" -ne 0 ]
  [ "${output##*$'\n'}" = "E2E FAIL" ]
}

assert_e2e_cleanup() {
  network="$(awk '$1 == "create" {print $2}' "${trace}")"
  [ -n "${network}" ]
  [ "$(cat "${trace}")" = "$(printf 'build\ncreate %s\nrun %s\nremove %s' "${network}" "${network}" "${network}")" ]
  [ ! -e "${trace}.network" ]
}

@test "e2e: build failure ends with E2E FAIL and exits nonzero" {
  run_fake_e2e build
  [ "$(cat "${trace}")" = build ]
  assert_e2e_failure
}

@test "e2e: network creation failure ends with E2E FAIL and exits nonzero" {
  run_fake_e2e create
  grep -q '^create ' "${trace}"
  assert_e2e_failure
}

@test "e2e: silent compose run failure ends with E2E FAIL and exits nonzero" {
  run_fake_e2e run
  grep -q '^run ' "${trace}"
  assert_e2e_failure
}

@test "e2e: successful runs use and remove distinct dedicated networks" {
  run_fake_e2e none
  [ "${status}" -eq 0 ]
  assert_e2e_cleanup
  local first="${network}"
  run_fake_e2e none
  [ "${status}" -eq 0 ]
  assert_e2e_cleanup
  [ "${first}" != "${network}" ]
}

@test "e2e: failed compose run removes its dedicated network" {
  run_fake_e2e run
  [ "${status}" -ne 0 ]
  assert_e2e_cleanup
}

@test "e2e: network creation reporting failure after allocation still removes the network" {
  run_fake_e2e after_create
  [ "${status}" -ne 0 ]
  local name
  name="$(awk '$1 == "create" {print $2}' "${trace}")"
  [ -n "${name}" ]
  [ "$(cat "${trace}")" = "$(printf 'build\ncreate %s\nremove %s' "${name}" "${name}")" ]
  [ ! -e "${trace}.network" ]
}

@test "e2e: comparison failure prints E2E FAIL exactly once" {
  run_fake_e2e compare
  assert_e2e_failure
  assert_e2e_cleanup
  [ "$(grep -cx 'E2E FAIL' <<<"${output}")" -eq 1 ]
}

@test "e2e: cleanup failure after a comparison failure still ends with E2E FAIL" {
  run_fake_e2e compare_rm
  assert_e2e_failure
}

@test "e2e: the recipe suppresses just's error message so E2E FAIL stays the last line" {
  [ "$(grep -B1 -E '^e2e:[[:space:]]*$' script/local/justfile.local | head -n1)" = '[no-exit-message]' ]
}

@test "e2e: README mentions just e2e" {
  grep -Eq '(^|[^[:alnum:]_])just e2e([^[:alnum:]_-]|$)' README.md
}
