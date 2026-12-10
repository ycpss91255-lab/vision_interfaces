#!/usr/bin/env bats

setup() {
  load test_helper
  ros2() {
    printf '%s\n' \
      'uint8 STATUS_OK=0' \
      'uint8 STATUS_BAD = 1' \
      'RequestHeader header' \
      '	uint8 NESTED=3' \
      'uint8 status' \
      'string s "a=b"'
  }
}

@test "vi_constants: top-level constants as type NAME=value, with or without spaces around =" {
  run vi_constants T
  [ "${status}" -eq 0 ]
  [ "${output}" = $'uint8 STATUS_OK=0\nuint8 STATUS_BAD=1' ]
}

@test "vi_top_level_fields: constants are not fields, with or without spaces around =" {
  run vi_top_level_fields T
  [ "${status}" -eq 0 ]
  [ "${output}" = $'vision_interfaces/RequestHeader header\nuint8 status\nstring s' ]
}

@test "doc_check: constants are not fields; an undocumented constant fails" {
  local r="${BATS_TEST_TMPDIR}/repo"
  mkdir -p "${r}/msg" "${r}/doc/msg"
  printf '%s\n' 'uint8 STATUS_OK=0' 'uint8 STATUS_BAD = 1' 'uint8 status' >"${r}/msg/T.msg"
  printf '%s\n' '# T' '' '| 欄位 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |' \
    '|---|---|---|---|---|---|' '| `status` | 狀態 | 無 | 不適用 | 常數之一 | 不可省略 |' \
    '' 'STATUS_OK' >"${r}/doc/msg/T.md"
  run python3 -I "${BATS_TEST_DIRNAME}/lib/doc_check.py" "${r}" fields
  [ "${status}" -eq 0 ]
  run python3 -I "${BATS_TEST_DIRNAME}/lib/doc_check.py" "${r}" constants
  [ "${status}" -eq 1 ]
  [[ "${output}" == *"STATUS_BAD"*"not mentioned"* ]]
  [[ "${output}" != *"parsed as a field"* ]]
}
