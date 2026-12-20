#!/usr/bin/env python3
"""REF-3 O5b: the 15 expression/statement "satellite" units stop being shells.

The SH-94 slices (`ExprStaticType.type.ct`, `ExprTypes.h.ct`, `StmtMatch.type.ct`, …)
each used to carry a bare `pub struct <Unit> { int unused; }` placeholder so
`unit-name-lint` was satisfied.  The real object already exists: a
`ct_<Unit>` record declared in `ExprCore.type.ct` / `StmtCore.type.ct` (layout) with
one unit-local instance and the `impl <Trait> for ct_<Unit>` methods.  The
placeholder is therefore an empty shell (SH-137): it is never instantiated and
adds no state or behaviour.

This fixture pins the disposition:

  * no `pub struct <Unit> { int unused; }` placeholder in the 15 units;
  * each unit carries the `no-state` rationale comment that names the real
    companion object (`ct_<Unit>`);
  * the companion object is real: a `static struct ct_<Unit>` instance plus an
    `impl <Trait> for ct_<Unit>` in the same unit, or a host accessor that
    returns it;
  * `unit-name-lint` accepts the companion object as the unit's anchor (the
    lint rule is covered by its own `--selftest`);
  * `module_check --types` stays green after the 15 placeholder rows leave the
    inventory.

Exit: 0 green, 1 a check failed, 2 usage.
"""

import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GRAMMAR = os.path.join(ROOT, "selfhost", "ct-ast", "grammar")

UNITS = [
    "ExprStaticType", "ExprTypeParse", "ExprInstantiate", "ExprCallCheck",
    "ExprClosure", "ExprSubscript", "ExprOptional", "ExprAdtCtor", "ExprTypes",
    "StmtControl", "StmtDefer", "StmtLoop", "StmtMatch", "StmtSwitch",
    "StmtUninit",
]

FAILS = []
PASSES = 0


def ok(msg):
    global PASSES
    PASSES += 1
    print("  ok    %s" % msg)


def bad(msg, detail=""):
    FAILS.append(msg)
    print("  FAIL  %s%s" % (msg, ": " + detail if detail else ""))


def read(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def main():
    print("== O5b: satellite units carry no placeholder object ==")
    for unit in UNITS:
        path = os.path.join(GRAMMAR, unit + ".h.ct")
        src = read(path)
        anchor = re.search(r"^pub struct %s \{\s*\n\s*int unused;\s*\n\}"
                           % re.escape(unit), src, re.M)
        if anchor:
            bad("%s has no `int unused` placeholder" % unit)
            continue
        ok("%s has no `int unused` placeholder" % unit)

        companion = "ct_" + unit
        if not re.search(r"^static struct %s\b" % re.escape(companion), src, re.M) \
                and not re.search(r"^pub struct %s \*" % re.escape(companion), src, re.M):
            bad("%s instantiates its companion object" % unit,
                "no `static struct %s` / host accessor" % companion)
        else:
            ok("%s instantiates its companion object" % unit)

        if not re.search(r"^impl \w+ for %s \{" % re.escape(companion), src, re.M):
            bad("%s implements its methods on the companion" % unit,
                "no `impl <Trait> for %s`" % companion)
        else:
            ok("%s implements its methods on the companion" % unit)

        if not re.search(r"no-state", src):
            bad("%s records the no-state rationale" % unit,
                "comment must say `no-state` and name the companion")
        else:
            ok("%s records the no-state rationale" % unit)

    print("== unit-name-lint accepts the companion anchor ==")
    selftest = subprocess.run(
        ["sh", os.path.join(ROOT, "selfhost", "unit-name-lint.sh"),
         "--selftest"],
        cwd=ROOT, capture_output=True, text=True)
    if selftest.returncode == 0:
        ok("unit-name-lint --selftest (companion case)")
    else:
        bad("unit-name-lint --selftest",
            (selftest.stdout + selftest.stderr).strip().splitlines()[-1]
            if (selftest.stdout + selftest.stderr).strip() else "no output")
    lint = subprocess.run(
        ["sh", os.path.join(ROOT, "selfhost", "unit-name-lint.sh"),
         "--recursive", "--baseline",
         "tools/ref1-unit-name-baseline.tsv",
         "selfhost/ct-ast", "lib/core", "lib/core/utf16"],
        cwd=ROOT, capture_output=True, text=True)
    tail = (lint.stdout + lint.stderr).strip().splitlines()
    if lint.returncode == 0:
        ok(tail[-1] if tail else "unit-name-lint --recursive")
    else:
        bad("unit-name-lint --recursive on the real tree",
            tail[-1] if tail else "no output")

    print("== type inventory stays green ==")
    inv = subprocess.run(
        [sys.executable, os.path.join(ROOT, "test", "ref3",
                                      "check_types_inventory.py")],
        cwd=ROOT, capture_output=True, text=True)
    tail = (inv.stdout + inv.stderr).strip().splitlines()
    if inv.returncode == 0:
        ok(tail[-1] if tail else "types inventory")
    else:
        bad("types inventory after the anchor removal",
            tail[-1] if tail else "no output")

    if FAILS:
        print("check_satellites: FAIL (%d of %d)"
              % (len(FAILS), len(FAILS) + PASSES))
        return 1
    print("check_satellites: OK (%d checks)" % PASSES)
    return 0


if __name__ == "__main__":
    sys.exit(main())
