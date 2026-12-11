#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${repo_root}"

./script/build.sh test

latest_tag="$(git tag -l 'v*' --sort=-v:refname | sed -n 1p)"
head_tags="$(git tag --points-at HEAD -l 'v*')"

exec docker compose --env-file .env.generated --profile test run --rm -T --no-deps \
  -v "${repo_root}:/src/vision_interfaces:ro" \
  -e VI_SRC=/src/vision_interfaces \
  -e VI_WS=/tmp/vi_ws \
  -e VI_LATEST_TAG="${latest_tag}" \
  -e VI_HEAD_TAGS="${head_tags}" \
  test \
  bash -c 'source /opt/ros/humble/setup.bash && exec bats --print-output-on-failure "$@" "${VI_SRC}/test/bats/unit"' \
  bats "$@"
