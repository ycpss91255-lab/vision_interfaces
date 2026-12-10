# Shared helpers for the vision_interfaces unit specs. Runs inside the
# ROS 2 Humble devel-test container (see script/local/test.sh).

VI_SRC="${VI_SRC:-$(cd "${BATS_TEST_DIRNAME}/../../.." && pwd)}"
VI_WS="${VI_WS:-/tmp/vi_ws}"
VI_FIXTURES="${BATS_TEST_DIRNAME}/fixtures"
export VI_SRC VI_WS

# colcon build this repo once per container run; every interface spec
# file calls this from setup_file, the first one does the work and
# records the exit status + log, the rest reuse them.
vi_build_once() {
  if [[ ! -f "${VI_WS}/build.status" ]]; then
    mkdir -p "${VI_WS}"
    local rc=0
    (
      cd "${VI_WS}" &&
        COLCON_LOG_PATH="${VI_WS}/log" colcon build \
          --base-paths "${VI_SRC}" \
          --build-base "${VI_WS}/build" \
          --install-base "${VI_WS}/install" \
          --event-handlers console_direct+
    ) >"${VI_WS}/build.log" 2>&1 || rc=$?
    echo "${rc}" >"${VI_WS}/build.status"
  fi
  if [[ -f "${VI_WS}/install/setup.bash" ]]; then
    # shellcheck disable=SC1091
    source "${VI_WS}/install/setup.bash"
  fi
}

# Top-level fields of vision_interfaces/msg/<Type> as "type name" lines,
# one per field, in declaration order. Nested (indented) definitions,
# comments, constants and default values are dropped; package-relative
# types are qualified so `RequestHeader header` and
# `vision_interfaces/RequestHeader header` compare equal.
vi_top_level_fields() {
  local type="$1" shown
  shown="$(ros2 interface show "vision_interfaces/msg/${type}")" || return
  awk '
    BEGIN {
      split("bool byte char float32 float64 int8 uint8 int16 uint16 int32 uint32 int64 uint64 string wstring", p, " ")
      for (i in p) prim[p[i]] = 1
    }
    /^[ \t]/ { next }                 # nested definition
    { sub(/#.*/, "") }                 # comment
    NF < 2 { next }
    /^[^ \t]+[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*=/ { next }  # constant
    {
      t = $1; base = t; suffix = ""
      if (match(base, /\[.*\]$/)) { suffix = substr(base, RSTART); base = substr(base, 1, RSTART - 1) }
      bare = base; sub(/<=.*/, "", bare)
      if (base == "Header") base = "std_msgs/Header"
      else if (base !~ /\// && !(bare in prim)) base = "vision_interfaces/" base
      print base suffix " " $2
    }
  ' <<<"${shown}"
}

# Assert the top-level fields of <Type> equal fixtures/<Type>.fields.
assert_fields_match_fixture() {
  local type="$1" actual
  actual="$(vi_top_level_fields "${type}")" || {
    echo "ros2 interface show vision_interfaces/msg/${type} failed" >&2
    return 1
  }
  diff -u --label "expected ${type}" --label "actual ${type}" \
    "${VI_FIXTURES}/${type}.fields" <(printf '%s\n' "${actual}")
}

vi_constants() {
  local type="$1" shown
  shown="$(ros2 interface show "vision_interfaces/msg/${type}")" || return
  awk '
    /^[ \t]/ { next }
    { sub(/#.*/, "") }
    !/^[^ \t]+[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*=/ { next }
    {
      t = $1
      rest = substr($0, length(t) + 1)
      eq = index(rest, "=")
      name = substr(rest, 1, eq - 1); val = substr(rest, eq + 1)
      gsub(/^[ \t]+|[ \t]+$/, "", name); gsub(/^[ \t]+|[ \t]+$/, "", val)
      print t " " name "=" val
    }
  ' <<<"${shown}"
}

assert_constants_match_fixture() {
  local type="$1" actual
  actual="$(vi_constants "${type}")" || {
    echo "ros2 interface show vision_interfaces/msg/${type} failed" >&2
    return 1
  }
  diff -u --label "expected ${type} constants" --label "actual ${type} constants" \
    "${VI_FIXTURES}/${type}.constants" <(printf '%s\n' "${actual}")
}
