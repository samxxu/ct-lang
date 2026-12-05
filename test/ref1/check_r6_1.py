#!/usr/bin/env python3
"""check_r6_1.py - R6-1 driver split fixture (W6 cap 250).

R6-1 (roadmap §3 W6) splits the 866-line `Driver::run` into a `Command` record
plus one subcommand per mode. The fixture pins what "split" means:

  * `run` in tool/driver/Driver.h.ct is at most 250 lines;
  * a `struct Command` record is declared in the same unit;
  * at least four `cmd_*` subcommand functions exist, each at most 250 lines;
  * `run` dispatches to them (its body names at least three `cmd_*` helpers).

The 250-line ceiling is the W6 function cap (roadmap §2.2); a "split" that
leaves the old body under a new name is still red.

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import json
import os
import re
import subprocess
import sys

CAP = 250
CT = os.path.join("selfhost", "ct-ast")
DRIVER = "tool/driver/Driver.h.ct"


def body_of(path, name):
    """Return the source lines of `name`'s definition (best effort)."""
    text = open(path, encoding="utf-8", errors="replace").read()
    m = re.search(r"^\s*(?:pub\s+)?(?:static\s+)?int\s+%s\s*\([^;]*\)\s*\{" % re.escape(name),
                  text, re.M)
    if not m:
        return None
    i = text.index("{", m.start())
    depth = 0
    for j in range(i, len(text)):
        if text[j] == "{":
            depth += 1
        elif text[j] == "}":
            depth -= 1
            if depth == 0:
                return text[i:j + 1]
    return None


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    driver = os.path.join(root, CT, DRIVER)
    fails = []

    p = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max",
                        str(CAP), "--json"], cwd=root,
                       capture_output=True, text=True)
    try:
        items = json.loads(p.stdout)["items"]
    except (ValueError, KeyError):
        print("check_r6_1: fn_size did not return JSON: %s"
              % (p.stderr.strip()[:200]), file=sys.stderr)
        return 1

    rows = [i for i in items if i["name"] == "run" and i["file"] == DRIVER]
    if not rows:
        fails.append("Driver::run is not measured at %s" % DRIVER)
    elif rows[0]["lines"] > CAP:
        fails.append("Driver::run is %d lines (cap %d)"
                     % (rows[0]["lines"], CAP))

    src = open(driver, encoding="utf-8", errors="replace").read()
    if not re.search(r"^struct Command\s*\{", src, re.M):
        fails.append("no `struct Command` record in %s" % DRIVER)

    cmds = [i for i in items
            if i["file"] == DRIVER and i["name"].startswith("cmd_")]
    if len(cmds) < 4:
        fails.append("only %d `cmd_*` subcommand function(s); expected >=4"
                     % len(cmds))
    for i in cmds:
        if i["lines"] > CAP:
            fails.append("%s is %d lines (cap %d)" % (i["name"], i["lines"], CAP))

    run_body = body_of(driver, "run") or ""
    named = set(re.findall(r"\b(cmd_[a-z0-9_]+)\s*\(", run_body))
    if len(named) < 3:
        fails.append("run dispatches to %d cmd_* helper(s); expected >=3"
                     % len(named))

    if fails:
        for f in fails:
            print("check_r6_1: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
