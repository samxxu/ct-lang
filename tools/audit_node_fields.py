#!/usr/bin/env python3
"""S1b: fill selected-node `fields` where the source span gives a fact."""
import os
import re
import sys

IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


def _paren_after(line, keyword):
    i = line.find(keyword)
    if i < 0:
        return None
    i = line.find("(", i + len(keyword))
    if i < 0:
        return None
    depth = 0
    for j in range(i, len(line)):
        c = line[j]
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return line[i + 1:j].strip()
    return None


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        field_by_pos = {}
        for t in unit.get("types", []):
            for f in t.get("fields", []):
                sp = f.get("span") or {}
                if sp.get("line") and sp.get("col"):
                    field_by_pos[(sp["line"], sp["col"])] = f
        for node in unit.get("nodes", []):
            if node.get("kind") == "field":
                sp = node.get("span") or {}
                f = field_by_pos.get((sp.get("line"), sp.get("col")))
                if f is not None:
                    node["type"] = f.get("type")
                    node.setdefault("fields", {})["name"] = f.get("name")
                continue
            sp = node.get("span")
            if not isinstance(sp, dict):
                continue
            ln = sp.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            line = lines[ln - 1]
            if node.get("kind") == "call":
                col = (sp.get("col") or 1) - 1
                m = IDENT.match(line[col:])
                if m:
                    node.setdefault("fields", {})["callee"] = m.group(0)
            elif node.get("kind") in ("switch", "if", "while", "for"):
                keyword = node.get("kind")
                expr = _paren_after(line, keyword)
                if expr is not None:
                    key = {"switch": "discriminant", "if": "condition",
                           "while": "condition", "for": "header"}[keyword]
                    node.setdefault("fields", {})[key] = expr
    return data


if __name__ == "__main__":
    print("audit_node_fields: use apply() from ct_audit_all.py")
    sys.exit(0)
