#!/usr/bin/env python3
"""layering_check.py - SH-128 FR-12 import-direction ratchet.

The compiler tree is split into `runtime` / `tool` (shared), `frontend` and
`backend`.  The direction ledger is documented in
`docs/design/sh128-layering.md`; this tool is the mechanical half of it and
fails on:

  1. a `frontend/parse` unit importing any back-end unit other than
     `backend::mem::Memory` (the parser reaches the AutoDrop pass);
  2. more `frontend/parse` units importing `backend::mem::Memory` than
     `PARSE_MEMORY_BUDGET` -- the ratchet may only go down;
  3. any other `frontend -> backend` import that is neither one of the two
     known seams (`build/Module.h.ct`, `ModuleBoundary.h.ct`) nor
     carries an explicit `SH-128` marker on the import line or the line above
     (a new exception must be visible in review and entered in the ledger);
  4. more `backend -> frontend` import lines than `BACKEND_FRONTEND_BUDGET`;
  5. a `backend -> frontend::parse` import that is not one of the parsed-AST
     seams (`Expr`, `ExprTypeText`).

The script prints the measured counts, so the ledger and the tree can be
compared without re-deriving them.

Usage:
    python3 tools/layering_check.py --check [--root R]
    python3 tools/layering_check.py --selftest
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

CT_AST = os.path.join("selfhost", "ct-ast")
PARSE_DIR = os.path.join("frontend", "parse")
FRONTEND_DIR = "frontend"
BACKEND_DIR = "backend"

# SH-128: measured on the baseline (1702d54e): 28 parse units imported Memory
# (the review's "32" was stale).  The slice removes the two dead imports
# (`ExprTry`, `ExprTypeText`), so 26 is the new ceiling and stays a ratchet:
# lowering it is expected, raising it needs an explicit SH-128 exception.
PARSE_MEMORY_BUDGET = 26
# R3-4: `Memory` moved into the `semantics` slice, so the AutoDrop seam is
# `semantics::Memory`.  The parser may reach that symbol and no other
# semantics unit; the budget above still counts the units that do.
MEMORY_SEAM = "semantics::Memory"
# R3-4 second slice: the type/assignment judgement surface moved behind
# `semantics::TypeChk` (`ct_ChkPos` + the `chk_*` entries).  Two parse units
# import it (the host declaration and the bind); the budget is a ratchet.
TYPECHK_SEAM = "semantics::TypeChk"
PARSE_TYPECHK_BUDGET = 2
PARSE_SEMANTICS_SEAMS = (MEMORY_SEAM, TYPECHK_SEAM)
# SH-128: 178 backend->frontend import lines at the baseline; the slice does
# not add any, so the number is pinned until a later slice lowers it.
BACKEND_FRONTEND_BUDGET = 178

# The build driver seam: `frontend/module` names the back end it drives
# (emit / LIR / TIR / verify) and the Memory pass.  Each pair is one import
# line; a new one must be argued in the ledger, not slipped in.
FRONTEND_BACKEND_SEAMS = set()  # the build composition root moved out of frontend/ (R1-2)

# REF-1 R1-3: the reverse-dependency gate.  A lower layer must never import
# the build orchestration (`build`) nor the old stage directory; emit in
# particular reads the program model (`program`), never `build`.
REVERSE_FORBIDDEN = {
    "backend/emit/": ("frontend::module", "build::"),
    "backend/lir/": ("build::",),
    "frontend/parse/": ("build::",),
}

# The parsed-AST seam: the back end consumes the parser's node tables, not the
# parser itself.  Anything wider in `frontend::parse` is a layering change.
BACKEND_PARSE_SEAMS = {
    "frontend::parse::Expr",
    "frontend::parse::ExprTypeText",
}

IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_:]+)\s*(?:as\s+[A-Za-z0-9_]+)?\s*;")
EXCEPTION_MARK = "SH-128"


def read_imports(root):
    """Return [(relpath, lineno, module)] for every `.ct` under selfhost/ct-ast."""
    base = os.path.join(root, CT_AST)
    out = []
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith(".ct"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, os.path.join(root, CT_AST)).replace(os.sep, "/")
            with open(path, encoding="utf-8") as fh:
                lines = fh.readlines()
            for lineno, line in enumerate(lines, 1):
                m = IMPORT_RE.match(line)
                if not m:
                    continue
                marked = EXCEPTION_MARK in line
                if not marked and lineno > 1 and EXCEPTION_MARK in lines[lineno - 2]:
                    marked = True
                out.append((rel, lineno, m.group(1), marked))
    return out


def check(root):
    """Return (errors, stats).  Errors are user-facing strings."""
    imports = read_imports(root)
    errors = []
    parse_memory = []          # unmarked parse->Memory units
    parse_typechk = []         # unmarked parse->TypeChk units
    parse_memory_marked = []   # SH-128-marked parse->Memory units
    front_back = []            # every frontend->backend line
    back_front = []            # every backend->frontend line
    back_parse = []            # backend->frontend::parse lines

    for rel, lineno, module, marked in imports:
        where = "%s:%d" % (rel, lineno)
        if rel.startswith(PARSE_DIR + os.sep) and module.startswith("semantics::"):
            if module not in PARSE_SEMANTICS_SEAMS:
                if not marked:
                    errors.append(
                        "%s: parse unit imports '%s'; the parser may only "
                        "reach semantics::Memory / semantics::TypeChk (see "
                        "docs/design/sh128-layering.md)" % (where, module))
            elif marked:
                parse_memory_marked.append(rel)
            elif module == MEMORY_SEAM:
                parse_memory.append(rel)
            else:
                parse_typechk.append(rel)
        if rel.startswith(FRONTEND_DIR + os.sep) and module.startswith("backend::"):
            front_back.append((rel, module, marked))
            if rel.startswith(PARSE_DIR + os.sep):
                if module != "backend::mem::Memory":
                    if not marked:
                        errors.append(
                            "%s: parse unit imports '%s'; the parser may only "
                            "reach semantics::Memory (see "
                            "docs/design/sh128-layering.md)" % (where, module))
                elif marked:
                    parse_memory_marked.append(rel)
                else:
                    parse_memory.append(rel)
            elif (rel, module) not in FRONTEND_BACKEND_SEAMS and not marked:
                errors.append(
                    "%s: undocumented frontend->backend import '%s'; add it to "
                    "docs/design/sh128-layering.md and mark the line with a "
                    "'%s' comment" % (where, module, EXCEPTION_MARK))
        elif rel.startswith(BACKEND_DIR + os.sep) and module.startswith("frontend::"):
            back_front.append((rel, module))
            if module.startswith("frontend::parse::") and module not in BACKEND_PARSE_SEAMS:
                errors.append(
                    "%s: back end imports '%s'; only the parsed-AST seam "
                    "(%s) is allowed" % (where, module, ", ".join(sorted(BACKEND_PARSE_SEAMS))))

    units = sorted(set(parse_memory) | set(parse_typechk) | set(parse_memory_marked))
    unmarked_units = sorted(set(parse_memory))
    if len(unmarked_units) > PARSE_MEMORY_BUDGET:
        errors.append(
            "frontend/parse has %d units importing semantics::Memory "
            "(budget %d); remove a dead import or lower the dependency"
            % (len(unmarked_units), PARSE_MEMORY_BUDGET))
    typechk_units = sorted(set(parse_typechk))
    if len(typechk_units) > PARSE_TYPECHK_BUDGET:
        errors.append(
            "frontend/parse has %d units importing semantics::TypeChk "
            "(budget %d); remove a dead import or lower the dependency"
            % (len(typechk_units), PARSE_TYPECHK_BUDGET))
    if len(back_front) > BACKEND_FRONTEND_BUDGET:
        errors.append(
            "backend->frontend is %d import lines (budget %d); a back end "
            "must consume a shared/IR type instead"
            % (len(back_front), BACKEND_FRONTEND_BUDGET))

    stats = {
        "front_back": len(front_back),
        "parse_memory_units": len(unmarked_units),
        "parse_typechk_units": len(typechk_units),
        "parse_memory_marked": len(parse_memory_marked),
        "back_front": len(back_front),
        "back_parse": len(back_parse),
        "units": units,
    }
    return errors, stats


def reverse_dependencies(root):
    """Return (violations, count) for lower layers importing the build root."""
    imports = read_imports(root)
    bad = []
    count = 0
    for rel, lineno, module, _marked in imports:
        for prefix, banned in REVERSE_FORBIDDEN.items():
            if not rel.startswith(prefix):
                continue
            count += 1
            for b in banned:
                if module == b.rstrip(":") or module.startswith(b):
                    bad.append("%s:%d: %s imports '%s'; lower layers must not "
                               "reach the build orchestration"
                               % (rel, lineno, prefix.rstrip("/"), module))
                    break
    return bad, count


def report(root):
    errors, stats = check(root)
    print("layering: frontend->backend %d import line(s)" % stats["front_back"])
    print("layering: parse->Memory %d unit(s) (budget %d)"
          % (stats["parse_memory_units"], PARSE_MEMORY_BUDGET))
    print("layering: parse->TypeChk %d unit(s) (budget %d)"
          % (stats["parse_typechk_units"], PARSE_TYPECHK_BUDGET))
    if stats["parse_memory_marked"]:
        print("layering: parse->Memory %d marked exception(s)"
              % stats["parse_memory_marked"])
    print("layering: backend->frontend %d import line(s) (budget %d)"
          % (stats["back_front"], BACKEND_FRONTEND_BUDGET))
    for err in errors:
        print("layering: FAIL: %s" % err, file=sys.stderr)
    if errors:
        return 1
    print("layering: OK")
    return 0


def write_unit(root, rel, text):
    path = os.path.join(root, CT_AST, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def run_check(root):
    errors, _stats = check(root)
    return 1 if errors else 0


def selftest():
    """Four negative/positive cases on a throwaway tree."""
    tmp = tempfile.mkdtemp(prefix="layering-selftest.")
    failures = []
    try:
        # Case 1: a legitimate small tree (parse -> Memory, driver seam,
        # backend -> frontend data type) passes.
        for rel in ("frontend/parse/A.h.ct", "frontend/parse/B.h.ct"):
            write_unit(tmp, rel, "import semantics::Memory;\n")
        write_unit(tmp, "backend/emit/E.h.ct", "import frontend::sym::Symbols;\n")
        write_unit(tmp, "frontend/parse/T.h.ct", "import semantics::TypeChk;\n")
        if run_check(tmp) != 0:
            failures.append("the allowed layout was rejected")
        else:
            print("selftest: allowed layout passes")

        # Case 2: parse unit importing a back end other than Memory is red.
        write_unit(tmp, "frontend/parse/C.h.ct", "import backend::emit::Emitter;\n")
        if run_check(tmp) == 0:
            failures.append("a parse->backend::emit import was accepted")
        else:
            print("selftest: parse->backend::emit is rejected")
        os.remove(os.path.join(tmp, CT_AST, "frontend/parse/C.h.ct"))

        # Case 2b: parse -> a semantics unit that is not a declared seam is red.
        write_unit(tmp, "frontend/parse/S.h.ct", "import semantics::Other;\n")
        if run_check(tmp) == 0:
            failures.append("a parse->semantics::Other import was accepted")
        else:
            print("selftest: parse->semantics::Other is rejected")
        os.remove(os.path.join(tmp, CT_AST, "frontend/parse/S.h.ct"))

        # Case 3: the same import with an explicit SH-128 marker is accepted
        # (a documented exception, visible in review).
        write_unit(tmp, "frontend/parse/C.h.ct",
                   "// SH-128 exception: the parser reads one emitter query.\n"
                   "import backend::emit::Emitter;\n")
        if run_check(tmp) != 0:
            failures.append("a marked exception was rejected")
        else:
            print("selftest: marked exception passes")
        os.remove(os.path.join(tmp, CT_AST, "frontend/parse/C.h.ct"))

        # Case 3b: R1-3 reverse deps.  emit -> program is allowed;
        # emit -> frontend::module or build:: is red.
        write_unit(tmp, "backend/emit/E.h.ct", "import program::Unit;\n")
        bad, _ = reverse_dependencies(tmp)
        if bad:
            failures.append("emit -> program was rejected: %s" % bad[0])
        else:
            print("selftest: emit -> program passes")
        for banned in ("frontend::module::Unit", "build::Module"):
            write_unit(tmp, "backend/emit/E.h.ct", "import %s;\n" % banned)
            bad, _ = reverse_dependencies(tmp)
            if not bad:
                failures.append("emit -> %s was accepted" % banned)
            else:
                print("selftest: emit -> %s is rejected" % banned)
        write_unit(tmp, "backend/emit/E.h.ct", "import program::Unit;\n")

        # Case 4: one unit over the Memory budget is red (budget + 1).
        for i in range(PARSE_MEMORY_BUDGET + 1):
            write_unit(tmp, "frontend/parse/M%d.h.ct" % i,
                       "import semantics::Memory;\n")
        if run_check(tmp) == 0:
            failures.append("a Memory budget overflow was accepted")
        else:
            print("selftest: Memory budget overflow is rejected")
        for i in range(PARSE_MEMORY_BUDGET + 1):
            os.remove(os.path.join(tmp, CT_AST, "frontend/parse/M%d.h.ct" % i))

        # Case 5: one unit over the TypeChk budget is red (budget + 1).
        for i in range(PARSE_TYPECHK_BUDGET + 1):
            write_unit(tmp, "frontend/parse/T%d.h.ct" % i,
                       "import semantics::TypeChk;\n")
        if run_check(tmp) == 0:
            failures.append("a TypeChk budget overflow was accepted")
        else:
            print("selftest: TypeChk budget overflow is rejected")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if failures:
        for f in failures:
            print("layering: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("layering: selftest OK")
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="check the tree")
    ap.add_argument("--reverse-deps", action="store_true",
                    help="gate: lower layers must not import build/")
    ap.add_argument("--selftest", action="store_true", help="self-test the checker")
    ap.add_argument("--root", default=None, help="repository root (default: the script's parent)")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if args.reverse_deps:
        root = args.root
        if root is None:
            root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        bad, count = reverse_dependencies(root)
        print("layering: reverse deps: %d lower-layer import line(s) checked" % count)
        for b in bad:
            print("layering: FAIL: %s" % b, file=sys.stderr)
        if bad:
            return 1
        print("layering: OK (no lower layer imports build/)")
        return 0
    if not args.check:
        ap.error("one of --check / --reverse-deps / --selftest is required")
    root = args.root
    if root is None:
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    return report(root)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
