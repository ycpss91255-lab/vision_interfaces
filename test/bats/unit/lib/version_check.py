#!/usr/bin/env python3
import sys
import xml.etree.ElementTree as ET


def parse(version):
    return tuple(int(p) for p in version.strip().removeprefix("v").split("."))


def main(argv):
    pkg_path, latest, head_tags = argv[1], argv[2], argv[3:]
    version = ET.parse(pkg_path).getroot().findtext("version").strip()
    errs = []
    if latest and parse(version) < parse(latest):
        errs.append(f"package.xml version {version} is older than the latest tag {latest}")
    for tag in head_tags:
        if parse(tag) != parse(version):
            errs.append(f"package.xml version {version} differs from tag {tag} on HEAD")
    for e in errs:
        print(e)
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
