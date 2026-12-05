#!/usr/bin/env python3
"""check_r6_2_methods.py - R6-2 `Module` facade cap fixture (W6: <=12).

R6-2 (roadmap §3 W6) makes `build` an orchestration layer. The plan's final
DoD (REF-1 §2.3, E5-7) caps a behavioural type at 12 methods; `Module` still
carries 50 method prototypes because every stage was declared on the facade.
The split moves the stage helpers to free functions that take the facade as an
explicit first parameter (the R1-1 `mod_*` pattern), leaving a narrow entry
surface.

The fixture pins the measured fact, not a shape: `module_check --limits
--methods 12 --type Module` must pass. The `build` module's declared deps are
also pinned so a method move cannot smuggle in a new reverse dependency.

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import os
import re
import subprocess
import sys

CAP = 12
CT = os.path.join("selfhost", "ct-ast")
BUILD_TOML = os.path.join(CT, "build", "module.toml")
# build/module.toml deps at baseline 15b14d33d; a move may not add one.
BASELINE_DEPS = ["ast", "diag", "emit", "grammar", "lex", "lir", "program",
                 "semantics", "source", "symbols", "tir"]


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    fails = []

    p = subprocess.run(
        ["python3", "tools/module_check.py", "--limits", "--fields", "12",
         "--methods", str(CAP), "--type", "Module"],
        cwd=root, capture_output=True, text=True)
    if p.returncode != 0:
        detail = (p.stderr or p.stdout).strip().splitlines()
        fails.append("Module exceeds %d methods: %s"
                     % (CAP, detail[0] if detail else "no detail"))

    deps = None
    path = os.path.join(root, BUILD_TOML)
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    m = re.search(r"^deps\s*=\s*\[(.*?)\]", text, re.M | re.S)
    if not m:
        fails.append("%s has no deps list" % BUILD_TOML)
    else:
        deps = [x.strip().strip('"') for x in m.group(1).split(",")
                if x.strip()]
        added = [d for d in deps if d not in BASELINE_DEPS]
        if added:
            fails.append("build gained reverse dependency/deps: %s"
                         % ", ".join(added))

    if fails:
        for f in fails:
            print("check_r6_2_methods: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
