#!/usr/bin/env python3
"""S1b: statement spans for globals and type fields (D-070).

The fact layer carries the declaration line (globals) or the name location
(type fields) but not an end position.  This layer finds the terminating
semicolon from the source, skipping comments/strings and balancing brackets,
so the span covers the whole declaration.
"""
import os
import sys


def _advance(lines, line, col):
    """(line, col) 1-based start -> (end_line, end_col) at the ';' or None."""
    i = line - 1
    j = col - 1
    state = "code"
    depth = 0
    while i < len(lines):
        s = lines[i]
        while j < len(s):
            ch = s[j]
            nxt = s[j + 1] if j + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"
                    j += 2
                    continue
                if ch == "/" and nxt == "*":
                    state = "block"
                    j += 2
                    continue
                if ch == '"':
                    state = "str"
                    j += 1
                    continue
                if ch == "'":
                    state = "char"
                    j += 1
                    continue
                if ch in "([{":
                    depth += 1
                elif ch in ")]}":
                    if depth > 0:
                        depth -= 1
                elif ch == ";" and depth == 0:
                    return i + 1, j + 1
                j += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"
                    j += 2
                    continue
                j += 1
                continue
            if state == "str":
                if ch == "\\":
                    j += 2
                    continue
                if ch == '"':
                    state = "code"
                j += 1
                continue
            if state == "char":
                if ch == "\\":
                    j += 2
                    continue
                if ch == "'":
                    state = "code"
                j += 1
                continue
        i += 1
        j = 0
        if state == "line":
            state = "code"
    return None


def _first_col(s):
    for i, ch in enumerate(s):
        if ch not in " \t":
            return i + 1
    return 1


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for g in unit.get("globals", []):
            line = g.get("line")
            if not isinstance(line, int) or line < 1 or line > len(lines):
                continue
            col = _first_col(lines[line - 1])
            end = _advance(lines, line, col)
            if end:
                g["span"] = {"file": unit.get("path"), "line": line,
                             "col": col, "end_line": end[0], "end_col": end[1]}
        for t in unit.get("types", []):
            for f in t.get("fields", []):
                loc = f.get("loc") or {}
                line = loc.get("line")
                if not isinstance(line, int) or line < 1 or line > len(lines):
                    continue
                col = _first_col(lines[line - 1])
                end = _advance(lines, line, col)
                if end:
                    f["span"] = {"file": unit.get("path"), "line": line,
                                 "col": col, "end_line": end[0], "end_col": end[1]}
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for g in unit.get("globals", []):
            if not isinstance(g.get("span"), dict):
                errs.append("%s: global %r has no span"
                            % (unit.get("path"), g.get("name")))
        for t in unit.get("types", []):
            for f in t.get("fields", []):
                if not isinstance(f.get("span"), dict):
                    errs.append("%s: type %r field %r has no span"
                                % (unit.get("path"), t.get("name"), f.get("name")))
    return errs


if __name__ == "__main__":
    print("audit_decl_spans: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
