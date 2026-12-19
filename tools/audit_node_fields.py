#!/usr/bin/env python3
"""S1b: fill selected-node `fields` where the source span gives a fact."""
import os
import re
import sys

IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for node in unit.get("nodes", []):
            if node.get("kind") != "call":
                continue
            sp = node.get("span")
            if not isinstance(sp, dict):
                continue
            ln = sp.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            col = (sp.get("col") or 1) - 1
            m = IDENT.match(lines[ln - 1][col:])
            if m:
                node.setdefault("fields", {})["callee"] = m.group(0)
    return data


if __name__ == "__main__":
    print("audit_node_fields: use apply() from ct_audit_all.py")
    sys.exit(0)
