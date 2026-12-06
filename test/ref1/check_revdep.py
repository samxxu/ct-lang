#!/usr/bin/env python3
"""check_revdep.py - grammar -> semantics reverse imports are explicit (R6-revdep).

D-049 §4 recorded `grammar -> semantics` as debt: the parser drives the memory
and type-checker session objects while it parses, so the edge is real and
cannot be removed by renaming an import.  This fixture turns the debt into a
checked whitelist instead of an invisible one:

  * every `import semantics::*` line in `selfhost/ct-ast/grammar/**` must
    appear, unit by unit, in `tools/ref1-revdep-whitelist.tsv`;
  * a whitelist row whose import no longer exists is red too - the list may
    only shrink by deleting the row in the same change;
  * the whitelist file is data, not prose: each row states why the unit needs
    the semantics type and which slice removes it.

The tool is deliberately separate from `module_check.py`: a module.toml `deps`
entry is a permission, while this fixture judges the direction of a *live*
import.  `tools/layering_check.py --reverse-deps` is the matching gate.

Usage:
    python3 test/ref1/check_revdep.py [--root R] [--expect N] [--list]

Exit: 0 every observed reverse import is whitelisted and no row is stale;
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
                rows.append(("%s/%s" % (GRAMMAR.replace(os.sep, "/"), name),
                             name, imp, lineno))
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


def run(root, expect, show_list):
    observed = scan(root)
    whitelist = load_whitelist(root)
    errors = []

    # A duplicate whitelist row is ambiguous: one deletion would silently drop
    # the other's claim, so reject it before comparing sets.
    seen = {}
    for unit, imp, _ in whitelist:
        key = (unit, imp)
        if key in seen:
            errors.append("duplicate whitelist row: %s %s" % (unit, imp))
        seen[key] = True

    allowed = {(unit, imp) for unit, imp, _ in whitelist}
    actual = {(unit, imp) for _, unit, imp, _ in observed}

    for rel, unit, imp, lineno in observed:
        if (unit, imp) not in allowed:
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
             sum(1 for row in observed if (row[1], row[2]) not in allowed),
             sum(1 for unit, imp, _ in whitelist if (unit, imp) not in actual)))

    # D-049 §4 counted the five session types (55 at the W6f baseline); the
    # sink of `TraitSlot` in W6g is a sixth, already-sanctioned unit.  The
    # pinned number is the D-049 five-type subtotal so it stays comparable.
    if expect is not None and n_five != expect:
        errors.append("observed %d five-type reverse import(s), expected %d"
                      % (n_five, expect))

    if show_list:
        for rel, unit, imp, lineno in observed:
            mark = "ok " if (unit, imp) in allowed else "NEW"
            print("  %s %s:%d %s" % (mark, rel, lineno, imp))

    for err in errors:
        print("%s: FAIL: %s" % (TOOL, err), file=sys.stderr)
    return 1 if errors else 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--expect", type=int)
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args(argv)
    return run(args.root, args.expect, args.list)


if __name__ == "__main__":
    sys.exit(main())
