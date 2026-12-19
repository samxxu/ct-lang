#!/usr/bin/env python3
"""S1b: source-level qualified names for `types[]` (D-070)."""
import sys


def apply(data):
    for unit in data.get("units", []):
        ns = unit.get("namespace") or ""
        for t in unit.get("types", []):
            name = t.get("name") or ""
            base = name
            if ns and name.startswith(ns + "_"):
                base = name[len(ns) + 1:]
            t["qualified"] = ("%s::%s" % (ns, base)) if ns else base
            for m in t.get("methods") or []:
                if "pub" not in m:
                    m["pub"] = (t.get("visibility") == "pub")
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for t in unit.get("types", []):
            if not t.get("qualified"):
                errs.append("%s: type %r has no qualified"
                            % (unit.get("path"), t.get("name")))
            for m in t.get("methods") or []:
                if not isinstance(m.get("pub"), bool):
                    errs.append("%s: type %r method %r has no pub bool"
                                % (unit.get("path"), t.get("name"), m.get("name")))
    return errs


if __name__ == "__main__":
    print("audit_type_names: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
