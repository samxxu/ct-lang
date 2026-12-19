#!/usr/bin/env python3
"""S1b: classify static impl methods in the audit layer (D-070 kind static)."""
import os
import re
import sys

STATIC = re.compile(r"\bstatic\b")


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for fn in unit.get("functions", []):
            if fn.get("kind") != "method":
                continue
            ln = fn.get("line") or 0
            if 1 <= ln <= len(lines):
                s = re.sub(r"/\*.*?\*/", "", lines[ln - 1])
                s = re.sub(r"//.*$", "", s)
                if STATIC.search(s):
                    fn["kind"] = "static"
    return data


if __name__ == "__main__":
    print("audit_function_static: use apply() from ct_audit_all.py")
    sys.exit(0)
