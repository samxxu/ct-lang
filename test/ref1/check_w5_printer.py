#!/usr/bin/env python3
"""check_w5_printer.py - R5-3 LIR printer relocation fixture.

R5-3 (roadmap §3 W5) moves the `lw_pw_*` LIR-to-C printers out of the
lowering module and into `emit`, and retires the process-wide `g_lir_out`
sink. The printer owns the bytes; the lowering module owns only the walk.

Assertions:
  * `g_lir_out` appears nowhere under selfhost/ct-ast;
  * every `lw_pw_*` function is defined under `backend/emit/`;
  * `ct_lir_try_body` is defined under `backend/emit/`;
  * no `lw_pw_*` function (and no `lw_pws_*` split helper) is over 250 lines
    (the W5 function ceiling);
  * `lir` does not import `emit` (the move must not close an import cycle).

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import json
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
CT = os.path.join(ROOT, "selfhost", "ct-ast")


def main():
    fails = []
    # 1. g_lir_out is gone.
    p = subprocess.run(["grep", "-rn", "g_lir_out", CT], capture_output=True,
                       text=True)
    if p.returncode == 0:
        fails.append("g_lir_out still appears in %d place(s)"
                     % len(p.stdout.splitlines()))
    # 2. lw_pw_* and ct_lir_try_body live in emit.
    def scan_defs(path):
        out = []
        for i, line in enumerate(open(path, encoding="utf-8", errors="replace"), 1):
            m = re.match(r'^(?:pub\s+)?(?:static\s+)?int\s+([a-z_]\w*)\s*\(', line)
            if m:
                out.append(m.group(1))
        return out
    for dirpath, _dirs, names in os.walk(CT):
        for name in names:
            if not name.endswith(".ct"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, CT)
            defs = scan_defs(path)
            for fn in defs:
                if fn.startswith("lw_pw_") and not rel.startswith("backend/emit/"):
                    fails.append("%s is defined in %s (expected backend/emit/)"
                                 % (fn, rel))
                if fn == "ct_lir_try_body" and not rel.startswith("backend/emit/"):
                    fails.append("ct_lir_try_body is defined in %s (expected backend/emit/)"
                                 % rel)
    # 3. the split pieces and the two remaining giants are <=250.
    fn = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max",
                         "250", "--json"], cwd=ROOT, capture_output=True,
                        text=True)
    try:
        items = json.loads(fn.stdout)["items"]
    except (ValueError, KeyError):
        fails.append("fn_size did not return JSON")
        items = []
    for it in items:
        if (it["name"].startswith("lw_pw_") or it["name"].startswith("lw_pws_")):
            if it["lines"] > 250:
                fails.append("%s is %d lines (cap 250)"
                             % (it["name"], it["lines"]))
    # 4. lir must not import emit.
    for dirpath, _dirs, names in os.walk(os.path.join(CT, "backend", "lir")):
        for name in names:
            if name.endswith(".ct"):
                txt = open(os.path.join(dirpath, name), encoding="utf-8",
                           errors="replace").read()
                if "backend::emit::" in txt:
                    fails.append("%s imports backend::emit (cycle)" % name)
    if fails:
        for f in fails:
            print("check_w5_printer: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
