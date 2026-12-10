#!/usr/bin/env bats

setup() {
  load test_helper
  CHECK="${BATS_TEST_DIRNAME}/lib/comment_check.py"
}

plant() {
  mkdir -p "$(dirname "${BATS_TEST_TMPDIR}/repo/$1")"
  printf '%b' "$2" >"${BATS_TEST_TMPDIR}/repo/$1"
}

@test "comments: tracked files outside .base/ carry no explanatory comments" {
  run python3 -I "${CHECK}" "${VI_SRC}"
  [ "${status}" -eq 0 ]
}

@test "comments: the checker flags every comment syntax it covers" {
  plant script/a.sh '#!/usr/bin/env bash\n# note\necho hi\n'
  plant msg/A.msg 'uint8 X=1 # note\nstring s "a#b"\n'
  plant ci.yaml 'on: push # note\nkey: "v # kept"\n'
  plant setup.toml 'a = 1 # note\n'
  plant Dockerfile '# syntax=docker/dockerfile:1\n# note\nFROM x\n'
  plant lib/m.py '"""doc"""\nx = 1  # note\ndef f():\n    """doc"""\n'
  plant src/main.rs '//! doc\n/// doc\nfn main() { let s = "//x"; } /* note */\n'
  plant config/.gitkeep 'note\n'
  plant .gitignore '# managed by someone\nx\n'
  run python3 -I "${CHECK}" "${BATS_TEST_TMPDIR}/repo"
  [ "${status}" -eq 1 ]
  [[ "${output}" == *"script/a.sh:2: # note"* ]]
  [[ "${output}" == *"msg/A.msg:1: # note"* ]]
  [[ "${output}" == *"ci.yaml:1: # note"* ]]
  [[ "${output}" == *"setup.toml:1: # note"* ]]
  [[ "${output}" == *"Dockerfile:2: # note"* ]]
  [[ "${output}" == *"lib/m.py:1:"* ]]
  [[ "${output}" == *"lib/m.py:2: # note"* ]]
  [[ "${output}" == *"lib/m.py:4:"* ]]
  [[ "${output}" == *"src/main.rs:1: //! doc"* ]]
  [[ "${output}" == *"src/main.rs:2: /// doc"* ]]
  [[ "${output}" == *"src/main.rs:3: /* note */"* ]]
  [[ "${output}" == *"config/.gitkeep:1: note"* ]]
  [[ "${output}" == *".gitignore:1: # managed by someone"* ]]
  [[ "${output}" == *"total: 13"* ]]
}

@test "comments: the checker flags prose that only starts with a tool name" {
  plant script/a.sh '#!/usr/bin/env bash\n# shellcheck publishes warnings\necho hi\n'
  plant Dockerfile '# hadolint is run in CI\nFROM x\n'
  plant test/a.bats '#!/usr/bin/env bats\n# bats runs this file\n'
  plant ci.yaml '# syntax highlighting only\non: push\n'
  run python3 -I "${CHECK}" "${BATS_TEST_TMPDIR}/repo"
  [ "${status}" -eq 1 ]
  [[ "${output}" == *"script/a.sh:2: # shellcheck publishes warnings"* ]]
  [[ "${output}" == *"Dockerfile:1: # hadolint is run in CI"* ]]
  [[ "${output}" == *"test/a.bats:2: # bats runs this file"* ]]
  [[ "${output}" == *"ci.yaml:1: # syntax highlighting only"* ]]
  [[ "${output}" == *"total: 4"* ]]
}

@test "comments: the checker allows every real tool directive form" {
  plant script/a.sh '#!/usr/bin/env bash\n# shellcheck shell=bash\n# shellcheck source=/dev/null\n# shellcheck enable=require-variable-braces\n# shellcheck disable=SC2034\n'
  plant Dockerfile '# syntax=docker/dockerfile:1\n# hadolint global ignore=DL3008\n# hadolint shell=bash\n# hadolint ignore=DL3006\nFROM x\n'
  plant test/a.bats '#!/usr/bin/env bats\n# bats file_tags=lint\n# bats test_tags=fast\n'
  run python3 -I "${CHECK}" "${BATS_TEST_TMPDIR}/repo"
  [ "${status}" -eq 0 ]
}

@test "comments: the checker allows tool directives and skips .base/, symlinks and ignored files" {
  plant script/a.sh '#!/usr/bin/env bash\n# shellcheck disable=SC1091\necho "#x"\n'
  plant Dockerfile '# syntax=docker/dockerfile:1\n# hadolint ignore=DL3008\nFROM x\n'
  plant msg/A.msg '# SPDX-License-Identifier: Apache-2.0\nstring s "a # b"\n'
  plant config/.gitkeep ''
  plant .base/x.sh '# vendored\n'
  plant .gitignore '# managed by template (do not remove)\ncompose.yaml\n'
  plant .gitattributes '# managed by template: line endings begin (do not remove)\n* text=auto eol=lf\n# managed by template: line endings end (do not remove)\n'
  plant compose.yaml '# generated\n'
  ln -s .base/x.sh "${BATS_TEST_TMPDIR}/repo/link.sh"
  run python3 -I "${CHECK}" "${BATS_TEST_TMPDIR}/repo"
  [ "${status}" -eq 0 ]
}
