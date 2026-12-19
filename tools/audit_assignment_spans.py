#!/usr/bin/env python3
"""S1b: source spans for `assignment` nodes (D-070 partial expression coverage)."""
import os
import re
import sys

OP = re.compile(r"(?<![=!<>])(?:<<|>>|\+|-|\*|/|%|&|\||\^)?=(?![=>])")


def _blank_literals(s):
    def blank(m):
        return " " * len(m.group(0))
    s = re.sub(r'"(?:\\.|[^"\\])*"', blank, s)
    s = re.sub(r"'(?:\\.|[^'\\])*'", blank, s)
    s = re.sub(r"/\*.*?\*/", blank, s)
    s = re.sub(r"//.*$", blank, s)
    return s


def _start(s, op):
    i = op - 1
    while i >= 0 and s[i] in " \t":
        i -= 1
    start = i
    while i >= 0 and s[i] not in " \t(,;{}":
        i -= 1
    return max(0, i + 1)

def _end(lines, line_idx, col):
    i = line_idx
    j = col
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
                if ch in "([{":
                    depth += 1
                elif ch in ")]}":
                    if depth > 0:
                        depth -= 1
                    elif ch == ")":
                        return i + 1, j + 1
                elif ch in ";," and depth == 0:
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


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        used = {}
        for node in unit.get("nodes", []):
            if node.get("kind") != "assignment":
                continue
            ln = node.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            op_line = ln
            for back in range(0, 17):
                cand = ln - back
                if cand < 1:
                    break
                if OP.search(_blank_literals(lines[cand - 1])):
                    op_line = cand
                    break
            else:
                continue
            s = lines[op_line - 1]
            matches = list(OP.finditer(_blank_literals(s)))
            if not matches:
                continue
            k = used.get(op_line, 0)
            used[op_line] = k + 1
            m = matches[min(k, len(matches) - 1)]
            st = _start(s, m.start())
            end = _end(lines, op_line - 1, m.end())
            if end is None:
                continue
            node["span"] = {
                "file": unit.get("path"),
                "line": op_line,
                "col": st + 1,
                "end_line": end[0],
                "end_col": end[1],
            }
    return data


if __name__ == "__main__":
    print("audit_assignment_spans: use apply() from ct_audit_all.py")
    sys.exit(0)
