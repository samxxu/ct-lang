#!/usr/bin/env python3
"""check_type_caps.py - R6-types: behaviour types at <=12 fields / <=12 methods.

D-050 sets E5-7's type gate to the real inventory + no empty shells +
`--limits --fields 12 --methods 12` for value/session/host. This fixture pins
the eight over-limit types one at a time: each `test(ref1): R6-types <type> 红`
commit adds its row while the tree still fails, and the implementation commit
that follows splits it. `kind=row` is exempt (D-048 §5), so the fixture fails
if one of these is re-classified as a row instead of being split.

Usage: python3 test/ref1/check_type_caps.py [Type ...]
Exit: 0 all pinned types pass, 1 a violation.
"""

import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import module_check as mc  # noqa: E402

CAP = 12
# One row per implemented slice; the order is the W6f report's recommended
# order (cheap, low-risk types first).
PINNED = [
    ("TokenStream", 12, 12),
    ("Lexer", 12, 12),
    ("Emitter", 12, 12),
    ("Memory", 12, 12),
    ("Expr", 12, 12),
    ("Stmt", 12, 12),
    ("Parser", 12, 12),
    ("ParseSupport", 12, 12),
]

KINDS = None


def kind_of(module, name):
    global KINDS
    if KINDS is None:
        KINDS = {(r["module"], r["type"]): r["kind"]
                 for r in mc.load_types_tsv(ROOT)}
    return KINDS.get((module, name))


def main(argv):
    units = mc.scan_units(ROOT)
    by_type = {}
    for t in mc.collect_types(ROOT, mc.load_type_kinds(ROOT)):
        by_type.setdefault(t["type"], t)
    wanted = argv or [p[0] for p in PINNED]
    fails = []
    for row in PINNED:
        name, fcap, mcap = row
        if name not in by_type:
            fails.append("%s: not declared in the tree" % name)
            continue
        t = by_type[name]
        # The module a type belongs to: its file's module.toml `module` value.
        mod = None
        cfgs = mc.discover_modules(ROOT)
        for d, cfg in cfgs.items():
            if t["file"].startswith(d + os.sep) or t["file"] == d:
                mod = cfg.get("module", d)
                break
        kind = kind_of(mod, name) if mod else None
        if kind == "row":
            fails.append("%s is kind=row: a behaviour type cannot be exempted "
                         "by re-classification (D-048 §5/D-050)" % name)
            continue
        if kind is None:
            fails.append("%s: no types.tsv kind (module %r)" % (name, mod))
        if t["fields"] is not None and t["fields"] > fcap:
            fails.append("%s fields %d > %d" % (name, t["fields"], fcap))
        if t["methods"] > mcap:
            fails.append("%s methods %d > %d" % (name, t["methods"], mcap))
    for f in fails:
        print("check_type_caps: FAIL: %s" % f, file=sys.stderr)
    if fails:
        return 1
    print("check_type_caps: ok (%d behaviour type(s) within %d/%d)"
          % (len(wanted), CAP, CAP))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
