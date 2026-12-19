#!/usr/bin/env python3
"""S1b: declaration spans for `types[]` (struct/enum/trait/ADT blocks)."""
import os
import sys

from audit_body_span import _scan_body


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for t in unit.get("types", []):
            line = t.get("line") or 0
            body = _scan_body(lines, line)
            if body is None:
                continue
            col = 1
            if 1 <= line <= len(lines):
                for i, ch in enumerate(lines[line - 1]):
                    if ch not in " \t":
                        col = i + 1
                        break
            t["span"] = {
                "file": unit.get("path"),
                "line": line,
                "col": col,
                "end_line": body["end_line"],
                "end_col": body["end_col"],
            }
    return data


if __name__ == "__main__":
    print("audit_type_spans: use apply() from ct_audit_all.py")
    sys.exit(0)
