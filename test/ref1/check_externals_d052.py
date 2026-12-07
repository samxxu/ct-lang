#!/usr/bin/env python3
"""check_externals_d052.py - the D-045 generated-header target 6/5/10.

`bootstrap/ct-ast` is the frozen seed; W11 re-pins it after the session
migration. D-052 registered Symbols 112 as the older only-down exception;
after the W11 re-pin the header is at the ten-facade target and the command
exits 0. This fixture keeps the three counts explicit: exactly 6/5/10 and no
missing/changed header.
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
    for name, count in (("Lexer", 6), ("Arena", 5), ("Symbols", 10)):
        if not re.search(r"%s\s+externals\s+%d\b" % (name, count), out):
            fails.append("%s %d not in --externals output" % (name, count))
    if r.returncode != 0:
        fails.append("--externals rc=%d, want 0 (D-045 target)" % r.returncode)
    if "FAIL" in out:
        fails.append("--externals still reports a failure")
    if fails:
        for f in fails:
            print("check_externals_d052: FAIL: " + f, file=sys.stderr)
        return 1
    print("check_externals_d052: OK (D-045: 6/5/10, Symbols at the ten-facade cap)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
