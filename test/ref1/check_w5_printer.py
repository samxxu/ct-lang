#!/usr/bin/env python3
"""check_w5_printer.py - R5-3 LIR printer relocation fixture.

R5-3 (roadmap §3 W5) moves the `lw_pw_*` LIR-to-C printers out of the
lowering module and into `emit`, and retires the process-wide `g_lir_out`
sink. The printer owns the bytes; the lowering module owns only the walk.

Assertions:
  * `g_lir_out` appears nowhere under selfhost/ct-ast;
  * every `lw_pw_*` function is defined under `emit/`;
  * `ct_lir_try_body` is defined under `emit/`;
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
    # 2. O7.5: the printer is the `LirPrinter` object in emit; no old free
    #    `lw_pw_*` / `lw_pws_*` / `ct_lir_try_body` definition may remain.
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
            for fn in scan_defs(path):
                if fn.startswith("lw_pw_") or fn.startswith("lw_pws_"):
                    fails.append("%s is still a free function in %s"
                                 % (fn, rel))
                if fn in ("ct_lir_try_body", "ct_lir_emit"):
                    fails.append("%s is still a free function in %s"
                                 % (fn, rel))
    lp = os.path.join(CT, "emit", "LirPrint.type.ct")
    text = open(lp, encoding="utf-8", errors="replace").read()
    for needle in ("pub struct ct_LirPrinter", "pub static int try_body(",
                   "pub static int emit(", "impl LirCondOps for ct_LirCond",
                   "impl LirExprOps for ct_LirExpr",
                   "impl LirExprLeafOps for ct_LirExprLeaf",
                   "impl LirStmtOps for ct_LirStmt",
                   "impl LirStmtArmOps for ct_LirStmtArm"):
        if needle not in text:
            fails.append("LirPrint is missing %r" % needle)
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
        if it.get("file") == "emit/LirPrint.type.ct":
            if it["lines"] > 250:
                fails.append("%s is %d lines (cap 250)"
                             % (it["name"], it["lines"]))
    # 4. lir must not import emit.
    for dirpath, _dirs, names in os.walk(os.path.join(CT, "lir")):
        for name in names:
            if name.endswith(".ct"):
                txt = open(os.path.join(dirpath, name), encoding="utf-8",
                           errors="replace").read()
                if "emit::" in txt:
                    fails.append("%s imports emit (cycle)" % name)
    if fails:
        for f in fails:
            print("check_w5_printer: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
