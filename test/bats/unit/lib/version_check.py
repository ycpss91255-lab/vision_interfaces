#!/usr/bin/env python3
import re
import sys
import xml.etree.ElementTree as ET

CORE = r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)"
VERSION = re.compile(CORE, re.ASCII)
TAG = re.compile(rf"v{CORE}(?:-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?", re.ASCII)


def parse(text, pattern):
    m = pattern.fullmatch(text)
    return tuple(int(p) for p in m.groups()) if m else None


def main(argv):
    pkg_path, latest, head_tags = argv[1], argv[2], argv[3:]
    version = (ET.parse(pkg_path).getroot().findtext("version") or "").strip()
    errs = []
    current = parse(version, VERSION)
    if current is None:
        errs.append(f"package.xml version {version!r} is not X.Y.Z")
    checks = [(latest, "latest")] if latest else []
    checks += [(t, "head") for t in head_tags]
    for tag, rule in checks:
        wanted = parse(tag, TAG)
        if wanted is None:
            errs.append(f"tag {tag!r} is not vX.Y.Z[-pre-release]")
        elif current is None:
            continue
        elif rule == "latest" and current < wanted:
            errs.append(f"package.xml version {version} is older than the latest tag {tag}")
        elif rule == "head" and current != wanted:
            errs.append(f"package.xml version {version} differs from tag {tag} on HEAD")
    for e in errs:
        print(e)
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
