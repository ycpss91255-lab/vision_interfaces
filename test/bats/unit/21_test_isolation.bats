#!/usr/bin/env bats

setup() {
  load test_helper
}

fake_repo() {
  local repo="${BATS_TEST_TMPDIR}/repo"
  mkdir -p "${repo}/script/local" "${BATS_TEST_TMPDIR}/bin"
  cp "${VI_SRC}/script/local/test.sh" "${repo}/script/local/test.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' >"${repo}/script/build.sh"
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    'printf "%s\\n" "$*" >>"${FAKE_DOCKER_LOG}"' \
    'if [[ "$1" == "compose" && " $* " == *" run "* ]]; then exit "${FAKE_RUN_STATUS:-0}"; fi' \
    'exit 0' >"${BATS_TEST_TMPDIR}/bin/docker"
  chmod +x "${repo}/script/local/test.sh" "${repo}/script/build.sh" "${BATS_TEST_TMPDIR}/bin/docker"
}

run_fake_test_sh() {
  local log="$1" run_status="$2"
  : >"${log}"
  run env PATH="${BATS_TEST_TMPDIR}/bin:${PATH}" FAKE_DOCKER_LOG="${log}" FAKE_RUN_STATUS="${run_status}" \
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
