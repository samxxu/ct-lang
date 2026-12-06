#!/usr/bin/env python3
"""check_split.py - R1-1 fixture: Module is split, not renamed.

The baseline `pub struct Module` has 56 fields (aaa99bbe0).  R1-1 must move
them into Program / UnitTable / ImportTable / RunOptions so that no type is
over the W1 cap of 40 fields.  This fixture pins what "split" means:

  * Module, Program, UnitTable, ImportTable and RunOptions all exist;
  * each is <= 40 fields (MapTable/MapBind/Call are checked too);
  * the five types together still hold the leaf fields, after the four
    composition pointers are discounted -- a field dropped or duplicated on
    the way is red. The R1-1 baseline was 56; the v1.3.2 tree carries 57
    (`RunOptions` gained one field), R6-2c S1 removes the two parse-session
    pointers (`lex`, `p`) and S2 removes the two semantics-session pointers
    (`ty`, `mem`), so the pin is 53: the entries own them now.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

ORIGINAL_FIELDS = 53
LINK_FIELDS = 5            # Module.program, Module.opts, Module.ctx,
                           # Program.unit_table, Program.imports
GROUPS = ["Module", "Program", "UnitTable", "ImportTable", "RunOptions",
          "BuildCtx"]
EXTRA = ["MapTable", "MapBind", "Call"]
CAP = 40


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    target = None
    for u in mc.scan_units(root):
        if u.rel.endswith("Module.h.ct"):
            target = u
            break
    if target is None:
        print("check_split: FAIL: Module.h.ct is not in the tree", file=sys.stderr)
        return 1

    # Each group may live in its own unit after R1-2; take the first
    # declaration anywhere in the tree.
    fields = {name: None for name in GROUPS + EXTRA}
    units = mc.scan_units(root)
    units.sort(key=lambda u: 0 if u is target else 1)
    for u in units:
        for name in GROUPS + EXTRA:
            if fields[name] is None:
                f = mc.struct_info(u, name)[0]
                if f is not None:
                    fields[name] = f

    fails = []
    for name in GROUPS:
        if fields.get(name) is None:
            fails.append("%s is not declared in Module.h.ct" % name)
    for name in GROUPS + EXTRA:
        f = fields.get(name)
        if f is not None and f > CAP:
            fails.append("%s has %d fields (cap %d)" % (name, f, CAP))

    missing = [n for n in GROUPS if fields.get(n) is None]
    if not missing:
        total = sum(fields[n] for n in GROUPS)
        leaf = total - LINK_FIELDS
        if leaf != ORIGINAL_FIELDS:
            fails.append("split types hold %d leaf fields, baseline is %d"
                         % (leaf, ORIGINAL_FIELDS))
    if fails:
        for f in fails:
            print("check_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_split: ok (%s <= %d fields each; %d leaf fields preserved)"
          % ("/".join(GROUPS), CAP, ORIGINAL_FIELDS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
