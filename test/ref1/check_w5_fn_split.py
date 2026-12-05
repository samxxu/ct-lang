#!/usr/bin/env python3
"""check_w5_fn_split.py - R5-1 giant-function split fixture (W5 cap 250).

R5-1 (roadmap §3 W5) splits the two giants that used to be single bodies:

  * `lw_expr_body`  (backend/lir/LowerExpr.h.ct)
  * `em_expr_mcall` (now in backend/emit/EmitWriters.h.ct after R5-2)

The W5 ceiling is 250 lines (roadmap §2.2). The split's extracted pieces keep
a task prefix so a "split" that leaves a 500-line helper is still red:
`lw_eb_*` for the lowering body and `em_mc_*` for the call emitter.

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import json
import os
import subprocess
import sys

CAP = 250
TARGETS = {
    "lw_expr_body": ("backend/lir/LowerExpr.h.ct", "lw_eb_"),
    "em_expr_mcall": ("backend/emit/EmitWriters.h.ct", "em_mc_"),
}


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    p = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max",
                        str(CAP), "--json"], cwd=root,
                       capture_output=True, text=True)
    try:
        items = json.loads(p.stdout)["items"]
    except (ValueError, KeyError):
        print("check_w5_fn_split: fn_size did not return JSON: %s"
              % (p.stderr.strip()[:200]), file=sys.stderr)
        return 1

    fails = []
    for name, (path, prefix) in sorted(TARGETS.items()):
        rows = [i for i in items if i["name"] == name]
        if not rows:
            fails.append("%s is not measured" % name)
        else:
            row = rows[0]
            if row["file"] != path:
                fails.append("%s moved to %s (expected %s)"
                             % (name, row["file"], path))
            if row["lines"] > CAP:
                fails.append("%s is %d lines (cap %d)"
                             % (name, row["lines"], CAP))
        helps = [i for i in items if i["name"].startswith(prefix)]
        if not helps:
            fails.append("%s split helper prefix %r is not present" % (name, prefix))
        for i in helps:
            if i["lines"] > CAP:
                fails.append("helper %s is %d lines (cap %d)"
                             % (i["name"], i["lines"], CAP))
    if fails:
        for f in fails:
            print("check_w5_fn_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
