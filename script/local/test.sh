#!/usr/bin/env bash
# `just test`: everything runs in Docker, nothing is built on the host.
#   1. build the devel-test image via base build.sh (ROS 2 Humble from
#      setup.toml's BASE_IMAGE build arg, plus bats)
#   2. in that image, run the bats specs under test/bats/unit/. The specs
#      colcon build the package themselves, into a scratch dir inside the
#      container, so the bind mount stays read-only and no build/
#      install/ log/ lands in the repo.
# Extra args are passed to bats, e.g. `just test --filter Instance`.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${repo_root}"

./script/build.sh test

# compose needs the generated values (IMAGE_NAME, PRIVILEGED, ...) that
# build.sh just (re)wrote; base wrappers source the same file.
exec docker compose --env-file .env.generated --profile test run --rm -T --no-deps \
  -v "${repo_root}:/src/vision_interfaces:ro" \
  -e VI_SRC=/src/vision_interfaces \
  -e VI_WS=/tmp/vi_ws \
  test \
  bash -c 'source /opt/ros/humble/setup.bash && exec bats --print-output-on-failure "$@" "${VI_SRC}/test/bats/unit"' \
  bats "$@"
