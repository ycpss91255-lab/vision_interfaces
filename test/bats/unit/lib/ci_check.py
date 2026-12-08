#!/usr/bin/env python3
"""CI required-check (`gate`) checks for vision_interfaces (issue #1,
ycpss91255-lab/.github#77).

Usage: ci_check.py <repo_root> <check>
  checks: exists | triggers | aggregates | needs-just-test | needs-build-worker
          | build-worker-base-image | build-worker-build-args | build-worker-platforms
          | build-worker-merge-group | unit-test-timeout

Contract:
  A job in .github/workflows/*.y[a]ml whose check name is `gate` (its
  `name:`, or its id when it has no name). It is a plain job (runs-on),
  not a reusable-workflow call, so the check name is exactly `gate`.
  Its workflow triggers on pull_request, push to main, merge_group.
  It needs >= 1 job, runs `if: always()`, and fails unless every needed
  result is success (reads needs.*.result and compares with success,
  the template ci-rollup pattern).
  Among the needed jobs, BOTH:
    - one with a step that runs `just test` (test/bats/unit/); and
    - one that calls base's docker build worker (build-worker.yaml;
      which platforms it builds is a separate check, below).
  The build worker alone does not count: it only runs the image smoke
  tests, not test/bats/unit/.
  Every job (any workflow) that calls build-worker.yaml passes
  `with.build_args` (multi-line KEY=VALUE) containing BASE_IMAGE equal
  to setup.toml's [[build.args]] BASE_IMAGE: the worker builds from the
  Dockerfile default (ubuntu:24.04) otherwise, so CI would not be Humble.
  More generally, every setup.toml [[build.args]] key that the Dockerfile
  declares (`ARG KEY` / `ARG KEY=default`) and whose setup.toml value
  differs from the Dockerfile default (or has none) must appear in that
  `with.build_args` with the same value: local builds (build.sh) apply
  setup.toml, the worker only the Dockerfile and build_args. A key the
  Dockerfile never declares has no effect on the build and is ignored.
  Every such job also passes `with.platforms` (comma-separated) that
  includes both linux/amd64 and linux/arm64 (D15): the worker's default
  is linux/amd64 only.
  When gate's workflow triggers on merge_group, every job in it that
  calls build-worker.yaml passes `with.merge_group_same_repo: 'true'`
  (the string). A merge_group payload carries no head repo, so the
  worker otherwise treats it as a fork PR and skips the build matrix,
  failing gate in the merge queue. Only maintainers can enqueue, so a
  merge_group run is a same-repo, trusted source.
  Every job gate needs that runs `just test` sets `timeout-minutes`,
  1..BUILD_WORKER_TIMEOUT (the build worker's own job timeout).
"""
import pathlib
import re
import sys

import yaml

# base build-worker.yaml (v0.43.0-rc9) job timeout-minutes.
BUILD_WORKER_TIMEOUT = 120


def load_toml(path):
    # Python 3.10 (Humble) has no tomllib; the image ships python3-toml.
    try:
        import tomllib
        with path.open("rb") as f:
            return tomllib.load(f)
    except ImportError:
        import toml
        return toml.load(str(path))


def setup_build_args(root):
    conf = load_toml(root / "setup.toml")
    return {a.get("key"): a.get("value") for a in conf.get("build", {}).get("args", [])}


def parse_build_args(value):
    args = {}
    for line in str(value or "").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        args[k.strip()] = v.strip()
    return args


def workflows(root):
    d = root / ".github" / "workflows"
    for p in sorted(list(d.glob("*.yaml")) + list(d.glob("*.yml"))):
        with p.open(encoding="utf-8") as f:
            yield p, (yaml.safe_load(f) or {})


def find_gate(root):
    for p, wf in workflows(root):
        for jid, job in (wf.get("jobs") or {}).items():
            if (job or {}).get("name", jid) == "gate":
                return p, wf, jid, job
    return None


def triggers(wf):
    # PyYAML (YAML 1.1) reads the bare key `on` as boolean True.
    on = wf.get("on", wf.get(True))
    if isinstance(on, str):
        return {on: None}
    if isinstance(on, list):
        return {k: None for k in on}
    return on or {}


def text(obj):
    return yaml.safe_dump(obj, allow_unicode=True)


def check_exists(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, _, jid, job = g
    errs = []
    if "uses" in job:
        errs.append(f"{p.name}:{jid}: gate is a reusable-workflow call; its check name would not be `gate`")
    if "runs-on" not in job:
        errs.append(f"{p.name}:{jid}: gate has no runs-on")
    return errs


def check_triggers(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, wf, _, _ = g
    on = triggers(wf)
    errs = [f"{p.name}: does not trigger on {ev}"
            for ev in ("pull_request", "merge_group") if ev not in on]
    push = on.get("push")
    if "push" not in on:
        errs.append(f"{p.name}: does not trigger on push")
    elif push and push.get("branches") is not None and "main" not in push["branches"]:
        errs.append(f"{p.name}: push trigger does not include branch main")
    return errs


def needs_list(job):
    needs = job.get("needs") or []
    return [needs] if isinstance(needs, str) else needs


def check_aggregates(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, _, jid, job = g
    errs = []
    if not needs_list(job):
        errs.append(f"{p.name}:{jid}: gate needs no job")
    if "always()" not in str(job.get("if", "")):
        errs.append(f"{p.name}:{jid}: gate lacks `if: always()` (would be skipped, not failed, when a need fails)")
    steps = text(job.get("steps") or [])
    if "needs.*.result" not in steps or "success" not in steps:
        errs.append(f"{p.name}:{jid}: gate steps do not check every needs.*.result against success")
    return errs


def gate_needs(g):
    p, wf, jid, job = g
    needs = needs_list(job)
    jobs = wf.get("jobs") or {}
    return p, jid, needs, [(n, jobs.get(n) or {}) for n in needs]


def check_needs_just_test(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, jid, needs, needed = gate_needs(g)
    for _, j in needed:
        if runs_just_test(j):
            return []
    return [f"{p.name}:{jid}: none of the needed jobs {needs} has a step that runs `just test`"]


def check_needs_build_worker(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, jid, needs, needed = gate_needs(g)
    for _, j in needed:
        if "build-worker.yaml" in str(j.get("uses", "")):
            return []
    return [f"{p.name}:{jid}: none of the needed jobs {needs} calls base's build-worker.yaml"]


def runs_just_test(job):
    return any("just test" in str(s.get("run", "")) for s in (job.get("steps") or []))


def check_build_worker_base_image(root, g):
    want = setup_build_args(root).get("BASE_IMAGE")
    if not want:
        return ["setup.toml has no [[build.args]] BASE_IMAGE"]
    errs, calls = [], 0
    for p, wf in workflows(root):
        for jid, job in (wf.get("jobs") or {}).items():
            if "build-worker.yaml" not in str((job or {}).get("uses", "")):
                continue
            calls += 1
            got = parse_build_args(((job.get("with") or {}).get("build_args")))
            if "BASE_IMAGE" not in got:
                errs.append(f"{p.name}:{jid}: with.build_args has no BASE_IMAGE "
                            f"(build-worker would use the Dockerfile default, not {want})")
            elif got["BASE_IMAGE"] != want:
                errs.append(f"{p.name}:{jid}: with.build_args BASE_IMAGE={got['BASE_IMAGE']} "
                            f"!= setup.toml BASE_IMAGE={want}")
    if not calls:
        errs.append("no job calls base's build-worker.yaml")
    return errs


def dockerfile_arg_defaults(root):
    """{KEY: default or None} for every ARG the Dockerfile declares; the
    first declaration that carries a default wins."""
    args = {}
    for line in (root / "Dockerfile").read_text(encoding="utf-8").splitlines():
        m = re.match(r"\s*ARG\s+([A-Za-z_][A-Za-z0-9_]*)(?:=(.*))?\s*$", line)
        if not m:
            continue
        key, val = m.group(1), m.group(2)
        if val is not None:
            val = val.strip()
            if len(val) >= 2 and val[0] == val[-1] and val[0] in "\"'":
                val = val[1:-1]
        if args.get(key) is None:
            args[key] = val
    return args


def check_build_worker_build_args(root, g):
    defaults = dockerfile_arg_defaults(root)
    required = {k: v for k, v in setup_build_args(root).items()
                if k in defaults and v != defaults[k]}
    errs, calls = [], 0
    for p, jid, job in build_worker_jobs(root):
        calls += 1
        got = parse_build_args((job.get("with") or {}).get("build_args"))
        for k, want in sorted(required.items()):
            dflt = "no default" if defaults[k] is None else f"default {defaults[k]}"
            if k not in got:
                errs.append(f"{p.name}:{jid}: with.build_args lacks {k} "
                            f"(setup.toml {k}={want}, Dockerfile {dflt})")
            elif got[k] != want:
                errs.append(f"{p.name}:{jid}: with.build_args {k}={got[k]} "
                            f"!= setup.toml {k}={want}")
    if not calls:
        errs.append("no job calls base's build-worker.yaml")
    return errs


REQUIRED_PLATFORMS = ("linux/amd64", "linux/arm64")


def build_worker_jobs(root):
    for p, wf in workflows(root):
        for jid, job in (wf.get("jobs") or {}).items():
            if "build-worker.yaml" in str((job or {}).get("uses", "")):
                yield p, jid, job


def check_build_worker_platforms(root, g):
    errs, calls = [], 0
    for p, jid, job in build_worker_jobs(root):
        calls += 1
        raw = (job.get("with") or {}).get("platforms")
        got = {x.strip() for x in str(raw or "").split(",") if x.strip()}
        missing = [x for x in REQUIRED_PLATFORMS if x not in got]
        if raw is None:
            errs.append(f"{p.name}:{jid}: no with.platforms (build-worker defaults to "
                        f"linux/amd64 only; D15 needs {','.join(REQUIRED_PLATFORMS)})")
        elif missing:
            errs.append(f"{p.name}:{jid}: with.platforms={raw!r} lacks {missing}")
    if not calls:
        errs.append("no job calls base's build-worker.yaml")
    return errs


def check_build_worker_merge_group(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, wf, _, _ = g
    if "merge_group" not in triggers(wf):
        return []
    errs, calls = [], 0
    for jid, job in (wf.get("jobs") or {}).items():
        if "build-worker.yaml" not in str((job or {}).get("uses", "")):
            continue
        calls += 1
        with_ = job.get("with") or {}
        if "merge_group_same_repo" not in with_:
            errs.append(f"{p.name}:{jid}: workflow triggers on merge_group but "
                        f"with.merge_group_same_repo is not set (build-worker "
                        f"treats merge_group as a fork PR and skips the build)")
        elif with_["merge_group_same_repo"] != "true":
            errs.append(f"{p.name}:{jid}: with.merge_group_same_repo="
                        f"{with_['merge_group_same_repo']!r}, want the string 'true'")
    if not calls:
        errs.append(f"{p.name}: no job calls base's build-worker.yaml")
    return errs


def check_unit_test_timeout(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, jid, needs, needed = gate_needs(g)
    errs, found = [], 0
    for n, j in needed:
        if not runs_just_test(j):
            continue
        found += 1
        t = j.get("timeout-minutes")
        if t is None:
            errs.append(f"{p.name}:{n}: runs `just test` but sets no timeout-minutes")
        elif not isinstance(t, int) or isinstance(t, bool) or not 1 <= t <= BUILD_WORKER_TIMEOUT:
            errs.append(f"{p.name}:{n}: timeout-minutes={t!r}, want an integer 1..{BUILD_WORKER_TIMEOUT}")
    if not found:
        errs.append(f"{p.name}:{jid}: none of the needed jobs {needs} runs `just test`")
    return errs


CHECKS = {"exists": check_exists, "triggers": check_triggers,
          "aggregates": check_aggregates,
          "needs-just-test": check_needs_just_test,
          "needs-build-worker": check_needs_build_worker,
          "build-worker-base-image": check_build_worker_base_image,
          "build-worker-build-args": check_build_worker_build_args,
          "build-worker-platforms": check_build_worker_platforms,
          "build-worker-merge-group": check_build_worker_merge_group,
          "unit-test-timeout": check_unit_test_timeout}

if __name__ == "__main__":
    root, check = pathlib.Path(sys.argv[1]), sys.argv[2]
    errors = CHECKS[check](root, find_gate(root))
    for e in errors:
        print(e)
    sys.exit(1 if errors else 0)
