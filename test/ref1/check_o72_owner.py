#!/usr/bin/env python3
"""check_o72_owner.py - REF-3c O7.2: the OwnershipPlanner unit has no free functions.

D-067 plan section 3.1 row 1: the 104 ownership decisions belong to the
`ct_OwnPlanner` host object (it holds the `ct_OwnHost *` and the row tables)
and to a small set of companion namespaces; the 14 `ct_OwnHost` function
pointers stay `callback` only.  The recursive cluster (5 self-recursive
helpers and `adt_owns` / `adt_own_kind`) is a trait impl on the planner,
because Ct has no method forward declaration.  `ct_OwnRec` forwards the old
explicit-host spelling for every caller.

Usage: python3 test/ref1/check_o72_owner.py
Exit: 0 the unit is methodized as designed, 1 a shape assertion failed.
"""

import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "gates"))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import free_fn_check  # noqa: E402
import p85_inventory as inv  # noqa: E402

UNIT = "selfhost/ct-ast/semantics/OwnershipPlanner.type.ct"
CAP = 12
# 104 bodies = 97 static methods + 2 planner instance methods + 7 trait
# slices - 1 (own_planner becomes `get`) + 7 forwarders.
COMPANIONS = {
    "ct_OwnPlanner": 10,      # get + own_decide + own_move_index + 7 trait
    "ct_OwnRec": 7,           # the explicit-host forwarders
    "ct_OwnRows": 12,
    "ct_OwnRowsPush": 11,
    "ct_OwnSession": 12,
    "ct_OwnBlock": 10,
    "ct_OwnText": 12,
    "ct_OwnType": 10,
    "ct_OwnDecl": 12,
    "ct_OwnRet": 10,
    "ct_OwnFind": 3,
    "ct_OwnClass": 2,
}


def main():
    fails = []
    path = os.path.join(ROOT, UNIT)
    if not os.path.isfile(path):
        print("check_o72_owner: FAIL: %s is missing" % UNIT)
        return 1
    src = open(path, "r", encoding="utf-8").read()

    free, _ = free_fn_check.scan_tree(ROOT)
    legacy = [f for f in free if f["path"] == UNIT and not f["labels"]]
    if legacy:
        fails.append("%s still has %d untagged free function(s): %s"
                     % (UNIT, len(legacy),
                        " ".join(f["name"] for f in legacy[:6])))

    if "pub struct ct_OwnPlanner {" not in src:
        fails.append("the ct_OwnPlanner host object is missing")
    if "struct ct_OwnHost *host;" not in src:
        fails.append("ct_OwnPlanner does not hold `struct ct_OwnHost *host`")
    if "use OwnRec;" not in src:
        fails.append("ct_OwnPlanner does not `use OwnRec`")
    if "pub trait OwnRec {" not in src:
        fails.append("the OwnRec prototype trait is missing")
    if "pub static struct ct_OwnPlanner * get()" not in src:
        fails.append("ct_OwnPlanner::get is missing")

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
        if host not in src:
            fails.append("%s has no declaration in the unit" % host)

    if fails:
        for f in fails:
            print("check_o72_owner: FAIL: %s" % f, file=sys.stderr)
        print("check_o72_owner: FAIL (%d)" % len(fails), file=sys.stderr)
        return 1
    print("check_o72_owner: ok (104 ownership decisions on ct_OwnPlanner + 11 "
          "companions, cap %d)" % CAP)
    return 0


if __name__ == "__main__":
    sys.exit(main())
