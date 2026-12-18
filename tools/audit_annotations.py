#!/usr/bin/env python3
"""S1b: surface explicit source annotations on each function.

D-070 lists `annotations[]` (`ct-free` / `ct-audit`) under `functions[]`.
Those markers live in source comments immediately above the declaration
(never in the compiler's fact tables; D-070 section 5 keeps judgement out of
the compiler).  This layer reads the explicit comment block only, attaches the
matched markers to the function entry, and does not infer anything else.
"""
import os
import re

MARK = re.compile(r"ct-(?:free|audit):\s*[A-Za-z0-9_-]+")


def _comment_line(line):
    s = line.strip()
    if not s:
        return False
    return s.startswith("/*") or s.startswith("*") or s.startswith("//") or "*/" in s


def _annotations_above(lines, decl_line):
    """The comment block directly above `decl_line` (1-based), if any."""
    if decl_line is None or decl_line < 1 or decl_line > len(lines):
        return []
    i = decl_line - 2  # line above the declaration, 0-based
    block = []
    while i >= 0 and len(block) < 8:
        line = lines[i]
        if not _comment_line(line):
            break
        block.append(line)
        i -= 1
    out = []
    for line in reversed(block):
        for m in MARK.findall(line):
            if m not in out:
                out.append(m)
    return out


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for fn in unit.get("functions", []):
            fn["annotations"] = _annotations_above(lines, fn.get("line"))
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for fn in unit.get("functions", []):
            if not isinstance(fn.get("annotations"), list):
                errs.append("%s: function %r has no annotations list"
                            % (unit.get("path"), fn.get("name")))
    return errs


if __name__ == "__main__":
    print("audit_annotations: use apply() from ct_audit_all.py")
