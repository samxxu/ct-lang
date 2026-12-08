#!/usr/bin/env python3
"""REF-3 O5b/O6: the type inventory is the real inventory.

`selfhost/types.tsv` is the pinned type-node list for the 14 compiler slices
(`module_check --types`).  This fixture makes it a REF-3 acceptance item:

  * every declared type has exactly one row, and every row names a declared
    type (no duplicate rows, no stale rows);
  * the row set equals the union of the slices' `module.toml` `types` lists;
  * the O5/O5b sub-objects and the O6 writer/plan objects are in that list --
    a structural split that forgets to register its new records is red.

The judgement lives in `tools/module_check.py --types` (D-050); this file is
the REF-3 entry point so `test/ref3/` covers the item instead of relying on a
manual command.

Exit: 0 green, 1 the inventory is incomplete/inconsistent, 2 usage.
"""

import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TYPES_TSV = os.path.join(ROOT, "selfhost", "types.tsv")


def main():
    proc = subprocess.run(
        [sys.executable, os.path.join(ROOT, "tools", "module_check.py"),
         "--types"],
        cwd=ROOT, capture_output=True, text=True)
    out = (proc.stdout + proc.stderr).strip()
    if proc.returncode != 0:
        for line in out.splitlines():
            print("  FAIL  %s" % line)
        print("check_types_inventory: FAIL (%d finding(s))"
              % len(out.splitlines()))
        return 1
    rows = [l for l in open(TYPES_TSV, encoding="utf-8")
            if l.strip() and not l.startswith("#")]
    print("  ok    %s" % out.splitlines()[-1])
    print("check_types_inventory: OK (%d row(s))" % len(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main())
