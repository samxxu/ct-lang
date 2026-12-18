#!/usr/bin/env python3
"""S1b: source body span for each function.

`functions[].line` names the declaration/definition line.  D-070 also asks for
`body_span`; the fact layer has line-only nodes, so this layer computes the
brace range from the source.  A prototype (a `;` before any `{`) has
`body_span: null`.  Comments/strings are skipped so braces inside them do not
count, and the span ends at the closing brace.
"""
import os
import sys


def _scan_body(lines, decl_line):
    n = len(lines)
    if decl_line is None or decl_line < 1 or decl_line > n:
        return None
    i = decl_line - 1
    col = 0
    state = "code"
    depth = 0
    seen = False
    start = None
    while i < n:
        s = lines[i]
        while col < len(s):
            ch = s[col]
            nxt = s[col + 1] if col + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"
                    col += 2
                    continue
                if ch == "/" and nxt == "*":
                    state = "block"
                    col += 2
                    continue
                if ch == '"':
                    state = "str"
                    col += 1
                    continue
                if ch == "'":
                    state = "char"
                    col += 1
                    continue
                if ch == "{":
                    if not seen:
                        seen = True
                        start = (i + 1, col + 1)
                        depth = 1
                    else:
                        depth += 1
                elif ch == "}":
                    if seen:
                        depth -= 1
                        if depth == 0:
                            return {
                                "start_line": start[0],
                                "start_col": start[1],
                                "end_line": i + 1,
                                "end_col": col + 1,
                            }
                elif ch == ";" and not seen:
                    return None
                col += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"
                    col += 2
                    continue
                col += 1
                continue
            if state == "str":
                if ch == "\\":
                    col += 2
                    continue
                if ch == '"':
                    state = "code"
                col += 1
                continue
            if state == "char":
                if ch == "\\":
                    col += 2
                    continue
                if ch == "'":
                    state = "code"
                col += 1
                continue
        i += 1
        col = 0
        if state == "line":
            state = "code"
    return None


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for fn in unit.get("functions", []):
            fn["body_span"] = _scan_body(lines, fn.get("line"))
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for fn in unit.get("functions", []):
            if "body_span" not in fn:
                errs.append("%s: function %r has no body_span"
                            % (unit.get("path"), fn.get("name")))
                continue
            sp = fn.get("body_span")
            if sp is None:
                continue
            for k in ("start_line", "start_col", "end_line", "end_col"):
                if not isinstance(sp.get(k), int):
                    errs.append("%s: function %r body_span.%s is not int"
                                % (unit.get("path"), fn.get("name"), k))
            if isinstance(sp.get("start_line"), int) and isinstance(sp.get("end_line"), int):
                if (sp["start_line"], sp.get("start_col", 0)) > \
                        (sp["end_line"], sp.get("end_col", 0)):
                    errs.append("%s: function %r body_span is inverted"
                                % (unit.get("path"), fn.get("name")))
    return errs


if __name__ == "__main__":
    print("audit_body_span: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
