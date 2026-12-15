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
