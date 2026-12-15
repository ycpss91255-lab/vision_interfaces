#!/usr/bin/env bats

setup() {
  load test_helper
  cd "${VI_SRC}"
  RELEASE_EXTRA_FILES="$(python3 -I -c '
import sys
import yaml

workflow = yaml.safe_load(sys.stdin)
print(workflow["jobs"]["call-release"]["with"].get("extra_files", ""))
' < .github/workflows/main.yaml)"
  export RELEASE_EXTRA_FILES
}

@test "release: call-release extra_files includes msg, package.xml, CMakeLists.txt and LICENSE" {
  python3 -I - <<'PY'
import os

required = {"msg", "package.xml", "CMakeLists.txt", "LICENSE"}
missing = required.difference(os.environ["RELEASE_EXTRA_FILES"].split())
if missing:
    raise SystemExit("extra_files missing: " + " ".join(sorted(missing)))
PY
}

@test "release: tarball contains all 15 messages, package.xml, CMakeLists.txt and LICENSE" {
  local name=vision_interfaces-v0.0.0
  bash .base/script/ci/release-archive.sh \
    .base/script/ci/release/archive.manifest "${BATS_TEST_TMPDIR}/${name}" > /dev/null
  tar czf "${BATS_TEST_TMPDIR}/${name}.tar.gz" -C "${BATS_TEST_TMPDIR}" "${name}"
  python3 -I - "${BATS_TEST_TMPDIR}/${name}.tar.gz" "${name}" <<'PY'
import sys
import tarfile
from pathlib import Path

messages = {str(p) for p in Path("msg").glob("*.msg")}
if len(messages) != 15:
    raise SystemExit(f"expected 15 source messages, found {len(messages)}")
prefix = sys.argv[2] + "/"
with tarfile.open(sys.argv[1]) as archive:
    files = {m.name[len(prefix):] for m in archive if m.isfile() and m.name.startswith(prefix)}
missing = (messages | {"package.xml", "CMakeLists.txt", "LICENSE"}) - files
if missing:
    raise SystemExit("tarball missing: " + " ".join(sorted(missing)))
PY
}
