#!/usr/bin/env python3
"""S1b: source spans for `call` nodes (node-level, distinct from calls facts)."""
import os
import re
import sys

PAT = re.compile(r"(?<![A-Za-z0-9_])([A-Za-z_][A-Za-z0-9_]*)\s*\(")
KEY = {"if", "while", "for", "switch", "match", "return", "sizeof", "cast",
       "new", "delete", "goto", "else"}
INDIRECT = re.compile(r"\(\s*\*[^()]*\)\s*\(")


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


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        used = {}
        for node in unit.get("nodes", []):
            if node.get("kind") != "call":
                continue
            ln = node.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            s = lines[ln - 1]
            matches = [m for m in PAT.finditer(s) if m.group(1) not in KEY]
            if matches:
                k = used.get(ln, 0)
                used[ln] = k + 1
                m = matches[min(k, len(matches) - 1)]
                p = s.find("(", m.start())
                end = _find_close(lines, ln - 1, p)
                if end is None:
                    continue
                node["span"] = {
                    "file": unit.get("path"),
                    "line": ln,
                    "col": m.start() + 1,
                    "end_line": end[0],
                    "end_col": end[1],
                }
                continue
            call_line = None
            for back in range(0, 5):
                cand = ln - back
                if cand < 1:
                    break
                im = INDIRECT.search(lines[cand - 1])
                if im:
                    call_line = cand
                    break
            if call_line is None:
                continue
            im = INDIRECT.search(lines[call_line - 1])
            end = _find_close(lines, call_line - 1, im.end() - 1)
            if end is None:
                continue
            node["span"] = {
                "file": unit.get("path"),
                "line": call_line,
                "col": im.start() + 1,
                "end_line": end[0],
                "end_col": end[1],
            }
    return data


if __name__ == "__main__":
    print("audit_node_call_spans: use apply() from ct_audit_all.py")
    sys.exit(0)
