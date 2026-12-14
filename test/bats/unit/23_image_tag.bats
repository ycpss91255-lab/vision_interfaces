#!/usr/bin/env bats

setup() {
  load test_helper
  mkdir -p "${BATS_TEST_TMPDIR}/bin"
  printf '#!/usr/bin/env bash\nexec python3 -I %q "$@"\n' \
    "${VI_SRC}/.base/dockerfile/toml_bridge.py" >"${BATS_TEST_TMPDIR}/bin/toml-bridge"
  chmod +x "${BATS_TEST_TMPDIR}/bin/toml-bridge"
}

local_image_name() {
  local dir="${BATS_TEST_TMPDIR}/$1" manual="${2:-}"
  mkdir -p "${dir}"
  cp "${VI_SRC}/setup.toml" "${dir}/setup.toml"
  if [[ -n "${manual}" ]]; then
    printf '[[image.rules]]\nrule = "string:%s"\n' "${manual}" >"${dir}/setup.local.toml"
  fi
  env -u BASE_PATH \
    PATH="${BATS_TEST_TMPDIR}/bin:${PATH}" \
    _SETUP_SCRIPT_DIR="${VI_SRC}/.base/dist/script/docker/wrapper" \
    bash -c '
      lib="$1/.base/dist/script/docker/lib"
      source "${lib}/_lib.sh" || exit 1
      source "${lib}/setup_detect.sh" || exit 1
      name=""
      detect_image_name name "$2" || exit 1
      printf "%s\n" "${name}"
    ' _ "${VI_SRC}" "${dir}"
}

@test "image: two worktree checkouts resolve different local image names" {
  local a b
  a="$(local_image_name checkouts/vision_interfaces-feat-a)"
  b="$(local_image_name checkouts/vision_interfaces-feat-b)"
  echo "vision_interfaces-feat-a -> ${a}"
  echo "vision_interfaces-feat-b -> ${b}"
  [ "${a}" = "vision_interfaces-feat-a" ]
  [ "${b}" = "vision_interfaces-feat-b" ]
}

@test "image: the main checkout (and CI's) still resolves vision_interfaces" {
  local name
  name="$(local_image_name checkouts/vision_interfaces)"
  echo "vision_interfaces -> ${name}"
  [ "${name}" = "vision_interfaces" ]
}

@test "image: a manual setup.local.toml image rule wins over the derived name" {
  local name
  name="$(local_image_name checkouts/vision_interfaces-feat-a manual_name)"
  echo "vision_interfaces-feat-a + setup.local.toml string:manual_name -> ${name}"
  [ "${name}" = "manual_name" ]
}

@test "image: build-worker publishes under image_name vision_interfaces (CI and release unchanged)" {
  run python3 -I "${BATS_TEST_DIRNAME}/lib/ci_check.py" "${VI_SRC}" build-worker-image-name
  [ "${status}" -eq 0 ]
}

@test "image: inside a *_ws workspace the main checkout keeps vision_interfaces and worktrees get their own names" {
  local main a b
  main="$(local_image_name demo_ws/src/vision_interfaces)"
  a="$(local_image_name demo_ws/.worktrees/vision_interfaces-feat-a)"
  b="$(local_image_name demo_ws/.worktrees/vision_interfaces-feat-b)"
  echo "demo_ws/src/vision_interfaces -> ${main}"
  echo "demo_ws/.worktrees/vision_interfaces-feat-a -> ${a}"
  echo "demo_ws/.worktrees/vision_interfaces-feat-b -> ${b}"
  [ "${main}" = "vision_interfaces" ]
  [ "${a}" = "vision_interfaces-feat-a" ]
  [ "${b}" = "vision_interfaces-feat-b" ]
}
