#!/usr/bin/env python3
"""S1b: source spans for selected nodes whose end is syntactically simple.

Currently `return` / `goto` statements: locate the keyword on the node's line and
scan to the terminating `;` at bracket depth zero.  Other selected node kinds
remain without a `span` until the AST carries end positions (documented gap).
"""
import os
import re
import sys


def _semicolon(lines, line_idx, col_idx):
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
            kind = node.get("kind")
            ln = node.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            if kind == "field":
                first = len(lines[ln - 1])
                for i, ch in enumerate(lines[ln - 1]):
                    if ch not in " \t":
                        first = i
                        break
                end = _semicolon(lines, ln - 1, first)
                if end is not None:
                    node["span"] = {
                        "file": unit.get("path"),
                        "line": ln,
                        "col": first + 1,
                        "end_line": end[0],
                        "end_col": end[1],
                    }
                continue
            if kind not in ("return", "goto"):
                continue
            word = kind
            matches = list(re.finditer(r"\b" + word + r"\b", lines[ln - 1]))
            if not matches:
                continue
            key = (ln, word)
            k = used.get(key, 0)
            used[key] = k + 1
            m = matches[min(k, len(matches) - 1)]
            end = _semicolon(lines, ln - 1, m.end())
            if end is None:
                continue
            node["span"] = {
                "file": unit.get("path"),
                "line": ln,
                "col": m.start() + 1,
                "end_line": end[0],
                "end_col": end[1],
            }
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for node in unit.get("nodes", []):
            if node.get("kind") not in ("return", "goto", "field"):
                continue
            if not isinstance(node.get("span"), dict):
                errs.append("%s: node %s (%s) has no span"
                            % (unit.get("path"), node.get("id"), node.get("kind")))
    return errs


if __name__ == "__main__":
    print("audit_node_spans: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
