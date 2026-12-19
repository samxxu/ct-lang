#!/usr/bin/env python3
"""S1b: source spans for `subscript` nodes (node-level)."""
import os
import re
import sys


def _blank_literals(s):
    def blank(m):
        return " " * len(m.group(0))
    s = re.sub(r'"(?:\\.|[^"\\])*"', blank, s)
    s = re.sub(r"'(?:\\.|[^'\\])*'", blank, s)
    s = re.sub(r"/\*.*?\*/", blank, s)
    s = re.sub(r"//.*$", blank, s)
    return s


def _start(s, bracket):
    i = bracket - 1
    while i >= 0 and s[i] in " \\t":
        i -= 1
    while i >= 0 and s[i] not in " \\t(,;{}":
        i -= 1
    return max(0, i + 1)


def _find_close(lines, line_idx, col):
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
                if ch == "[":
                    depth += 1
                elif ch == "]":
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


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        used = {}
        for node in unit.get("nodes", []):
            if node.get("kind") != "subscript":
                continue
            ln = node.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            op_line = ln
            for back in range(0, 5):
                cand = ln - back
                if cand < 1:
                    break
                if "[" in _blank_literals(lines[cand - 1]):
                    op_line = cand
                    break
            else:
                continue
            s = lines[op_line - 1]
            code = _blank_literals(s)
            opens = [i for i, ch in enumerate(code) if ch == "["]
            if not opens:
                continue
            k = used.get(op_line, 0)
            used[op_line] = k + 1
            op = opens[min(k, len(opens) - 1)]
            end = _find_close(lines, op_line - 1, op)
            if end is None:
                continue
            node["span"] = {
                "file": unit.get("path"),
                "line": op_line,
                "col": _start(s, op) + 1,
                "end_line": end[0],
                "end_col": end[1],
            }
    return data


if __name__ == "__main__":
    print("audit_node_subscript_spans: use apply() from ct_audit_all.py")
    sys.exit(0)
