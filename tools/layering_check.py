#!/usr/bin/env python3
"""layering_check.py - REF-1 module-direction ratchet.

The 14-module migration replaced the stage directories (`frontend/`,
`backend/`, `runtime/`, `tool/`) with module directories.  The direction
ledger survives as a forbidden-edge table: a lower layer may not import the
orchestration, and a checkpoint layer may not import the emitter/IR it feeds.

The table is deliberately a subset of the module map's target dependencies
(design/2026-12-04-selfhost-module-map.md §3).  It is a ratchet: removing an
entry needs an ADR; adding a dependency inside the allowed set stays the
business of `module.toml` and `module_check --check`.

Reverse imports that still exist are not silently tolerated: every one must be
listed in `tools/ref1-revdep-whitelist.tsv` with a reason and its removal
slice.  A new reverse import is red, and a whitelist row whose import is gone
is red too, so the list can only shrink by deleting its row.  The whitelist is
data, not a comment: `grammar -> semantics` (the parse-time memory/type-checker
seam) is the only edge that uses it today (D-051).

Usage:
    python3 tools/layering_check.py --check [--root R]
    python3 tools/layering_check.py --reverse-deps [--root R]
    python3 tools/layering_check.py --selftest
"""

import argparse
import os
import re
import sys
import tempfile

CT_AST = os.path.join("selfhost", "ct-ast")
TARGETS = ["source", "lex", "ast", "grammar", "symbols", "semantics",
           "tir", "lir", "emit", "program", "build", "diag", "pkg", "cli",
           "lint"]
IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_:]+)")
WHITELIST = os.path.join("tools", "ref1-revdep-whitelist.tsv")

# module -> modules it must not import.  The reverse edges are the ones the
# refactor exists to remove; `cli` is the composition root and may import all.
FORBIDDEN = {
    "source": set(TARGETS) - {"source"},
    "lex": set(TARGETS) - {"source", "lex"},
    "ast": set(TARGETS) - {"source", "ast"},
    "symbols": set(TARGETS) - {"source", "symbols"},
    "diag": set(TARGETS) - {"source", "diag"},
    "program": set(TARGETS) - {"source", "program"},
    "semantics": {"tir", "lir", "emit", "build", "cli", "pkg"},
    # The parse-time memory / type-checker seam is a reverse edge too; the
    # imports are pinned in ref1-revdep-whitelist.tsv, not excused here.
    "grammar": {"tir", "lir", "emit", "build", "cli", "pkg", "semantics"},
    "tir": {"lir", "emit", "build", "cli", "pkg"},
    "lir": {"emit", "build", "cli", "pkg"},
    "emit": {"build", "cli", "pkg"},
    "build": {"cli", "pkg"},
    "pkg": {"grammar", "semantics", "tir", "lir", "emit", "program",
            "build", "cli"},
    "lint": {"tir", "lir", "emit", "program", "build", "symbols",
             "semantics", "cli", "pkg"},
    "cli": set(),
}


def scan(root):
    base = os.path.join(root, CT_AST)
    units = []
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        rel_dir = os.path.relpath(dirpath, base).replace(os.sep, "/")
        if rel_dir == ".":
            module = "cli"  # main.ct is the cli entry
        else:
            module = rel_dir.split("/")[0]
        for name in sorted(filenames):
            if not name.endswith(".ct"):
                continue
            rel = os.path.relpath(os.path.join(dirpath, name), base)
            with open(os.path.join(dirpath, name), encoding="utf-8",
                      errors="replace") as fh:
                text = fh.read()
            imports = [m.group(1) for m in
                       (IMPORT_RE.match(line) for line in text.splitlines())
                       if m]
            units.append((rel.replace(os.sep, "/"), module, imports))
    return units


def load_whitelist(root):
    """Return (rows, errors); a row is (unit, import, reason, remove_by)."""
    path = os.path.join(root, WHITELIST)
    rows = []
    errors = []
    if not os.path.isfile(path):
        return rows, errors
    with open(path, encoding="utf-8") as fh:
        for lineno, raw in enumerate(fh, 1):
            line = raw.rstrip("\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cols = line.split("\t")
            if len(cols) < 4:
                errors.append("%s:%d: a whitelist row needs "
                              "unit<TAB>import<TAB>reason<TAB>remove-by"
                              % (WHITELIST, lineno))
                continue
            unit, imp, reason, remove_by = (c.strip() for c in cols[:4])
            if not unit or not imp or not reason or not remove_by:
                errors.append("%s:%d: empty whitelist column"
                              % (WHITELIST, lineno))
                continue
            rows.append((unit, imp, reason, remove_by))
    return rows, errors


def check(root):
    """Return (errors, pinned).  `pinned` is the whitelisted reverse imports."""
    rows, whitelist_errors = load_whitelist(root)
    errors = list(whitelist_errors)
    allowed = {(unit, imp) for unit, imp, _, _ in rows}
    seen_rows = set()
    for unit, imp, _, _ in rows:
        if (unit, imp) in seen_rows:
            errors.append("%s: duplicate row for %s %s"
                          % (WHITELIST, unit, imp))
        seen_rows.add((unit, imp))

    pinned = []
    actual_forbidden = set()
    for rel, module, imports in scan(root):
        if module not in TARGETS:
            continue
        for imp in imports:
            target = imp.split("::", 1)[0]
            if target == module:
                continue
            if target not in FORBIDDEN.get(module, set()):
                continue
            key = (rel, imp)
            actual_forbidden.add(key)
            if key in allowed:
                pinned.append(key)
            else:
                errors.append("%s: %s may not import %s (%s); list it in %s "
                              "or remove the edge"
                              % (rel, module, imp, target, WHITELIST))
    for unit, imp, _, _ in rows:
        if (unit, imp) not in actual_forbidden:
            errors.append("%s: whitelist row for %s %s is stale (the import "
                          "is gone; delete the row)"
                          % (WHITELIST, unit, imp))
    return errors, pinned


def write_tree(root, units):
    base = os.path.join(root, CT_AST)
    for module, files in units.items():
        d = os.path.join(base, module)
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "module.toml"), "w", encoding="utf-8") as fh:
            fh.write('module = "%s"\nowns = [%s]\n'
                     % (module, ", ".join('"%s"' % n for n in files)))
        for name, body in files.items():
            with open(os.path.join(d, name), "w", encoding="utf-8") as fh:
                fh.write("namespace %s;\n%s" % (module, body))


def write_whitelist(root, rows):
    d = os.path.join(root, "tools")
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(root, WHITELIST), "w", encoding="utf-8") as fh:
        for unit, imp in rows:
            fh.write("%s\t%s\tfixture row\tR6-revdep\n" % (unit, imp))


def selftest():
    fails = []
    # (name, units, whitelist rows, want_green)
    cases = [
        ("clean tree", {"emit": {"E.h.ct": ""},
                        "lir": {"L.h.ct": "import tir::T;\n"}}, [], True),
        ("emit -> build is forbidden",
         {"emit": {"E.h.ct": "import build::M;\n"}}, [], False),
        ("semantics -> lir is forbidden",
         {"semantics": {"S.h.ct": "import lir::L;\n"}}, [], False),
        # A seam is not an exemption: the edge is red until its row exists.
        ("grammar -> semantics is a forbidden edge",
         {"grammar": {"P.h.ct": "import semantics::Memory;\n"}}, [], False),
        ("grammar -> semantics whitelisted",
         {"grammar": {"P.h.ct": "import semantics::Memory;\n"}},
         [("grammar/P.h.ct", "semantics::Memory")], True),
        ("a different grammar unit still needs its own row",
         {"grammar": {"P.h.ct": "import semantics::Memory;\n",
                      "Q.h.ct": "import semantics::TypeCheck;\n"}},
         [("grammar/P.h.ct", "semantics::Memory")], False),
        ("a stale whitelist row is red",
         {"grammar": {"P.h.ct": "import semantics::Memory;\n"}},
         [("grammar/P.h.ct", "semantics::TypeChk")], False),
        ("cli may import build",
         {"cli": {"D.h.ct": "import build::M;\n"}}, [], True),
    ]
    for name, units, whitelist, want_green in cases:
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, units)
            write_whitelist(root, whitelist)
            errors, _pinned = check(root)
            if want_green and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            elif not want_green and not errors:
                fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("layering: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("layering: selftest ok (forbidden reverse edges, whitelist "
          "red/green/stale, cli root)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--reverse-deps", action="store_true",
                    help="legacy alias: the forbidden-edge check")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check and not args.reverse_deps:
        ap.print_usage(sys.stderr)
        return 2
    errors, pinned = check(args.root)
    units = scan(args.root)
    print("layering: %d unit(s), %d module(s), %d forbidden edge(s), "
          "%d whitelisted edge(s)"
          % (len(units), len({u[1] for u in units}), len(errors), len(pinned)))
    for e in errors:
        print("layering: FAIL: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
