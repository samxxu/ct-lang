#!/usr/bin/env python3
"""check_r6_4a.py - R6-4a single return-place decision fixture (D-047 §3.1).

D-047 §3.1 target A: one decision table in `semantics` plus two representation
adapters that only classify. The fixture pins the mechanical part of A1/A4:

  * `semantics/OwnershipPlanner.type.ct` declares `pub enum OwnPlaceKind` and
    exactly one `own_ret_place_decide` definition, and the decision table names
    every category arm;
  * the AST adapter `sb_ret_place_unsafe` and the LIR adapter
    `lw_ret_unsafe_place` both route through the shared decision; neither
    contains a literal `return 0;` / `return 1;`, so no decision arm can live
    there;
  * `own_decide(` keeps exactly one definition and one consumption site (A4);
  * every participating function is at most 250 lines (W6 cap).

A2/A3 (same decision on both representations, behaviour unchanged) are covered
by the LIR seam and goldens in the W6 DoD run; A5 is the mutation probe in
`test/ref1/r6_4a_mutation.sh`.

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import json
import os
import re
import subprocess
import sys

CAP = 250
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
CT = os.path.join(ROOT, "selfhost", "ct-ast")
SEM = os.path.join(CT, "semantics", "OwnershipPlanner.type.ct")
LIR = os.path.join(CT, "lir", "LowerTypes.type.ct")

ARMS = ["OWN_PK_OTHER", "OWN_PK_CAST", "OWN_PK_TERN", "OWN_PK_COMMA",
        "OWN_PK_NAME_MOVE", "OWN_PK_NAME_UNTRACKED", "OWN_PK_NAME_UNSAFE",
        "OWN_PK_PLACE"]


def body_of(path, name):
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
    fails = []
    sem_text = open(SEM, encoding="utf-8", errors="replace").read()
    lir_text = open(LIR, encoding="utf-8", errors="replace").read()

    if "pub enum OwnPlaceKind" not in sem_text:
        fails.append("semantics has no `pub enum OwnPlaceKind`")
    decide = body_of(SEM, "own_ret_place_decide")
    if decide is None:
        fails.append("semantics has no `own_ret_place_decide` definition")
    else:
        for arm in ARMS:
            if arm not in decide:
                fails.append("decision table is missing the %s arm" % arm)

    adapters = {
        "AST sb_ret_place_unsafe": (SEM, "sb_ret_place_unsafe", "own_ret_place_decide"),
        "LIR lw_ret_unsafe_place": (LIR, "lw_ret_unsafe_place", "own_ret_place_decide"),
    }
    for label, (path, name, needle) in adapters.items():
        body = body_of(path, name)
        if body is None:
            fails.append("%s is not defined in %s" % (name, os.path.basename(path)))
            continue
        if needle not in body:
            fails.append("%s does not route through %s" % (name, needle))
        for lit in ("return 0;", "return 1;"):
            if lit in body:
                fails.append("%s still contains a literal `%s` decision"
                             % (name, lit))

    # A4: exactly one definition and one call site.
    hits = []
    for dirpath, _dirs, names in os.walk(CT):
        for name in names:
            if not name.endswith(".ct"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, CT)
            for line in open(path, encoding="utf-8", errors="replace"):
                if "own_decide(" not in line:
                    continue
                t = line.strip()
                if t.startswith("pub int own_decide") and t.endswith(";"):
                    continue      # forward declaration
                hits.append((rel, t))
    if len(hits) != 2:
        fails.append("own_decide( has %d occurrence(s); expected 1 definition + "
                     "1 consumption (A4)" % len(hits))

    # Cap every participating function.
    p = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max",
                        str(CAP), "--json"], cwd=ROOT,
                       capture_output=True, text=True)
    try:
        items = json.loads(p.stdout)["items"]
    except (ValueError, KeyError):
        fails.append("fn_size did not return JSON")
        items = []
    for name in ("own_ret_place_decide", "sb_ret_place_unsafe",
                 "lw_ret_unsafe_place"):
        rows = [i for i in items if i["name"] == name]
        if not rows:
            continue
        if rows[0]["lines"] > CAP:
            fails.append("%s is %d lines (cap %d)"
                         % (name, rows[0]["lines"], CAP))

    # The enum and the decision are module exports, so the adapters can reach them.
    toml = open(os.path.join(CT, "semantics", "module.toml"),
                encoding="utf-8", errors="replace").read()
    # REF-3c O7.2: the decision is a `ct_OwnClass` static method; the export
    # face is the type (its methods reach the adapters), not a bare function.
    for key in ("OwnPlaceKind", "ct_OwnClass"):
        if key not in toml:
            fails.append("semantics/module.toml does not export %s" % key)

    if fails:
        for f in fails:
            print("check_r6_4a: FAIL: %s" % f, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
