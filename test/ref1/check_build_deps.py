#!/usr/bin/env python3
"""check_build_deps.py - R6-2c S6: the build slice is exactly four modules.

S5 moved every symbols/ast/source/diag use out of `build/Module` but kept
`build/module.toml` at 11 deps: the remaining build units still imported
source/grammar/lex/symbols/ast/diag.  S6 finishes the cut:

  * `Cache` / `CcCommand` / `AmalgamWriter` / `ModuleBoundary` reach the
    `source` helpers through `program/BuildApi.h.ct` instead;
  * `ParseBoundary` moves to `semantics/ParseBoundary.h.ct` (semantics owns
    the grammar/source deps) and Module calls it through the semantics dep;
  * `build/module.toml` deps become exactly `program semantics emit lir`.

This fixture rejects the "delete the deps line" fake: every build unit must
import only those four modules (same-module imports excepted), and the moved
units must exist in their new owner.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
CT = os.path.join(ROOT, "selfhost", "ct-ast")
BUILD = os.path.join(CT, "build")
BUILD_TOML = os.path.join(BUILD, "module.toml")
SEMANTICS_TOML = os.path.join(CT, "semantics", "module.toml")
MODULE = os.path.join(BUILD, "Module.h.ct")

TARGET_DEPS = ["emit", "lir", "program", "semantics"]
ALLOWED = {"build"} | set(TARGET_DEPS)
IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_]+)::", re.M)

# The four units whose source use moved to program/BuildApi.
API_UNITS = ["Cache.type.ct", "CcCommand.type.ct", "AmalgamWriter.h.ct",
             "ModuleBoundary.type.ct"]
# The unit that changes owner.
MOVED = "ParseBoundary.h.ct"


def read(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read()


def main():
    fails = []

    if not os.path.isfile(BUILD_TOML):
        print("check_build_deps: FAIL: build/module.toml is missing",
              file=sys.stderr)
        return 1
    toml = read(BUILD_TOML)
    m = re.search(r"^deps\s*=\s*\[(.*?)\]", toml, re.M | re.S)
    if not m:
        fails.append("build/module.toml has no deps array")
        deps = []
    else:
        deps = re.findall(r'"([^"]+)"', m.group(1))
        if sorted(deps) != TARGET_DEPS:
            fails.append("build deps are %s, want %s"
                         % (sorted(deps), TARGET_DEPS))

    for name in sorted(os.listdir(BUILD)):
        if not name.endswith(".h.ct"):
            continue
        path = os.path.join(BUILD, name)
        text = read(path)
        for imp in IMPORT_RE.findall(text):
            if imp not in ALLOWED:
                fails.append("build/%s imports %s (not in the four deps)"
                             % (name, imp))
        if name in API_UNITS and re.search(r"^\s*import\s+source::", text,
                                           re.M):
            fails.append("build/%s still imports source::" % name)
        if re.search(r"\bsource::", text):
            fails.append("build/%s still names source::" % name)

    if os.path.isfile(os.path.join(BUILD, MOVED)):
        fails.append("build/%s still exists (owner moved to semantics)" % MOVED)
    moved_path = os.path.join(CT, "semantics", MOVED)
    if not os.path.isfile(moved_path):
        fails.append("semantics/%s is missing" % MOVED)
    else:
        moved = read(moved_path)
        if not re.search(r"^\s*namespace\s+semantics\s*;", moved, re.M):
            fails.append("semantics/%s is not in namespace semantics" % MOVED)
        if re.search(r"^\s*import\s+build::", moved, re.M):
            fails.append("semantics/%s depends on build" % MOVED)
    if os.path.isfile(SEMANTICS_TOML):
        st = read(SEMANTICS_TOML)
        if not re.search(r'"%s"' % re.escape(MOVED), st):
            fails.append("semantics/module.toml does not own %s" % MOVED)
    else:
        fails.append("semantics/module.toml is missing")

    if os.path.isfile(MODULE):
        module = read(MODULE)
        if re.search(r"^\s*import\s+build::ParseBoundary", module, re.M):
            fails.append("Module still imports build::ParseBoundary")
        if not re.search(r"^\s*import\s+semantics::ParseBoundary", module, re.M):
            fails.append("Module does not import semantics::ParseBoundary")
    else:
        fails.append("build/Module.h.ct is missing")

    if fails:
        for f in fails:
            print("check_build_deps: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_build_deps: build deps are exactly program/semantics/emit/lir; "
          "every build unit imports only those; ParseBoundary lives in semantics")
    return 0


if __name__ == "__main__":
    sys.exit(main())
