#!/usr/bin/env bats

setup() {
  load test_helper
}

doc_check() {
  run python3 -I "${BATS_TEST_DIRNAME}/lib/doc_check.py" "${VI_SRC}" "$1"
  [ "${status}" -eq 0 ]
}

@test "doc: every msg/<Type>.msg has doc/msg/<Type>.md" {
  doc_check files
}

@test "doc: field table lists exactly the .msg fields with 意義/單位/座標系/範圍/未提供時的值" {
  doc_check fields
}

@test "doc: README links every type's doc" {
  doc_check index
}

@test "doc: written in Traditional Chinese" {
  doc_check zh-tw
}

@test "doc: Prompt is no longer marked 待定 (pending)" {
  run grep -n '待定' "${VI_SRC}/doc/msg/Prompt.md"
  [ "${status}" -eq 1 ]
}

@test "doc: every *Array doc states the empty / partial-failure policy (StepStatus.detail)" {
  local f
  for f in "${VI_SRC}"/doc/msg/*Array.md; do
    grep -q 'StepStatus.detail' "${f}" || { echo "missing StepStatus.detail: ${f##*/}"; return 1; }
    grep -q '0 個以上' "${f}" && { echo "still allows an empty array: ${f##*/}"; return 1; }
  done
  true
}
