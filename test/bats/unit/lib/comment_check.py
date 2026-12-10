#!/usr/bin/env python3
import ast
import fnmatch
import io
import os
import re
import subprocess
import sys
import tokenize

HASH_NAMES = {
    ".gitignore",
    ".gitattributes",
    ".dockerignore",
    "CMakeLists.txt",
}
HASH_EXTS = {".sh", ".bash", ".bats", ".yaml", ".yml", ".toml", ".msg", ".just", ".cmake"}
TRAILING_EXTS = {".msg", ".yaml", ".yml", ".toml"}
DIRECTIVE = re.compile(
    r"# (?:syntax="
    r"|shellcheck (?:disable|enable|source|shell)="
    r"|hadolint (?:global )?(?:ignore|shell)="
    r"|bats (?:file_tags|test_tags)=)"
)
TEMPLATE_MARKERS = {
    "# managed by template (do not remove)",
    "# managed by template: line endings begin (do not remove)",
    "# managed by template: line endings end (do not remove)",
}


def tracked_files(root):
    try:
        out = subprocess.run(
            ["git", "-C", root, "ls-files", "-s", "-z"],
            check=True,
            capture_output=True,
        ).stdout.decode()
    except (OSError, subprocess.CalledProcessError):
        return walked_files(root)
    files = []
    for entry in out.split("\0"):
        if not entry:
            continue
        meta, path = entry.split("\t", 1)
        if meta.split()[0] in ("100644", "100755"):
            files.append(path)
    return files


def ignore_patterns(root):
    patterns = []
    path = os.path.join(root, ".gitignore")
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith(("#", "!")):
                    patterns.append(line)
    return patterns


def ignored(rel, is_dir, patterns):
    name = os.path.basename(rel)
    for pattern in patterns:
        dir_only = pattern.endswith("/")
        pat = pattern.rstrip("/")
        if dir_only and not is_dir:
            continue
        if pat.startswith("/"):
            if fnmatch.fnmatch(rel, pat[1:]):
                return True
        elif fnmatch.fnmatch(name, pat) or fnmatch.fnmatch(rel, pat):
            return True
    return False


def walked_files(root):
    patterns = ignore_patterns(root)
    files = []
    for dirpath, dirnames, filenames in os.walk(root):
        rel_dir = os.path.relpath(dirpath, root)
        rel_dir = "" if rel_dir == "." else rel_dir
        keep = []
        for d in dirnames:
            rel = os.path.join(rel_dir, d)
            if d == ".git" or os.path.islink(os.path.join(dirpath, d)):
                continue
            if ignored(rel, True, patterns):
                continue
            keep.append(d)
        dirnames[:] = keep
        for f in filenames:
            rel = os.path.join(rel_dir, f)
            if f == ".git" or os.path.islink(os.path.join(dirpath, f)):
                continue
            if ignored(rel, False, patterns):
                continue
            files.append(rel)
    return files


def kind_of(path):
    name = os.path.basename(path)
    ext = os.path.splitext(name)[1]
    if name == ".gitkeep":
        return "gitkeep"
    if ext == ".py":
        return "python"
    if ext == ".rs":
        return "rust"
    if ext == ".xml":
        return "xml"
    if name.startswith("Dockerfile") or name.startswith("justfile"):
        return "hash"
    if name in HASH_NAMES or ext in HASH_EXTS:
        return "hash"
    return None


def allowed_hash(lineno, stripped, path):
    if lineno == 1 and stripped.startswith("#!"):
        return True
    if stripped.startswith("#!") and kind_is_just(path):
        return True
    if "SPDX-" in stripped or stripped in TEMPLATE_MARKERS:
        return True
    return DIRECTIVE.match(stripped) is not None


def kind_is_just(path):
    name = os.path.basename(path)
    return name.startswith("justfile") or name.endswith(".just")


def trailing_comment(line):
    quote = None
    escaped = False
    for i, ch in enumerate(line):
        if quote:
            if escaped:
                escaped = False
            elif ch == "\\" and quote == '"':
                escaped = True
            elif ch == quote:
                quote = None
        elif ch in ("'", '"'):
            quote = ch
        elif ch == "#" and i > 0 and line[i - 1] in (" ", "\t"):
            return line[i:]
    return None


def check_hash(path, text):
    ext = os.path.splitext(path)[1]
    found = []
    for lineno, line in enumerate(text.splitlines(), 1):
        stripped = line.strip()
        if stripped.startswith("#"):
            if not allowed_hash(lineno, stripped, path):
                found.append((lineno, stripped))
        elif ext in TRAILING_EXTS:
            tail = trailing_comment(line)
            if tail and not allowed_hash(lineno, tail.strip(), path):
                found.append((lineno, tail.strip()))
    return found


def check_python(path, text):
    found = []
    for tok in tokenize.generate_tokens(io.StringIO(text).readline):
        if tok.type == tokenize.COMMENT:
            lineno = tok.start[0]
            if not allowed_hash(lineno, tok.string.strip(), path):
                found.append((lineno, tok.string.strip()))
    tree = ast.parse(text)
    for node in ast.walk(tree):
        if isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)):
            body = node.body
            if (
                body
                and isinstance(body[0], ast.Expr)
                and isinstance(body[0].value, ast.Constant)
                and isinstance(body[0].value.value, str)
            ):
                first = body[0].value.value.strip().splitlines() or [""]
                found.append((body[0].lineno, '"""' + first[0]))
    return found


def check_rust(path, text):
    found = []
    i = 0
    n = len(text)
    line = 1
    while i < n:
        ch = text[i]
        if ch == "\n":
            line += 1
            i += 1
        elif text.startswith("//", i):
            end = text.find("\n", i)
            end = n if end < 0 else end
            found.append((line, text[i:end].strip()))
            i = end
        elif text.startswith("/*", i):
            end = text.find("*/", i + 2)
            end = n if end < 0 else end + 2
            found.append((line, text[i:end].splitlines()[0].strip()))
            line += text.count("\n", i, end)
            i = end
        elif ch == '"':
            i += 1
            while i < n and text[i] != '"':
                if text[i] == "\\":
                    i += 1
                if i < n and text[i] == "\n":
                    line += 1
                i += 1
            i += 1
        else:
            i += 1
    return found


def check_xml(path, text):
    found = []
    start = text.find("<!--")
    while start >= 0:
        end = text.find("-->", start)
        end = len(text) if end < 0 else end + 3
        lineno = text.count("\n", 0, start) + 1
        found.append((lineno, text[start:end].splitlines()[0].strip()))
        start = text.find("<!--", end)
    return found


def check_gitkeep(path, text):
    if not text:
        return []
    lines = [(i, l.strip()) for i, l in enumerate(text.splitlines(), 1) if l.strip()]
    return lines or [(1, "(not empty)")]


CHECKERS = {
    "hash": check_hash,
    "python": check_python,
    "rust": check_rust,
    "xml": check_xml,
    "gitkeep": check_gitkeep,
}


def main(root):
    violations = []
    for rel in sorted(tracked_files(root)):
        if rel == ".base" or rel.startswith(".base/"):
            continue
        full = os.path.join(root, rel)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        kind = kind_of(rel)
        if kind is None:
            continue
        with open(full, encoding="utf-8") as f:
            text = f.read()
        for lineno, snippet in CHECKERS[kind](rel, text):
            violations.append(f"{rel}:{lineno}: {snippet}")
    for v in violations:
        print(v)
    if violations:
        print(f"total: {len(violations)}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
