#!/usr/bin/env python3
"""check_fn_cap.py - R3-2 per-function cap fixture.

Usage: check_fn_cap.py <name> [helper-prefix ...]

Reads `tools/fn_size.py --all --json` and fails when the named function is
missing or over the W3 cap (400 lines), or when any function whose name starts
with one of the helper prefixes is over the cap. The prefixes pin the pieces a
split extracts: a "split" that leaves a 500-line helper is the same debt.

Exit: 0 pass, 1 a failed assertion, 2 usage.
"""

import json
import os
import subprocess
import sys

CAP = 400


def main():
    if len(sys.argv) < 2:
        print("usage: check_fn_cap.py <name> [prefix ...]", file=sys.stderr)
        return 2
    name = sys.argv[1]
    prefixes = sys.argv[2:]
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    p = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max",
                        str(CAP), "--json"], cwd=root,
                       capture_output=True, text=True)
    if p.returncode != 0 and not p.stdout.strip():
        print("check_fn_cap: fn_size failed: %s" % p.stderr.strip()[:200],
              file=sys.stderr)
        return 1
    try:
        items = json.loads(p.stdout)["items"]
    except (ValueError, KeyError):
        print("check_fn_cap: fn_size did not return JSON", file=sys.stderr)
        return 1

    fails = []
    main_rows = [i for i in items if i["name"] == name]
    if not main_rows:
        fails.append("%s is not measured" % name)
    elif main_rows[0]["lines"] > CAP:
        fails.append("%s is %d lines (cap %d)"
                     % (name, main_rows[0]["lines"], CAP))
    for i in sorted(items, key=lambda r: -r["lines"]):
        if any(i["name"].startswith(pre) for pre in prefixes):
            if i["lines"] > CAP:
                fails.append("helper %s is %d lines (cap %d)"
                             % (i["name"], i["lines"], CAP))
    if fails:
        for f in fails:
            print("check_fn_cap: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
