#!/usr/bin/env python3
"""S1b: source spans for call sites (D-070)."""
import os
import re
import sys


def _find_close(lines, line_idx, col_idx):
    i = line_idx
    j = col_idx
    depth = 0
    state = "code"
    while i < len(lines):
        s = lines[i]
        while j < len(s):
            ch = s[j]
            nxt = s[j + 1] if j + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"; j += 2; continue
                if ch == "/" and nxt == "*":
                    state = "block"; j += 2; continue
                if ch == '"':
                    state = "str"; j += 1; continue
                if ch == "'":
                    state = "char"; j += 1; continue
                if ch == "(":
                    depth += 1
                elif ch == ")":
                    depth -= 1
                    if depth == 0:
                        return i + 1, j + 1
                j += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"; j += 2; continue
                j += 1
                continue
            if state == "str":
                if ch == "\\":
                    j += 2; continue
                if ch == '"':
                    state = "code"
                j += 1
                continue
            if state == "char":
                if ch == "\\":
                    j += 2; continue
                if ch == "'":
                    state = "code"
                j += 1
                continue
        i += 1
        j = 0
        if state == "line":
            state = "code"
    return None



def _args_between(lines, open_line, open_col, close_line, close_col):
    """Raw source text of each top-level argument between ( and )."""
    args = []
    cur = []
    i = open_line
    j = open_col + 1
    depth = 0
    bracket = 0
    angle = 0
    state = "code"
    while i <= close_line:
        s = lines[i]
        while j < len(s):
            if i == close_line and j == close_col:
                if cur:
                    t = "".join(cur).strip()
                    if t:
                        args.append(t)
                return args
            ch = s[j]
            nxt = s[j + 1] if j + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"; j += 2; continue
                if ch == "/" and nxt == "*":
                    state = "block"; j += 2; continue
                if ch == '"':
                    state = "str"; j += 1; cur.append(ch); continue
                if ch == "'":
                    state = "char"; j += 1; cur.append(ch); continue
                if ch == "(":
                    depth += 1
                elif ch == ")":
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
                    t = "".join(cur).strip()
                    if t:
                        args.append(t)
                    cur = []
                    j += 1
                    continue
                cur.append(ch)
                j += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"; j += 2; continue
                j += 1
                continue
            if state == "str":
                cur.append(ch)
                if ch == "\\":
                    j += 2
                    if j - 1 < len(s):
                        cur.append(s[j - 1])
                    continue
                if ch == '"':
                    state = "code"
                j += 1
                continue
            if state == "char":
                cur.append(ch)
                if ch == "\\":
                    j += 2
                    if j - 1 < len(s):
                        cur.append(s[j - 1])
                    continue
                if ch == "'":
                    state = "code"
                j += 1
                continue
        i += 1
        j = 0
        if state == "line":
            state = "code"
    return args


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        used = {}
        for call in unit.get("calls", []):
            ln = call.get("line") or 0
            callee = call.get("callee") or ""
            if not (1 <= ln <= len(lines)) or not callee:
                continue
            s = lines[ln - 1]
            rx = re.compile(r"(?<![A-Za-z0-9_])" + re.escape(callee) + r"\s*\(")
            matches = list(rx.finditer(s))
            if not matches:
                continue
            key = (ln, callee)
            k = used.get(key, 0)
            used[key] = k + 1
            m = matches[min(k, len(matches) - 1)]
            p = s.find("(", m.start())
            end = _find_close(lines, ln - 1, p)
            if end is None:
                continue
            call["span"] = {
                "file": unit.get("path"),
                "line": ln,
                "col": m.start() + 1,
                "end_line": end[0],
                "end_col": end[1],
            }
            call["args"] = _args_between(lines, ln - 1, p, end[0] - 1, end[1] - 1)
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for call in unit.get("calls", []):
            if not isinstance(call.get("span"), dict):
                errs.append("%s: call %r at line %r has no span"
                            % (unit.get("path"), call.get("callee"), call.get("line")))
            if not isinstance(call.get("args"), list):
                errs.append("%s: call %r at line %r has no args list"
                            % (unit.get("path"), call.get("callee"), call.get("line")))
        for fn in unit.get("functions", []):
            for call in fn.get("calls", []):
                if not isinstance(call.get("span"), dict):
                    errs.append("%s: function %r call %r has no span"
                                % (unit.get("path"), fn.get("name"), call.get("callee")))
    return errs


if __name__ == "__main__":
    print("audit_call_spans: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
