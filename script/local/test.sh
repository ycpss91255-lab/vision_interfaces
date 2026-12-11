#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${repo_root}"

./script/build.sh test

tag_env=()
if tags="$(git tag -l 'v*' --sort=-v:refname)" && head_tags="$(git tag --points-at HEAD -l 'v*')"; then
  tag_env=(-e VI_LATEST_TAG="${tags%%$'\n'*}" -e VI_HEAD_TAGS="${head_tags}")
fi

network="vi-test-$$-$(date +%s%N)"
cleanup() {
  docker network inspect "${network}" >/dev/null 2>&1 || return 0
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    docker ps -aq --filter "network=${network}" | xargs -r docker rm -f >/dev/null 2>&1 || true
    docker network rm "${network}" >/dev/null 2>&1 && return 0
    sleep 1
  done
  docker network rm "${network}" >/dev/null
}
trap cleanup EXIT
docker network create --driver bridge "${network}" >/dev/null

status=0
NETWORK_MODE="${network}" IPC_MODE=private \
  docker compose --env-file .env.generated --profile test run --rm -T --no-deps \
  -v "${repo_root}:/src/vision_interfaces:ro" \
  -e VI_SRC=/src/vision_interfaces \
  -e VI_WS=/tmp/vi_ws \
  -e VI_HOST_NET_NS="$(readlink /proc/self/ns/net)" \
  -e VI_HOST_IPC_NS="$(readlink /proc/self/ns/ipc)" \
  "${tag_env[@]}" \
  test \
  bash -c 'source /opt/ros/humble/setup.bash && exec bats --print-output-on-failure "$@" "${VI_SRC}/test/bats/unit"' \
  bats "$@" || status=$?
exit "${status}"
