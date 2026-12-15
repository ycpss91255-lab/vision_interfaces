#!/usr/bin/env bats

setup() {
  load test_helper
  doc="${VI_SRC}/doc/msg/Frame.md"
}

missing_value() {
  awk -F '|' -v field="$1" '
    { gsub(/[`[:space:]]/, "") }
    $2 == "欄位" {
      for (i = 3; i < NF; i++)
        if ($i == "未提供時的值") col = i
    }
    col && $2 == field { print $col; exit }
  ' "${doc}"
}

assert_empty_message() {
  local value="$1"
  [[ "${value}" != *不可省略* ]]
  [[ "${value}" == *空訊息* ]]
  [[ "${value}" =~ width(為0)?、height(皆|均|都)?為0([^0-9]|$) ]]
}

@test "doc: Frame color remains required" {
  [[ "$(missing_value color)" == *不可省略* ]]
}

@test "doc: Frame missing depth is an empty image" {
  local value
  value="$(missing_value depth)"
  assert_empty_message "${value}"
  [[ "${value}" == *data為空* ]]
}

@test "doc: Frame missing camera_info has zero intrinsics" {
  local value
  value="$(missing_value camera_info)"
  assert_empty_message "${value}"
  [[ "${value}" =~ k(全|皆|均|都)為0([^0-9]|$) ]]
}

@test "doc: Frame notes check for missing inputs by width" {
  local notes
  notes="$(awk '/^## 注意$/ { active = 1; next } /^## / { active = 0 } active' "${doc}")"
  grep -Eq 'depth\.width[[:space:]]*==[[:space:]]*0([^0-9]|$)' <<<"${notes}"
  grep -Eq 'camera_info\.width[[:space:]]*==[[:space:]]*0([^0-9]|$)' <<<"${notes}"
}
