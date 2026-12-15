#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${repo_root}"

cleanup() {
  docker network inspect "${network}" >/dev/null 2>&1 || return 0
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    docker ps -aq --filter "network=${network}" | xargs -r docker rm -f >/dev/null 2>&1 || true
    docker network rm "${network}" >/dev/null 2>&1 && return 0
    sleep 1
  done
  docker network rm "${network}" >/dev/null
}

finish() {
  local status=$?
  local reported=$(( status == 42 ))
  if [[ -n "${network}" ]]; then
    cleanup || { status=$?; reported=0; }
  fi
  if (( status != 0 && ! reported )); then
    echo "E2E FAIL"
  fi
  exit "${status}"
}

network=""
trap finish EXIT
./script/build.sh test
network="vi-e2e-$$-$(date +%s%N)"
docker network create --driver bridge "${network}" >/dev/null

NETWORK_MODE="${network}" IPC_MODE=private \
  docker compose --env-file .env.generated --profile test run --rm -T --no-deps \
  -v "${repo_root}:/src/vision_interfaces:ro" \
  test bash -ec '
    source /opt/ros/humble/setup.bash
    mkdir -p /tmp/vi_ws
    cd /tmp/vi_ws
    colcon build --base-paths /src/vision_interfaces
    source install/setup.bash
    exec python3 /src/vision_interfaces/script/local/e2e.py
  '
