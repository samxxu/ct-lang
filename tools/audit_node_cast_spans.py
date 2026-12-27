#!/usr/bin/env python3
"""S1b: source spans for `cast` nodes (node-level)."""
import os
import re
import sys

BUILTIN = set("void char short int long float double signed unsigned const volatile struct union enum size_t ssize_t ptrdiff_t FILE DIR".split())
TYPERE = re.compile(r"^(?:(?:const|volatile|struct|union|enum|signed|unsigned|long|short)\s+)*([A-Za-z_][A-Za-z0-9_]*)(?:\s+[A-Za-z_][A-Za-z0-9_]*)*\s*(\*+)?\s*$")
CAST = re.compile(r"\(([^()]*)\)")


def _is_type(text, types):
    text = text.strip()
    # Keep the generic arguments for membership checking: the base type may be
    # a generic constructor not listed in `types`, while an argument (e.g.
    # `Unit` in `Vec<Unit> *`) is a real type from the unit table.
    words = re.findall(r"[A-Za-z_][A-Za-z0-9_]*", text)
    # Generic instantiations such as `Vec<Unit> *` are casts too.  Strip the
    # balanced angle-bracket arguments before checking the base type so the
    # scanner does not silently drop a source span for a generic cast.
    prev = None
    while prev != text:
        prev = text
        text = re.sub(r"<[^<>]*>", "", text)
    m = TYPERE.match(text)
    if not m:
        return False
    return any(w in BUILTIN or w in types for w in words)


def _match_paren(lines, i, j):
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


def _skip_ws(lines, i, j):
    state = "code"
    while i < len(lines):
        s = lines[i]
        while j < len(s):
            ch = s[j]
            nxt = s[j + 1] if j + 1 < len(s) else ""
            if state == "code":
                if ch in " \t\r":
                    j += 1
                    continue
                if ch == "/" and nxt == "/":
                    state = "line"; j += 2; continue
                if ch == "/" and nxt == "*":
                    state = "block"; j += 2; continue
                return i, j
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"; j += 2; continue
                j += 1
                continue
        i += 1
        j = 0
        if state == "line":
            state = "code"
    return i, j


def _operand_end(lines, i, j):
    i, j = _skip_ws(lines, i, j)
    if i >= len(lines) or j >= len(lines[i]):
        return None
    s = lines[i]
    while j < len(s) and s[j] in "-+!*&~":
        j += 1
        i, j = _skip_ws(lines, i, j)
        if i >= len(lines) or j >= len(lines[i]):
            return None
        s = lines[i]
    if j < len(s) and s[j] in "(\"'":
        if s[j] == "(":
            return _match_paren(lines, i, j)
        q = s[j]
        j += 1
        while i < len(lines):
            s = lines[i]
            while j < len(s):
                if s[j] == "\\":
                    j += 2
                    continue
                if s[j] == q:
                    return i + 1, j + 1
                j += 1
            i += 1
            j = 0
        return None
    if j < len(s) and (s[j].isalnum() or s[j] == "_"):
        while j < len(s) and (s[j].isalnum() or s[j] == "_"):
            j += 1
        while True:
            i, j = _skip_ws(lines, i, j)
            if i >= len(lines) or j >= len(lines[i]):
                break
            s = lines[i]
            if s[j] == "(":
                e = _match_paren(lines, i, j)
                if not e:
                    break
                i, j = e[0] - 1, e[1]
                continue
            if s[j] == "[":
                depth = 0
                ii, jj = i, j
                while ii < len(lines):
                    ss = lines[ii]
                    while jj < len(ss):
                        if ss[jj] == "[":
                            depth += 1
                        elif ss[jj] == "]":
                            depth -= 1
                            if depth == 0:
                                i, j = ii, jj + 1
                                break
                        jj += 1
                    if jj < len(ss):
                        break
                    ii += 1
                    jj = 0
                continue
            if s[j] == "." or (s[j] == "-" and j + 1 < len(s) and s[j + 1] == ">"):
                j += 1 if s[j] == "." else 2
                i, j = _skip_ws(lines, i, j)
                if i < len(lines) and j < len(lines[i]):
                    s = lines[i]
                    while j < len(s) and (s[j].isalnum() or s[j] == "_"):
                        j += 1
                continue
            break
        return i + 1, j
    return None


def apply(data, root):
    types = set()
    for u in data.get("units", []):
        for t in u.get("types", []):
            n = (t.get("name") or "").replace("struct ", "")
            types.add(n)
            if "_" in n:
                types.add(n.rsplit("_", 1)[-1])
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        used = {}
        for node in unit.get("nodes", []):
            if node.get("kind") != "cast":
                continue
            ln = node.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            cast_line = None
            valid = []
            for back in range(0, 5):
                cand = ln - back
                if cand < 1:
                    break
                s = lines[cand - 1]
                candidates = [m for m in CAST.finditer(s) if _is_type(m.group(1), types)]
                if not candidates:
                    continue
                valid = []
                for m in candidates:
                    e = _operand_end(lines, cand - 1, m.end())
                    if e is not None:
                        valid.append((m, e))
                if valid:
                    cast_line = cand
                    break
            if cast_line is None:
                continue
            k = used.get(cast_line, 0)
            used[cast_line] = k + 1
            m, end = valid[min(k, len(valid) - 1)]
            node["span"] = {
                "file": unit.get("path"),
                "line": cast_line,
                "col": m.start() + 1,
                "end_line": end[0],
                "end_col": end[1],
            }
    return data


if __name__ == "__main__":
    print("audit_node_cast_spans: use apply() from ct_audit_all.py")
    sys.exit(0)
