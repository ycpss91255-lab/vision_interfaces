#!/usr/bin/env python3
"""CI required-check (`gate`) checks for vision_interfaces (issue #1,
ycpss91255-lab/.github#77).

Usage: ci_check.py <repo_root> <check>
  checks: exists | triggers | aggregates | needs-just-test | needs-build-worker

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
    - one that calls base's docker build worker (build-worker.yaml,
      the amd64/arm64 image build, D15).
  The build worker alone does not count: it only runs the image smoke
  tests, not test/bats/unit/.
"""
import pathlib
import sys

import yaml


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
    push = on.get("push", False) if "push" in on else False
    if "push" not in on:
        errs.append(f"{p.name}: does not trigger on push")
    elif push and push.get("branches") is not None and "main" not in push["branches"]:
        errs.append(f"{p.name}: push trigger does not include branch main")
    return errs


def check_aggregates(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, _, jid, job = g
    errs = []
    needs = job.get("needs") or []
    if isinstance(needs, str):
        needs = [needs]
    if not needs:
        errs.append(f"{p.name}:{jid}: gate needs no job")
    if "always()" not in str(job.get("if", "")):
        errs.append(f"{p.name}:{jid}: gate lacks `if: always()` (would be skipped, not failed, when a need fails)")
    steps = text(job.get("steps") or [])
    if "needs.*.result" not in steps or "success" not in steps:
        errs.append(f"{p.name}:{jid}: gate steps do not check every needs.*.result against success")
    return errs


def gate_needs(g):
    p, wf, jid, job = g
    needs = job.get("needs") or []
    if isinstance(needs, str):
        needs = [needs]
    jobs = wf.get("jobs") or {}
    return p, jid, needs, [(n, jobs.get(n) or {}) for n in needs]


def check_needs_just_test(root, g):
    if not g:
        return ["no job named `gate` in .github/workflows/"]
    p, jid, needs, needed = gate_needs(g)
    for _, j in needed:
        if any("just test" in str(s.get("run", "")) for s in (j.get("steps") or [])):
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


CHECKS = {"exists": check_exists, "triggers": check_triggers,
          "aggregates": check_aggregates,
          "needs-just-test": check_needs_just_test,
          "needs-build-worker": check_needs_build_worker}

if __name__ == "__main__":
    root, check = pathlib.Path(sys.argv[1]), sys.argv[2]
    errors = CHECKS[check](root, find_gate(root))
    for e in errors:
        print(e)
    sys.exit(1 if errors else 0)
