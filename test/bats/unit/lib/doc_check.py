#!/usr/bin/env python3
import pathlib
import re
import sys

REQUIRED_COLUMNS = ["意義", "單位", "座標系", "範圍", "未提供時的值"]
SIMPLIFIED_ONLY = set("这们为时说单标范围图数据设发实对个会来认测宽长结识请点应么样进动区间缩边处无与类带")
CJK = re.compile(r"[一-鿿]")
CONSTANT = re.compile(r"^\S+\s+([A-Za-z_]\w*)\s*=")


def msg_types(root):
    return sorted(p.stem for p in (root / "msg").glob("*.msg"))


def msg_lines(root, t):
    for line in (root / "msg" / f"{t}.msg").read_text(encoding="utf-8").splitlines():
        yield line.split("#", 1)[0].strip()


def msg_constants(root, t):
    return [m.group(1) for m in map(CONSTANT.match, msg_lines(root, t)) if m]


def msg_fields(root, t):
    fields = []
    for line in msg_lines(root, t):
        parts = line.split()
        if len(parts) < 2 or CONSTANT.match(line):
            continue
        fields.append(parts[1])
    return fields


def cells(line):
    s = line.strip()
    if not (s.startswith("|") and s.endswith("|")):
        return None
    return [c.strip() for c in s[1:-1].split("|")]


def field_table(text):
    lines = text.splitlines()
    for i, line in enumerate(lines):
        head = cells(line)
        if not head or head[0] != "欄位":
            continue
        rows = []
        for body in lines[i + 2:]:
            c = cells(body)
            if c is None:
                break
            rows.append(c)
        return head, rows
    return None, None


def check_files(root):
    errs = [f"missing doc/msg/{t}.md (for msg/{t}.msg)"
            for t in msg_types(root) if not (root / "doc" / "msg" / f"{t}.md").is_file()]
    if not msg_types(root):
        errs.append("no msg/*.msg found")
    return errs


def check_fields(root):
    errs = []
    for t in msg_types(root):
        doc = root / "doc" / "msg" / f"{t}.md"
        if not doc.is_file():
            errs.append(f"{t}: missing doc/msg/{t}.md")
            continue
        head, rows = field_table(doc.read_text(encoding="utf-8"))
        if head is None:
            errs.append(f"{t}: no field table (header row starting with | 欄位 |)")
            continue
        missing_cols = [c for c in REQUIRED_COLUMNS if c not in head]
        if missing_cols:
            errs.append(f"{t}: field table lacks columns {missing_cols}")
            continue
        idx = [head.index(c) for c in REQUIRED_COLUMNS]
        documented = []
        for r in rows:
            name = r[0].strip("`").strip()
            documented.append(name)
            for c, k in zip(REQUIRED_COLUMNS, idx):
                if k >= len(r) or not r[k]:
                    errs.append(f"{t}.{name}: empty '{c}'")
        want = msg_fields(root, t)
        for f in want:
            if f not in documented:
                errs.append(f"{t}: field '{f}' not documented")
        for f in documented:
            if f not in want:
                errs.append(f"{t}: documented '{f}' is not a field of msg/{t}.msg")
        dups = sorted({f for f in documented if documented.count(f) > 1})
        if dups:
            errs.append(f"{t}: fields documented more than once: {dups}")
    return errs


def check_index(root):
    candidates = [(root / "doc" / "README.md", "msg/{t}.md"),
                  (root / "doc" / "msg" / "README.md", "{t}.md")]
    found = [(p, pat) for p, pat in candidates if p.is_file()]
    if not found:
        return ["missing doc/README.md (or doc/msg/README.md) listing the types"]
    errs = []
    for t in msg_types(root):
        ok = False
        for p, pat in found:
            target = re.escape(pat.format(t=t))
            if re.search(r"\]\((\./)?" + target + r"\)", p.read_text(encoding="utf-8")):
                ok = True
        if not ok:
            errs.append(f"{t}: no link to its doc in " + " / ".join(str(p.relative_to(root)) for p, _ in found))
    return errs


def check_zh_tw(root):
    errs = []
    docs = sorted((root / "doc" / "msg").glob("*.md")) if (root / "doc" / "msg").is_dir() else []
    docs += [p for p in (root / "doc" / "README.md",) if p.is_file()]
    if not docs:
        return ["no docs under doc/msg/ to check"]
    for p in docs:
        text = p.read_text(encoding="utf-8")
        rel = p.relative_to(root)
        if not CJK.search(text):
            errs.append(f"{rel}: no Chinese text")
        bad = sorted(set(text) & SIMPLIFIED_ONLY)
        if bad:
            errs.append(f"{rel}: Simplified Chinese characters {''.join(bad)}")
    return errs


def check_constants(root):
    errs = []
    for t in msg_types(root):
        consts = msg_constants(root, t)
        for c in sorted(set(consts) & set(msg_fields(root, t))):
            errs.append(f"{t}: constant '{c}' is parsed as a field")
        if not consts:
            continue
        doc = root / "doc" / "msg" / f"{t}.md"
        if not doc.is_file():
            errs.append(f"{t}: missing doc/msg/{t}.md (constants {consts})")
            continue
        text = doc.read_text(encoding="utf-8")
        for c in consts:
            if c not in text:
                errs.append(f"{t}: constant '{c}' not mentioned in doc/msg/{t}.md")
    return errs


CHECKS = {"files": check_files, "fields": check_fields,
          "index": check_index, "zh-tw": check_zh_tw,
          "constants": check_constants}

if __name__ == "__main__":
    root, check = pathlib.Path(sys.argv[1]), sys.argv[2]
    errors = CHECKS[check](root)
    for e in errors:
        print(e)
    sys.exit(1 if errors else 0)
