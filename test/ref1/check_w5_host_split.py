#!/usr/bin/env python3
"""check_w5_host_split.py - R5-2 host-type split fixture (W5 caps).

R5-2 (roadmap §3 W5) splits the two emitter/lowering hosts:

  * `Emitter`      -> <=12 fields / <=15 methods, with the field state in
                      `Emit*` records; the writer surface becomes free
                      functions per writer (`EmitExpr`/`DeclWriter`/...).
  * `LowerSession` -> <=12 fields, with the cursor/loop/flag/walk/table/hook
                      state in `Lower*` records.

Every record the split introduces is itself capped at 12 fields (a split that
leaves a 30-field record is the same debt under a new name).

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import module_check as mc  # noqa: E402


HOSTS = {
    "Emitter": (12, 15),
    "LowerSession": (12, None),
}

RECORDS = [
    # LowerSession split
    "LowerCursor", "LowerLoops", "LowerFlags", "LowerWalk",
    "LowerTables", "LowerHooks",
    # Emitter split
    "EmitEnv", "EmitUnitView", "EmitModes", "EmitAlloc", "EmitAbi",
    "EmitParseScratch", "EmitHoistScratch", "EmitIntoScratch", "EmitFail",
    "EmitGeneric", "EmitClosure", "EmitMapScratch",
]


def main():
    units = mc.scan_units(ROOT)
    by_type = {}
    for u in units:
        for name in list(HOSTS) + RECORDS:
            fields, traits = mc.struct_info(u, name)
            if fields is None:
                continue
            methods = mc.method_count(units, name, u)
            by_type[name] = (fields, methods, traits, u)
    fails = []
    for name, (fcap, mcap) in HOSTS.items():
        if name not in by_type:
            fails.append("%s is not declared" % name)
            continue
        fields, methods, traits, u = by_type[name]
        if fields > fcap:
            fails.append("%s has %d fields (cap %d)" % (name, fields, fcap))
        if mcap is not None and methods > mcap:
            fails.append("%s has %d methods (cap %d)" % (name, methods, mcap))
    for name in RECORDS:
        if name not in by_type:
            fails.append("record %s is not declared" % name)
            continue
        fields = by_type[name][0]
        if fields > 12:
            fails.append("record %s has %d fields (cap 12)" % (name, fields))
    if fails:
        for f in fails:
            print("check_w5_host_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
