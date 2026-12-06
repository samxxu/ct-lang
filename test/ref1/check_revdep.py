#!/usr/bin/env python3
"""check_revdep.py - grammar -> semantics reverse imports are zero (R6-revdep).

D-049 §4 recorded `grammar -> semantics` as debt: the parser used to drive the
memory and type-checker session objects while it parsed, so the edge was real
and could not be removed by renaming an import.  R6-revdep-2 inverts that seam:
the unit path is pure data and the remaining parse-time session calls go through
a function-pointer entry owned by `grammar` and bound by `semantics`, so the
compile-time import direction is gone.

The W7 whitelist was the transitional ledger for the 31 imports; it may only
shrink and must end empty.  This fixture therefore:

  * counts every `import semantics::*` line in `selfhost/ct-ast/grammar/**`;
  * requires `--expect 0` (R6-revdep-2's acceptance value);
  * rejects any whitelist row at all (`--no-whitelist`): an exception list is
    not the deliverable, a zero-edge tree is;
  * still rejects a row whose import no longer exists, so the list cannot rot.

The tool is deliberately separate from `module_check.py`: a module.toml `deps`
entry is a permission, while this fixture judges the direction of a *live*
import.  `tools/layering_check.py --reverse-deps` is the matching gate.

Usage:
    python3 test/ref1/check_revdep.py [--root R] [--expect N] [--list]
                                     [--no-whitelist]

Exit: 0 zero observed imports (or every one whitelisted when the flag is off);
      1 otherwise; 2 usage/IO.
"""

import argparse
import os
import sys

TOOL = "check_revdep"
GRAMMAR = os.path.join("selfhost", "ct-ast", "grammar")
WHITELIST = os.path.join("tools", "ref1-revdep-whitelist.tsv")
FIVE = ("Memory", "TypeCheck", "TypeChk", "TypeInfer", "TypeInitRewrite")


def scan(root):
    """Return sorted [(unit_rel, unit, import)] for every semantics import."""
    base = os.path.join(root, GRAMMAR)
    rows = []
    if not os.path.isdir(base):
        raise SystemExit("%s: missing %s" % (TOOL, base))
    for name in sorted(os.listdir(base)):
        if not name.endswith(".ct"):
            continue
        path = os.path.join(base, name)
        with open(path, encoding="utf-8", errors="replace") as fh:
            for lineno, line in enumerate(fh, 1):
                s = line.strip()
                if not s.startswith("import semantics::"):
                    continue
                imp = s[len("import "):].rstrip(";").strip()
                rows.append(("grammar/%s" % name, name, imp, lineno))
    return rows


def load_whitelist(root):
    """Return {(unit_name, import)} from the TSV; unit names are basenames."""
    path = os.path.join(root, WHITELIST)
    rows = []
    if not os.path.isfile(path):
        return rows
    with open(path, encoding="utf-8") as fh:
        for lineno, raw in enumerate(fh, 1):
            line = raw.rstrip("\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cols = line.split("\t")
            if len(cols) < 3:
                raise SystemExit("%s:%d: a whitelist row needs "
                                 "unit<TAB>import<TAB>reason" % (path, lineno))
            unit, imp = cols[0].strip(), cols[1].strip()
            if not unit or not imp.startswith("semantics::"):
                raise SystemExit("%s:%d: malformed whitelist row" % (path, lineno))
            rows.append((unit, imp, "\t".join(cols[2:]).strip()))
    return rows


def run(root, expect, show_list, no_whitelist=False):
    observed = scan(root)
    whitelist = load_whitelist(root)
    errors = []

    if no_whitelist and whitelist:
        errors.append("%d whitelist row(s) still present; the list must be "
                      "empty (no reverse import is sanctioned)" % len(whitelist))

    # A duplicate whitelist row is ambiguous: one deletion would silently drop
    # the other's claim, so reject it before comparing sets.
    seen = {}
    for unit, imp, _ in whitelist:
        key = (unit, imp)
        if key in seen:
            errors.append("duplicate whitelist row: %s %s" % (unit, imp))
        seen[key] = True

    allowed = {(unit, imp) for unit, imp, _ in whitelist}
    actual = {(rel, imp) for rel, _, imp, _ in observed}

    for rel, unit, imp, lineno in observed:
        if (rel, imp) not in allowed:
            errors.append("%s:%d: %s imports %s (not in %s)"
                          % (rel, lineno, unit, imp, WHITELIST))
    for unit, imp, _ in whitelist:
        if (unit, imp) not in actual:
            errors.append("%s: whitelist row for %s %s is stale"
                          % (WHITELIST, unit, imp))

    n_five = sum(1 for row in observed if row[2].split("::", 1)[1] in FIVE)
    print("%s: %d reverse import(s) observed (%d in the five D-049 units), "
          "%d whitelisted, %d unlisted, %d stale"
          % (TOOL, len(observed), n_five, len(allowed),
             sum(1 for row in observed if (row[0], row[2]) not in allowed),
             sum(1 for unit, imp, _ in whitelist if (unit, imp) not in actual)))

    # D-049 §4 counted the five session types (55 at the W6f baseline); the
    # sink of `TraitSlot` in W6g is a sixth, already-sanctioned unit.  The
    # pinned number is the D-049 five-type subtotal so it stays comparable.
    if expect is not None and n_five != expect:
        errors.append("observed %d five-type reverse import(s), expected %d"
                      % (n_five, expect))

    if show_list:
        for rel, unit, imp, lineno in observed:
            mark = "ok " if (rel, imp) in allowed else "NEW"
            print("  %s %s:%d %s" % (mark, rel, lineno, imp))

    for err in errors:
        print("%s: FAIL: %s" % (TOOL, err), file=sys.stderr)
    return 1 if errors else 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--expect", type=int)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--no-whitelist", action="store_true")
    args = ap.parse_args(argv)
    return run(args.root, args.expect, args.list, args.no_whitelist)


if __name__ == "__main__":
    sys.exit(main())
