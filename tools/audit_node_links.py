#!/usr/bin/env python3
"""S1b: select-only children + reverse parent links for `nodes[]`.

D-070 section 3 makes `nodes[]` a tree of *selected* structural nodes with
`parent` and `children`.  The compiler's fact layer emits the raw child slots
(`a`/`b`/`c`/`d`), which also name non-selected nodes.  This layer filters the
child list to the selected set and fills each selected node's `parent` from the
reverse edges; a selected node without a selected direct parent has `parent:
null` (the gap is a fact-layer limit, not a fabricated ancestor).
"""
import sys


def apply(data):
    for unit in data.get("units", []):
        nodes = unit.get("nodes") or []
        ids = {n.get("id") for n in nodes if n.get("id") is not None}
        by_id = {n.get("id"): n for n in nodes if n.get("id") is not None}
        for n in nodes:
            n["children"] = [c for c in (n.get("children") or []) if c in ids]
            n["parent"] = None
            n.setdefault("type", None)
            n.setdefault("fields", {})
        for n in nodes:
            for c in n["children"]:
                child = by_id.get(c)
                if child is not None:
                    child["parent"] = n["id"]
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        nodes = unit.get("nodes") or []
        by_id = {n.get("id"): n for n in nodes if n.get("id") is not None}
        for n in nodes:
            for c in n.get("children") or []:
                if c not in by_id:
                    errs.append("%s: node %s child %s is not selected"
                                % (unit.get("path"), n.get("id"), c))
                elif by_id[c].get("parent") != n.get("id"):
                    errs.append("%s: node %s parent is %r, expected %r"
                                % (unit.get("path"), c,
                                   by_id[c].get("parent"), n.get("id")))
            if n.get("parent") is not None and n.get("parent") not in by_id:
                errs.append("%s: node %s parent %r is not selected"
                            % (unit.get("path"), n.get("id"), n.get("parent")))
            if "type" not in n or (n.get("type") is not None and not isinstance(n.get("type"), str)):
                errs.append("%s: node %s type is not null/string"
                            % (unit.get("path"), n.get("id")))
            if not isinstance(n.get("fields"), dict):
                errs.append("%s: node %s fields is not an object"
                            % (unit.get("path"), n.get("id")))
    return errs


if __name__ == "__main__":
    print("audit_node_links: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
