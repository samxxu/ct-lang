#!/usr/bin/env python3
"""S1b: attach inherent impl methods to their type entries (D-070)."""
import sys


def apply(data):
    by_name = {}
    for unit in data.get("units", []):
        for t in unit.get("types", []):
            if t.get("name"):
                by_name.setdefault(t["name"], t)
    for unit in data.get("units", []):
        for fn in unit.get("functions", []):
            if fn.get("kind") not in ("method", "static") or fn.get("trait"):
                continue
            target = (fn.get("target") or "").replace("struct ", "")
            t = by_name.get(target)
            if t is None:
                continue
            t.setdefault("methods", []).append({
                "name": fn.get("name"),
                "kind": fn.get("kind"),
                "pub": fn.get("visibility") == "pub",
                "returns": fn.get("return_type") or "",
                "params": [
                    {"name": p.get("name"), "type": p.get("type"),
                     **({"span": p["span"]} if p.get("span") else {})}
                    for p in (fn.get("params") or [])
                ],
            })
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for t in unit.get("types", []):
            for m in t.get("methods", []):
                if not isinstance(m.get("pub"), bool):
                    errs.append("%s: type %r method %r has no pub bool"
                                % (unit.get("path"), t.get("name"), m.get("name")))
                if not isinstance(m.get("params"), list):
                    errs.append("%s: type %r method %r has no params list"
                                % (unit.get("path"), t.get("name"), m.get("name")))
    return errs


if __name__ == "__main__":
    print("audit_type_methods: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
