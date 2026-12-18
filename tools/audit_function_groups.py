#!/usr/bin/env python3
"""S1b: group a unit's calls and locals under their function entry.

The compiler emits unit-level `calls` and `locals`; D-070 also wants
`units[].functions[].calls[]` and `.locals[]`.  The grouping is pure facts:

  * method C names are the caller spellings the compiler records:
    `<target>_<trait>_<name>` for a trait impl and `<target>_<name>` for an
    inherent method (free functions already carry their C name);
  * a local belongs to the greatest function line not after it (the fact layer
    has no body-end line yet; `body_span` stays a known gap).

Usage:
  python3 tools/audit_function_groups.py --check   # run the shape checks only
"""
import argparse
import sys

ROOT = None  # unused; kept import-free for embedding


def _target_tail(fn):
    target = (fn.get("target") or "").strip()
    parts = target.split()
    if parts and parts[0] in ("struct", "union", "interface") and len(parts) > 1:
        return parts[-1]
    return target


def _caller_name(fn):
    if fn.get("kind") == "method":
        name = fn.get("name") or ""
        target = _target_tail(fn)
        trait = fn.get("trait") or ""
        if trait:
            return "%s_%s_%s" % (target, trait, name)
        return "%s_%s" % (target, name)
    return fn.get("cname") or fn.get("name") or ""


def apply(data):
    """Add cname to methods and calls/locals to every function entry."""
    for unit in data.get("units", []):
        funcs = unit.get("functions") or []
        by_caller = {}
        for fn in funcs:
            cname = _caller_name(fn)
            if not fn.get("cname"):
                fn["cname"] = cname
            by_caller[cname] = fn
            if fn.get("kind") != "method" and fn.get("name"):
                by_caller.setdefault(fn["name"], fn)
        for call in unit.get("calls") or []:
            owner = by_caller.get(call.get("caller"))
            if owner is not None:
                owner.setdefault("calls", []).append(
                    {"callee": call.get("callee"), "line": call.get("line")})
        ordered = sorted(funcs, key=lambda f: f.get("line") or 0)
        for fn in funcs:
            if not fn.get("kind"):
                fn["kind"] = "free"
            fn.setdefault("has_goto", False)
        for node in unit.get("nodes") or []:
            if node.get("kind") != "goto":
                continue
            owner = None
            nline = node.get("line") or 0
            for fn in ordered:
                if (fn.get("line") or 0) <= nline:
                    owner = fn
                else:
                    break
            if owner is not None:
                owner["has_goto"] = True
        for local in unit.get("locals") or []:
            owner = None
            lline = local.get("line") or 0
            for fn in ordered:
                if (fn.get("line") or 0) <= lline:
                    owner = fn
                else:
                    break
            if owner is not None:
                out = {"name": local.get("name"), "type": local.get("type"),
                       "line": local.get("line")}
                for k in ("dims", "static"):
                    if k in local:
                        out[k] = local[k]
                owner.setdefault("locals", []).append(out)
        for fn in funcs:
            fn.setdefault("calls", [])
            fn.setdefault("locals", [])
    return data


def check(data):
    """Return a list of invariant violations for the grouped document."""
    errs = []
    for unit in data.get("units", []):
        funcs = unit.get("functions") or []
        call_total = sum(len(f.get("calls") or []) for f in funcs)
        unit_total = len(unit.get("calls") or [])
        if call_total != unit_total:
            errs.append("%s: %d grouped calls != %d unit calls"
                        % (unit.get("path"), call_total, unit_total))
        local_total = sum(len(f.get("locals") or []) for f in funcs)
        unit_locals = len(unit.get("locals") or [])
        if local_total != unit_locals:
            errs.append("%s: %d grouped locals != %d unit locals"
                        % (unit.get("path"), local_total, unit_locals))
        for fn in funcs:
            if not fn.get("cname"):
                errs.append("%s: function %r has no cname"
                            % (unit.get("path"), fn.get("name")))
            if not fn.get("kind"):
                errs.append("%s: function %r has no kind"
                            % (unit.get("path"), fn.get("name")))
            if not isinstance(fn.get("has_goto"), bool):
                errs.append("%s: function %r has no has_goto"
                            % (unit.get("path"), fn.get("name")))
    return errs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.parse_args()
    print("audit_function_groups: use apply()/check() from ct_audit_all.py")
    return 0


if __name__ == "__main__":
    sys.exit(main())
