#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${repo_root}"

./script/build.sh test

tag_env=()
if tags="$(git tag -l 'v*' --sort=-v:refname)" && head_tags="$(git tag --points-at HEAD -l 'v*')"; then
  tag_env=(-e VI_LATEST_TAG="${tags%%$'\n'*}" -e VI_HEAD_TAGS="${head_tags}")
fi

exec docker compose --env-file .env.generated --profile test run --rm -T --no-deps \
  -v "${repo_root}:/src/vision_interfaces:ro" \
  -e VI_SRC=/src/vision_interfaces \
  -e VI_WS=/tmp/vi_ws \
  "${tag_env[@]}" \
  test \
  bash -c 'source /opt/ros/humble/setup.bash && exec bats --print-output-on-failure "$@" "${VI_SRC}/test/bats/unit"' \
  bats "$@"
