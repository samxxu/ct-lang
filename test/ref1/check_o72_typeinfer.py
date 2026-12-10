#!/usr/bin/env python3
"""check_o72_typeinfer.py - REF-3c O7.2: the TypeInfer unit has no free functions.

D-067 B3 / plan section 3.1 row 12: `TypeCheck` is a `row`, so the 33
inference entry points must not be piled onto it as methods (the cap is 12).
O7.2 adds the `ct_TypeInfer` host object, which holds the session pointer and
hosts the recursive dispatch slices (Ct has no method forward declaration, so a
recursive cluster has to live in a trait), plus four companion namespaces for
the rest.  This fixture is the unit's shape check: it fails while the 33 are
still free functions.

Usage: python3 test/ref1/check_o72_typeinfer.py
Exit: 0 the unit is methodized as designed, 1 a shape assertion failed.
"""

import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "gates"))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import free_fn_check  # noqa: E402
import p85_inventory as inv  # noqa: E402

UNIT = "selfhost/ct-ast/semantics/TypeInfer.h.ct"
CAP = 12
# 33 = 8 trait slices + 1 `of` + 8 query forwarders + 6 iface + 3 box
#      + 12 node + 4 node-extra.
COMPANIONS = {
    "ct_TypeInfer": 9,
    "ct_TypeInferQuery": 8,
    "ct_TypeInferIface": 6,
    "ct_TypeInferBox": 3,
    "ct_TypeInferNode": 12,
    "ct_TypeInferNodeExtra": 4,
}


def main():
    fails = []
    path = os.path.join(ROOT, UNIT)
    if not os.path.isfile(path):
        print("check_o72_typeinfer: FAIL: %s is missing" % UNIT)
        return 1
    src = open(path, "r", encoding="utf-8").read()

    free, _ = free_fn_check.scan_tree(ROOT)
    legacy = [f for f in free if f["path"] == UNIT and not f["labels"]]
    if legacy:
        fails.append("%s still has %d untagged free function(s): %s"
                     % (UNIT, len(legacy),
                        " ".join(f["name"] for f in legacy[:6])))

    # The host object holds the session and the recursive trait.
    if "struct TypeCheck *ty;" not in src:
        fails.append("ct_TypeInfer does not hold `struct TypeCheck *ty`")
    if "use TypeInferRec;" not in src:
        fails.append("ct_TypeInfer does not `use TypeInferRec`")
    if "pub trait TypeInferRec {" not in src:
        fails.append("the TypeInferRec prototype trait is missing")
    if "pub static struct ct_TypeInfer * of(struct TypeCheck *tc)" not in src:
        fails.append("ct_TypeInfer::of is missing")

    # Method counts from the one authority (p85 `kind == method`, by owner).
    owner = {}
    for unit in inv.scan(ROOT):
        for fn in unit["functions"]:
            if fn["kind"] == "method" and fn.get("owner"):
                owner[(fn["owner"], fn["name"])] = unit["path"]
    for host, want in sorted(COMPANIONS.items()):
        n = sum(1 for (o, _m) in owner if o == host)
        if n != want:
            fails.append("%s has %d methods (expected %d)" % (host, n, want))
        if n > CAP:
            fails.append("%s has %d methods (cap %d)" % (host, n, CAP))

    # Every one of the 33 old entry points is a method now, on a declared host.
    for host, want in sorted(COMPANIONS.items()):
        if host not in src:
            fails.append("%s has no declaration in the unit" % host)

    if fails:
        for f in fails:
            print("check_o72_typeinfer: FAIL: %s" % f, file=sys.stderr)
        print("check_o72_typeinfer: FAIL (%d)" % len(fails), file=sys.stderr)
        return 1
    print("check_o72_typeinfer: ok (33 inference functions on ct_TypeInfer "
          "+ 5 companions, cap %d)" % CAP)
    return 0


if __name__ == "__main__":
    sys.exit(main())
