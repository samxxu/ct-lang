#!/usr/bin/env python3
"""check_externals_d052.py - the registered D-052 112 exception.

`bootstrap/ct-ast` is the frozen seed; it is regenerated only at a release
tag (D-022). D-052 registered Symbols 112 as the only-down baseline until the
seed is regenerated, so `--externals` exits 1 on purpose. This fixture keeps
that exception explicit: the three counts must be exactly 6/5/112 and the
failure must be the Symbols cap line, not a missing/changed header.
"""

import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main():
    r = subprocess.run([sys.executable, "tools/module_check.py", "--externals",
                        "--leaves", "Lexer,Arena,Symbols"],
                       cwd=ROOT, text=True, capture_output=True)
    out = r.stdout + r.stderr
    fails = []
    for name, count in (("Lexer", 6), ("Arena", 5), ("Symbols", 112)):
        if not re.search(r"%s\s+externals\s+%d\b" % (name, count), out):
            fails.append("%s %d not in --externals output" % (name, count))
    if r.returncode != 1:
        fails.append("--externals rc=%d, want 1 (D-052 exception)" % r.returncode)
    if "Symbols header externals 112 > 10" not in out:
        fails.append("the failure is not the registered Symbols 112 cap line")
    if fails:
        for f in fails:
            print("check_externals_d052: FAIL: " + f, file=sys.stderr)
        return 1
    print("check_externals_d052: OK (D-052: 6/5/112, Symbols cap is the registered exception)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
