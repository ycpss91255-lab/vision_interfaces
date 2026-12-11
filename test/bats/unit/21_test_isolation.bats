#!/usr/bin/env bats

setup() {
  load test_helper
}

fake_repo() {
  local repo="${BATS_TEST_TMPDIR}/repo"
  mkdir -p "${repo}/script/local" "${BATS_TEST_TMPDIR}/bin"
  cp "${VI_SRC}/script/local/test.sh" "${repo}/script/local/test.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' >"${repo}/script/build.sh"
  printf '#!/usr/bin/env bash\n' >"${BATS_TEST_TMPDIR}/bin/docker"
  cat >>"${BATS_TEST_TMPDIR}/bin/docker" <<'EOF'
printf "%s\n" "$*" >>"${FAKE_DOCKER_LOG}"
s="${FAKE_DOCKER_STATE}"
case "$1 ${2:-}" in
  "network create")
    [[ "${FAKE_CREATE:-ok}" == fail ]] && exit 1
    touch "${s}/net"
    [[ "${FAKE_CREATE:-ok}" == ok ]]
    exit
    ;;
  "network inspect")
    [[ -e "${s}/net" ]]
    exit
    ;;
  "network rm")
    if [[ ! -e "${s}/net" ]]; then echo "Error: network ${!#} not found" >&2; exit 1; fi
    if [[ -e "${s}/ctr" ]]; then echo "Error: network ${!#} has active endpoints" >&2; exit 1; fi
    rm -f "${s}/net"
    touch "${s}/net_removed"
    exit 0
    ;;
esac
case "$1" in
  ps) [[ -e "${s}/ctr" ]] && echo c1; exit 0 ;;
  rm)
    rm -f "${s}/ctr"
    if [[ -n "${FAKE_RM_RACE:-}" ]]; then echo "Error: removal of container c1 is already in progress" >&2; exit 1; fi
    exit 0
    ;;
  compose)
    if [[ " $* " == *" run "* ]]; then
      [[ -n "${FAKE_LEAVE_CONTAINER:-}" ]] && touch "${s}/ctr"
      exit "${FAKE_RUN_STATUS:-0}"
    fi
    ;;
esac
exit 0
EOF
  chmod +x "${repo}/script/local/test.sh" "${repo}/script/build.sh" "${BATS_TEST_TMPDIR}/bin/docker"
}

run_fake_test_sh() {
  local log="$1" run_status="$2"
  : >"${log}"
  rm -rf "${BATS_TEST_TMPDIR}/state"
  mkdir -p "${BATS_TEST_TMPDIR}/state"
  run env PATH="${BATS_TEST_TMPDIR}/bin:${PATH}" FAKE_DOCKER_LOG="${log}" FAKE_RUN_STATUS="${run_status}" \
    FAKE_DOCKER_STATE="${BATS_TEST_TMPDIR}/state" \
    "${BATS_TEST_TMPDIR}/repo/script/local/test.sh"
}

created_network() {
  awk '$1 == "network" && $2 == "create" { print $NF }' "$1"
}

assert_network_lifecycle() {
  local log="$1" name
  cat "${log}"
  name="$(created_network "${log}")"
  [ -n "${name}" ]
  [ "$(wc -l <<<"${name}")" -eq 1 ]
  awk -v n="${name}" '
    $1 == "network" && $2 == "create" && $NF == n { c = NR }
    $1 == "compose" && / run / { r = NR }
    $1 == "network" && ($2 == "rm" || $2 == "remove") && $NF == n { d = NR }
    END { exit !(c && r && d && c < r && r < d) }
  ' "${log}"
}

@test "isolation: the test container does not share the host network namespace" {
  [ -n "${VI_HOST_NET_NS:-}" ]
  local mine
  mine="$(readlink /proc/self/ns/net)"
  echo "container=${mine} host=${VI_HOST_NET_NS}"
  [ "${mine}" != "${VI_HOST_NET_NS}" ]
}

@test "isolation: the test container does not share the host IPC namespace" {
  [ -n "${VI_HOST_IPC_NS:-}" ]
  local mine
  mine="$(readlink /proc/self/ns/ipc)"
  echo "container=${mine} host=${VI_HOST_IPC_NS}"
  [ "${mine}" != "${VI_HOST_IPC_NS}" ]
}

@test "isolation: the test container sees only lo and its own eth interfaces" {
  local ifaces
  ifaces="$(ls /sys/class/net)"
  echo "${ifaces}"
  run grep -Evx 'lo|eth[0-9]+' <<<"${ifaces}"
  [ "${status}" -eq 1 ]
}

@test "isolation: test.sh creates a dedicated network before the run and removes it after a passing run" {
  fake_repo
  run_fake_test_sh "${BATS_TEST_TMPDIR}/ok.log" 0
  [ "${status}" -eq 0 ]
  assert_network_lifecycle "${BATS_TEST_TMPDIR}/ok.log"
}

@test "isolation: test.sh removes the dedicated network after a failing run and keeps the exit code" {
  fake_repo
  run_fake_test_sh "${BATS_TEST_TMPDIR}/fail.log" 3
  [ "${status}" -eq 3 ]
  assert_network_lifecycle "${BATS_TEST_TMPDIR}/fail.log"
}

@test "isolation: test.sh uses a different network name on every run" {
  fake_repo
  run_fake_test_sh "${BATS_TEST_TMPDIR}/a.log" 0
  run_fake_test_sh "${BATS_TEST_TMPDIR}/b.log" 0
  local a b
  a="$(created_network "${BATS_TEST_TMPDIR}/a.log")"
  b="$(created_network "${BATS_TEST_TMPDIR}/b.log")"
  echo "first=${a} second=${b}"
  [ -n "${a}" ]
  [ -n "${b}" ]
  [ "${a}" != "${b}" ]
}

@test "isolation: test.sh removes containers still attached to the dedicated network before removing it" {
  fake_repo
  FAKE_LEAVE_CONTAINER=1 run_fake_test_sh "${BATS_TEST_TMPDIR}/attached.log" 0
  cat "${BATS_TEST_TMPDIR}/attached.log"
  echo "${output}"
  [ -e "${BATS_TEST_TMPDIR}/state/net_removed" ]
  [ ! -e "${BATS_TEST_TMPDIR}/state/ctr" ]
}

@test "isolation: test.sh removes the dedicated network when network create fails after creating it" {
  fake_repo
  FAKE_CREATE=made-then-fail run_fake_test_sh "${BATS_TEST_TMPDIR}/made.log" 0
  cat "${BATS_TEST_TMPDIR}/made.log"
  echo "${output}"
  [ "${status}" -ne 0 ]
  [ -e "${BATS_TEST_TMPDIR}/state/net_removed" ]
}

@test "isolation: test.sh cleans up quietly when the dedicated network was never created" {
  fake_repo
  FAKE_CREATE=fail run_fake_test_sh "${BATS_TEST_TMPDIR}/never.log" 0
  cat "${BATS_TEST_TMPDIR}/never.log"
  echo "${output}"
  [ "${status}" -ne 0 ]
  [[ "${output}" != *"not found"* ]]
  ! grep -q ' run ' "${BATS_TEST_TMPDIR}/never.log"
}

@test "isolation: test.sh still removes the dedicated network when compose is already removing the container" {
  fake_repo
  FAKE_LEAVE_CONTAINER=1 FAKE_RM_RACE=1 run_fake_test_sh "${BATS_TEST_TMPDIR}/race.log" 0
  cat "${BATS_TEST_TMPDIR}/race.log"
  echo "${output}"
  [ -e "${BATS_TEST_TMPDIR}/state/net_removed" ]
}
