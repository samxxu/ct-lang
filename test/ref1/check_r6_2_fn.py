#!/usr/bin/env python3
"""check_r6_2_fn.py - R6-2 build/Module function-cap fixture (W6 cap 250).

R6-2 (roadmap §3 W6) turns `build` into an orchestration layer. The two
remaining giants in `build/Module.h.ct` are the ones this fixture pins:

  * `load_unit`  (448 lines) - one unit's registration, shim detection,
    recursive import load, dependency export and parse;
  * `br_options` (367 lines) - one `ct build` invocation's option grammar.

The W6 ceiling is 250 lines (roadmap §2.2). The split's extracted pieces keep
a task prefix, so a "split" that leaves a 400-line helper under a new name is
still red: `mod_lu_*` for `load_unit` and `br_opt_*` for `br_options`.

`build_main` is checked too: it must stay an orchestrator (<=250 lines) that
dispatches to the `br_*` stages rather than growing a second option parser.

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import json
import os
import re
import subprocess
import sys

CAP = 250
TARGETS = {
    "load_unit": ("build/Module.h.ct", "mod_lu_"),
    "module_br_options": ("build/Module.h.ct", "br_opt_"),
    # W6 DoD function cap: the emitter's impl-row writer (532 lines at W6).
    "emit_impls": ("backend/emit/EmitDecl.h.ct", "emit_impls_"),
}
ORCHESTRATOR = "build_main"
ORCH_PATH = "build/Module.h.ct"


def body_of(path, name):
    """Return the source lines of `name`'s definition (best effort)."""
    text = open(path, encoding="utf-8", errors="replace").read()
    m = re.search(
        r"^\s*(?:pub\s+)?(?:static\s+)?(?:int|void|char\s*\*)\s+%s\s*\([^;]*\)\s*\{"
        % re.escape(name), text, re.M)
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
    p = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max",
                        str(CAP), "--json"], cwd=root,
                       capture_output=True, text=True)
    try:
        items = json.loads(p.stdout)["items"]
    except (ValueError, KeyError):
        print("check_r6_2_fn: fn_size did not return JSON: %s"
              % (p.stderr.strip()[:200]), file=sys.stderr)
        return 1

    fails = []
    for name, (path, prefix) in sorted(TARGETS.items()):
        rows = [i for i in items if i["name"] == name]
        if not rows:
            fails.append("%s is not measured" % name)
        else:
            row = rows[0]
            if row["file"] != path:
                fails.append("%s moved to %s (expected %s)"
                             % (name, row["file"], path))
            if row["lines"] > CAP:
                fails.append("%s is %d lines (cap %d)"
                             % (name, row["lines"], CAP))
        helps = [i for i in items
                 if i["file"] == path and i["name"].startswith(prefix)]
        if not helps:
            fails.append("%s split helper prefix %r is not present"
                         % (name, prefix))
        for i in helps:
            if i["lines"] > CAP:
                fails.append("helper %s is %d lines (cap %d)"
                             % (i["name"], i["lines"], CAP))

    orch = [i for i in items
            if i["name"] == ORCHESTRATOR and i["file"] == ORCH_PATH]
    if not orch:
        fails.append("%s is not measured at %s" % (ORCHESTRATOR, ORCH_PATH))
    elif orch[0]["lines"] > CAP:
        fails.append("%s is %d lines (cap %d)"
                     % (ORCHESTRATOR, orch[0]["lines"], CAP))
    else:
        src = os.path.join(root, "selfhost", "ct-ast", ORCH_PATH)
        body = body_of(src, ORCHESTRATOR) or ""
        stages = set(re.findall(r"\b(?:module_)?(br_[a-z0-9_]+)\s*\(", body))
        if len(stages) < 5:
            fails.append("%s dispatches to %d br_* stage(s); expected >=5"
                         % (ORCHESTRATOR, len(stages)))

    if fails:
        for f in fails:
            print("check_r6_2_fn: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
