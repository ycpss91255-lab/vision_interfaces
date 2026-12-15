#!/usr/bin/env bats

setup() {
  load test_helper
  mark="$(failure_rules MarkOffset)"
  result="$(failure_rules MarkOffsetResult)"
}

failure_rules() {
  awk '
    /^## 失敗與 NaN$/ { active = 1; next }
    /^## / { active = 0 }
    active { gsub(/[`*[:space:]]/, ""); print }
  ' "${VI_SRC}/doc/msg/$1.md"
}

@test "doc: MarkOffsetResult does not assign NaN to all numeric fields on failure" {
  [[ -n "${result}" ]]
  run grep -E '數值欄位(一律|全部|全|皆|均|都)?(為|是)NaN|失敗時?，?(所有|全部)欄位.*NaN' <<<"${result}"
  [ "${status}" -eq 1 ]
}

@test "doc: MarkOffset and MarkOffsetResult keep diagnostics when a mark is too small (2, 4)" {
  local rules
  for rules in "${mark}" "${result}"; do
    grep -Eq '太小.*dx、dy、dz(皆|均|都)?為NaN.*scale_m_per_px、feature_row_px、feature_col_px.*照實輸出' <<<"${rules}"
  done
  grep '太小' <<<"${result}" | grep -E '2、4|STATUS_MARK_A_TOO_SMALL.*STATUS_MARK_B_TOO_SMALL'
}

assert_out_of_range_rule() {
  local rule
  rule="$(grep 'STATUS_OUT_OF_RANGE' <<<"$1")"
  grep -Eq '比照.*太小' <<<"${rule}"
  grep -Eq 'dx、dy、dz(皆|均|都)?為NaN' <<<"${rule}"
  grep -Eq '診斷欄位[^。]*照實輸出' <<<"${rule}"
  grep -Eq 'reason.*(哪個|哪一個)mark.*條件.*實際值.*允許範圍' <<<"${rule}"
}

@test "doc: MarkOffset specifies STATUS_OUT_OF_RANGE offsets, diagnostics and reason" {
  assert_out_of_range_rule "${mark}"
}

@test "doc: MarkOffsetResult specifies STATUS_OUT_OF_RANGE offsets, diagnostics and reason" {
  assert_out_of_range_rule "${result}"
}

@test "doc: MarkOffset and MarkOffsetResult use DEPTH_NOT_RUN when depth assistance did not run" {
  grep -Eq '^\| `depth_check`.*深度輔助(沒有|未)執行.*DEPTH_NOT_RUN' "${VI_SRC}/doc/msg/MarkOffset.md"
  grep -E 'depth_check.*深度輔助(沒有|未)執行.*DEPTH_NOT_RUN|深度輔助(沒有|未)執行.*depth_check.*DEPTH_NOT_RUN' <<<"${result}"
}

@test "doc: MarkOffset and MarkOffsetResult use DEPTH_NOT_RUN for invalid input and never assign NaN to depth_check" {
  local rules
  for rules in "${mark}" "${result}"; do
    grep -E 'STATUS_INPUT_INVALID.*depth_check為DEPTH_NOT_RUN' <<<"${rules}"
    run grep -E 'depth_check[^，。；不非]*(為|是|設成|填入|=)NaN' <<<"${rules}"
    [ "${status}" -eq 1 ]
  done
}

@test "doc: MarkOffset and MarkOffsetResult set only scale_m_per_px to NaN when no finite scale exists" {
  local rules
  for rules in "${mark}" "${result}"; do
    grep -Eq '太小.*算不出有限的比例時，[^。]*scale_m_per_px為NaN，feature_row_px、feature_col_px仍照實輸出' <<<"${rules}"
    run grep -E '算不出有限的比例[^。]*(診斷欄位(皆|均|都|全部)?為NaN|feature_(row|col)_px(皆|均|都)?為NaN)' <<<"${rules}"
    [ "${status}" -eq 1 ]
  done
}

@test "doc: MarkOffset and MarkOffsetResult limit the no-zero-for-failure rule to float fields" {
  local rules
  for rules in "${mark}" "${result}"; do
    grep -q '沒有任何浮點欄位以0代表失敗' <<<"${rules}"
    run grep -q '沒有任何欄位以0代表失敗' <<<"${rules}"
    [ "${status}" -eq 1 ]
  done
}
