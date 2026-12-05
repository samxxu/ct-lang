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

Usage:
    python3 tools/layering_check.py --check [--root R]
    python3 tools/layering_check.py --selftest
"""

import argparse
import os
import re
import sys
import tempfile

CT_AST = os.path.join("selfhost", "ct-ast")
TARGETS = ["source", "lex", "ast", "grammar", "symbols", "semantics",
           "tir", "lir", "emit", "program", "build", "diag", "pkg", "cli"]
IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_:]+)")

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
    "grammar": {"tir", "lir", "emit", "build", "cli", "pkg"},
    "tir": {"lir", "emit", "build", "cli", "pkg"},
    "lir": {"emit", "build", "cli", "pkg"},
    "emit": {"build", "cli", "pkg"},
    "build": {"cli", "pkg"},
    "pkg": {"grammar", "semantics", "tir", "lir", "emit", "program",
            "build", "cli"},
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


def check(root):
    errors = []
    for rel, module, imports in scan(root):
        if module not in TARGETS:
            continue
        for imp in imports:
            target = imp.split("::", 1)[0]
            if target == module:
                continue
            if target in FORBIDDEN.get(module, set()):
                errors.append("%s: %s may not import %s (%s)"
                              % (rel, module, imp, target))
    return errors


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


def selftest():
    fails = []
    cases = [
        ("clean tree", {"emit": {"E.h.ct": ""},
                        "lir": {"L.h.ct": "import tir::T;\n"}}, True),
        ("emit -> build is forbidden",
         {"emit": {"E.h.ct": "import build::M;\n"}}, False),
        ("semantics -> lir is forbidden",
         {"semantics": {"S.h.ct": "import lir::L;\n"}}, False),
        ("grammar -> semantics is a seam",
         {"grammar": {"P.h.ct": "import semantics::Memory;\n"}}, True),
        ("cli may import build",
         {"cli": {"D.h.ct": "import build::M;\n"}}, True),
    ]
    for name, units, want_green in cases:
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, units)
            errors = check(root)
            if want_green and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            elif not want_green and not errors:
                fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("layering: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("layering: selftest ok (forbidden reverse edges, semantics seam, "
          "cli root)")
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
    errors = check(args.root)
    units = scan(args.root)
    print("layering: %d unit(s), %d module(s), %d forbidden edge(s)"
          % (len(units), len({u[1] for u in units}), len(errors)))
    for e in errors:
        print("layering: FAIL: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
