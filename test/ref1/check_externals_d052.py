#!/usr/bin/env python3
"""check_externals_d052.py - the D-045 generated-header target 6/5/10.

`bootstrap/ct-ast` is the frozen seed; W11 re-pinned it after the session
migration. D-052 registered Symbols 112/90 as an only-down exception; W12
removes that exception: the header is at the ten-facade target, the D-045 cap
is 6/5/10 and `tools/ref1-externals-baseline.tsv` pins the same values. This
fixture keeps the three counts explicit, checks the baseline file, and proves
the tool's only-down rule (a row above the actual count and a stale row below
it are both red).
"""

import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASELINE = os.path.join(ROOT, "tools", "ref1-externals-baseline.tsv")
TARGET = {"Lexer": 6, "Arena": 5, "Symbols": 10}


def read_baseline():
    rows = {}
    with open(BASELINE, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            if len(parts) == 2 and parts[1].isdigit():
                rows[parts[0]] = int(parts[1])
    return rows


def main():
    r = subprocess.run([sys.executable, "tools/module_check.py", "--externals",
                        "--leaves", "Lexer,Arena,Symbols"],
                       cwd=ROOT, text=True, capture_output=True)
    out = r.stdout + r.stderr
    fails = []
    for name, count in TARGET.items():
        if not re.search(r"%s\s+externals\s+%d\b" % (name, count), out):
            fails.append("%s %d not in --externals output" % (name, count))
    if r.returncode != 0:
        fails.append("--externals rc=%d, want 0 (D-045 target)" % r.returncode)
    if "FAIL" in out:
        fails.append("--externals still reports a failure")

    rows = read_baseline()
    if rows != TARGET:
        fails.append("baseline rows %r, want %r" % (rows, TARGET))

    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import module_check as mc  # noqa: E402

    headers = os.path.join(ROOT, "bootstrap", "ct-ast")
    errors, _ = mc.check_externals(headers, ["Symbols"], {"Symbols": 10},
                                   {"Symbols": 9})
    if not any("10 > baseline 9" in e for e in errors):
        fails.append("only-down rise over the baseline is not red")
    errors, _ = mc.check_externals(headers, ["Symbols"], {"Symbols": 10},
                                   {"Symbols": 11})
    if not any("10 < baseline 11" in e for e in errors):
        fails.append("stale baseline above the actual count is not red")

    if fails:
        for f in fails:
            print("check_externals_d052: FAIL: " + f, file=sys.stderr)
        return 1
    print("check_externals_d052: OK (D-045 6/5/10; D-052 exception removed; "
          "only-down baseline 10)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
