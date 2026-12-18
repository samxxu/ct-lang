#!/usr/bin/env python3
"""S1b: source spans for function parameter declarations (D-070)."""
import os
import re
import sys


def _param_name(text):
    t = text.strip()
    t = re.sub(r"(\[\s*\])+\s*$", "", t).rstrip()
    if t.endswith("*"):
        return ""
    m = re.search(r"\(\s*\*\s*([A-Za-z_]\w*)\s*\)", t)
    if m:
        return m.group(1)
    m = re.search(r"([A-Za-z_]\w*)\s*$", t)
    if not m:
        return ""
    n = m.group(1)
    if n in ("int", "char", "void", "const", "struct", "union", "enum",
             "unsigned", "signed", "long", "short", "float", "double",
             "static", "extern", "register", "volatile", "restrict"):
        return ""
    return n


def _scan(lines, decl_line):
    n = len(lines)
    if decl_line is None or decl_line < 1 or decl_line > n:
        return None
    i = decl_line - 1
    col = 0
    state = "code"
    found = False
    while i < n:
        s = lines[i]
        while col < len(s):
            ch = s[col]
            nxt = s[col + 1] if col + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"; col += 2; continue
                if ch == "/" and nxt == "*":
                    state = "block"; col += 2; continue
                if ch == '"':
                    state = "str"; col += 1; continue
                if ch == "'":
                    state = "char"; col += 1; continue
                if ch == "(":
                    found = True
                    break
                col += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"; col += 2; continue
                col += 1
                continue
            if state == "str":
                if ch == "\\":
                    col += 2; continue
                if ch == '"':
                    state = "code"
                col += 1
                continue
            if state == "char":
                if ch == "\\":
                    col += 2; continue
                if ch == "'":
                    state = "code"
                col += 1
                continue
        if found:
            break
        i += 1
        col = 0
        if state == "line":
            state = "code"
    if not found:
        return None

    segs = []
    depth = 0
    bracket = 0
    angle = 0
    state = "code"
    start = None
    end = None
    text = []
    line = i
    c = col + 1
    while line < n:
        s = lines[line]
        while c < len(s):
            ch = s[c]
            nxt = s[c + 1] if c + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"; c += 2; continue
                if ch == "/" and nxt == "*":
                    state = "block"; c += 2; continue
                if ch == '"':
                    state = "str"; c += 1; continue
                if ch == "'":
                    state = "char"; c += 1; continue
                if ch == "(":
                    depth += 1
                elif ch == ")":
                    if depth == 0 and bracket == 0 and angle == 0:
                        if start is not None:
                            t = "".join(text).strip()
                            if t not in ("void", "..."):
                                segs.append((start[0], start[1], end[0], end[1], t))
                        return segs
                    if depth > 0:
                        depth -= 1
                elif ch == "[":
                    bracket += 1
                elif ch == "]":
                    if bracket > 0:
                        bracket -= 1
                elif ch == "<":
                    angle += 1
                elif ch == ">":
                    if angle > 0:
                        angle -= 1
                elif ch == "," and depth == 0 and bracket == 0 and angle == 0:
                    if start is not None:
                        t = "".join(text).strip()
                        if t not in ("void", "..."):
                            segs.append((start[0], start[1], end[0], end[1], t))
                    start = None
                    end = None
                    text = []
                    c += 1
                    continue
                if ch not in " \t" and start is None:
                    start = (line + 1, c + 1)
                if start is not None:
                    text.append(ch)
                if ch not in " \t":
                    end = (line + 1, c + 1)
                c += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"; c += 2; continue
                c += 1
                continue
            if state == "str":
                if ch == "\\":
                    c += 2; continue
                if ch == '"':
                    state = "code"
                c += 1
                continue
            if state == "char":
                if ch == "\\":
                    c += 2; continue
                if ch == "'":
                    state = "code"
                c += 1
                continue
        line += 1
        c = 0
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
            segs = _scan(lines, fn.get("line"))
            params = fn.get("params") or []
            if segs is None or len(segs) != len(params):
                continue
            for param, seg in zip(params, segs):
                param["span"] = {
                    "file": unit.get("path"),
                    "line": seg[0],
                    "col": seg[1],
                    "end_line": seg[2],
                    "end_col": seg[3],
                }
                if not param.get("name"):
                    name = _param_name(seg[4])
                    if name:
                        param["name"] = name
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for fn in unit.get("functions", []):
            for param in fn.get("params") or []:
                sp = param.get("span")
                if not isinstance(sp, dict):
                    errs.append("%s: function %r parameter %r has no span"
                                % (unit.get("path"), fn.get("name"), param.get("name")))
                    continue
                for k in ("line", "col", "end_line", "end_col"):
                    if not isinstance(sp.get(k), int):
                        errs.append("%s: function %r parameter %r span.%s is not int"
                                    % (unit.get("path"), fn.get("name"),
                                       param.get("name"), k))
    return errs


if __name__ == "__main__":
    print("audit_param_spans: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
