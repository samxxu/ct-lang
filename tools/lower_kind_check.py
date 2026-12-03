#!/usr/bin/env python3
"""lower_kind_check.py - SH-126 B4 Lower S10: the TIR kind views.

`lw_one_stmt` / `lw_expr_body` used to dispatch through a C `switch` over the
flat `s->kind` / `t->kind` integers. S10 moves the two dispatchers to the
exhaustive `match` the rest of the tree uses (SH-94 / p88 shape), which needs a
typed view of the kind numbers.

The view is not a second source of truth: this tool derives the expected
variant list from the `TS_*` / `TK_*` `#define` blocks and requires the
`TStmtKind` / `TExprKind` enums to list exactly one variant per value, in
numeric order, with `TS_UNUSED<n>` / `TK_UNUSED<n>` standing in for an unused
number (the same rule p88_emit.sh applies to `NodeKind` against `N_*`).

  * `TStmtKind` / `TExprKind` live in `TModuleTypes.h.ct` (the TIR row unit);
  * the variant list equals the macro numbering, one per value;
  * `lw_one_stmt` matches `(TStmtKind){ .tag = s->kind }` and `lw_expr_body`
    matches `(TExprKind){ .tag = t->kind }`, with no `switch` / `case` left;

Usage: python3 tools/lower_kind_check.py --check [--root R]
       python3 tools/lower_kind_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import p85_inventory as inv

CT = os.path.join("selfhost", "ct-ast")
TYPES = os.path.join(CT, "backend", "tir", "TModuleTypes.h.ct")
STMT = os.path.join(CT, "backend", "lir", "LowerStmt.h.ct")
EXPR = os.path.join(CT, "backend", "lir", "LowerExpr.h.ct")

STMT_ENUM = "TStmtKind"
EXPR_ENUM = "TExprKind"
STMT_MACRO = "TS_"
EXPR_MACRO = "TK_"


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def enum_variants(text, name):
    m = re.search(r"(?ms)^pub enum %s \{(.*?)^\}" % re.escape(name), text)
    if not m:
        return None
    return re.findall(r"^\s+([A-Z][A-Z0-9_]*)\(\),", m.group(1), re.M)


def macro_numbers(root, prefix):
    """kind number -> macro name suffix, over every unit in the tree."""
    nums = {}
    bad = []
    for dirpath, _dirs, files in os.walk(os.path.join(root, CT)):
        for fname in files:
            if not fname.endswith(".ct"):
                continue
            path = os.path.join(dirpath, fname)
            with open(path, encoding="utf-8") as fh:
                for line in fh:
                    m = re.match(r"#define\s+(%s[A-Z0-9_]+)\s+(\d+)\s*$"
                                 % re.escape(prefix), line)
                    if not m:
                        continue
                    name, num = m.group(1)[len(prefix):], int(m.group(2))
                    if num in nums and nums[num] != name:
                        bad.append("kind %d has conflicting macros: %s, %s"
                                   % (num, nums[num], name))
                    nums[num] = name
    return nums, bad


def expected_variants(nums, prefix):
    out = []
    for v in range(max(nums) + 1 if nums else 0):
        out.append(prefix + nums.get(v, "UNUSED%d" % v))
    return out


def dispatcher_errors(root, rel, enum, var, fn):
    """One match over the enum view, kind read once, no switch left."""
    errs = []
    info = inv.parse_unit(root, rel)
    matches = [f for f in info["functions"] if f["name"] == fn]
    if not matches:
        return ["%s: `%s` is missing" % (rel, fn)]
    body = matches[0]["body"]
    unit = rel
    want = "match ((%s){ .tag = %s })" % (enum, var)
    if want not in body:
        errs.append("%s: `%s` must match `%s`" % (unit, fn, want))
    if "switch (" in body:
        errs.append("%s: `%s` still dispatches through a `switch`" % (unit, fn))
    if re.search(r"(?m)^\s*case\s+[A-Z_]", body):
        errs.append("%s: `%s` still carries `case` labels" % (unit, fn))
    return errs


def check(root):
    tpath = os.path.join(root, TYPES)
    spath = os.path.join(root, STMT)
    epath = os.path.join(root, EXPR)
    errs = []
    for rel, path in ((TYPES, tpath), (STMT, spath), (EXPR, epath)):
        if not os.path.isfile(path):
            errs.append("kind: %s is missing" % rel)
    if errs:
        return errs
    ttext = read(tpath)

    for enum, prefix in ((STMT_ENUM, STMT_MACRO), (EXPR_ENUM, EXPR_MACRO)):
        variants = enum_variants(ttext, enum)
        if variants is None:
            errs.append("kind: %s must be declared in %s" % (enum, TYPES))
            continue
        nums, bad = macro_numbers(root, prefix)
        errs.extend("kind: " + b for b in bad)
        want = expected_variants(nums, prefix)
        if variants != want:
            errs.append("kind: %s variants drifted from the %s* numbering:"
                        " got %s, want %s"
                        % (enum, prefix, ",".join(variants), ",".join(want)))
    errs.extend(dispatcher_errors(root, STMT, STMT_ENUM, "s->kind",
                                  "lw_one_stmt"))
    errs.extend(dispatcher_errors(root, EXPR, EXPR_ENUM, "t->kind",
                                  "lw_expr_body"))
    return errs


def fixture_files():
    types = (
        "namespace backend::tir;\n\n"
        "pub struct TModuleTypes {\n    int unused;\n}\n\n"
        "pub enum TStmtKind {\n"
        "    TS_UNUSED0(),\n    TS_BLOCK(),\n    TS_EMPTY(),\n}\n\n"
        "pub enum TExprKind {\n"
        "    TK_UNUSED0(),\n    TK_LITERAL(),\n    TK_OTHER(),\n}\n")
    macros = (
        "#define TS_BLOCK 1\n#define TS_EMPTY 2\n"
        "#define TK_LITERAL 1\n#define TK_OTHER 2\n")
    stmt = (
        "import backend::tir::TModuleTypes::TStmtKind as TStmtKind;\n\n"
        "pub struct LowerStmt {\n    int unused;\n}\n\n"
        "static int lw_one_stmt(struct LowerSession *w, int tsid, int block,"
        " int *out)\n{\n"
        "    struct ct_tstmt *s = &w->m->stmts[tsid - 1];\n"
        "    (void)s;\n"
        "    match ((TStmtKind){ .tag = s->kind }) {\n"
        "        TStmtKind.TS_UNUSED0() => { return -1; }\n"
        "        TStmtKind.TS_BLOCK() => { *out = 1; return 0; }\n"
        "        TStmtKind.TS_EMPTY() => { *out = 2; return 0; }\n"
        "    }\n"
        "    return 0;\n}\n")
    expr = (
        "import backend::tir::TModuleTypes::TExprKind as TExprKind;\n\n"
        "pub struct LowerExpr {\n    int unused;\n}\n\n"
        "static int lw_expr_body(struct LowerSession *w, int teid)\n{\n"
        "    struct ct_texpr *t = &w->m->exprs[teid - 1];\n"
        "    (void)t;\n"
        "    match ((TExprKind){ .tag = t->kind }) {\n"
        "        TExprKind.TK_UNUSED0() => { return -1; }\n"
        "        TExprKind.TK_LITERAL() => { return 1; }\n"
        "        TExprKind.TK_OTHER() => { return 0; }\n"
        "    }\n"
        "    return 0;\n}\n")
    return {TYPES: types, STMT: stmt, EXPR: expr, "selfhost/ct-ast/macros.ct":
            macros}


def selftest():
    fails = []

    def write_tree(root):
        for rel, text in fixture_files().items():
            path = os.path.join(root, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)

    def expect(name, mutate, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_tree(root)
            if mutate:
                mutate(root)
            errs = check(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def edit(rel, old, new):
        def mutate(root):
            path = os.path.join(root, rel)
            text = read(path)
            assert old in text, old
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text.replace(old, new, 1))
        return mutate

    expect("a clean kind view is green", None, False)
    expect("a missing statement enum is red",
           edit(TYPES, "pub enum TStmtKind {", "pub struct TStmtKind {"), True)
    expect("a drifted statement variant is red",
           edit(TYPES, "    TS_EMPTY(),", "    TS_EMPTY_RENAMED(),"), True)
    expect("a missing expression enum is red",
           edit(TYPES, "pub enum TExprKind {", "pub struct TExprKind {"), True)
    expect("a re-added statement switch is red",
           edit(STMT, "    match ((TStmtKind){ .tag = s->kind }) {",
                "    switch (s->kind) {"), True)
    expect("a re-added expression case label is red",
           edit(EXPR, "        TExprKind.TK_LITERAL() => { return 1; }",
                "        case TK_LITERAL: return 1;"), True)
    expect("a missing dispatcher is red",
           edit(STMT, "static int lw_one_stmt(", "static int lw_one_stmt_gone("),
           True)
    expect("a macro/number conflict is red",
           edit("selfhost/ct-ast/macros.ct",
                "#define TS_EMPTY 2", "#define TS_EMPTY 3"), True)

    if fails:
        for f in fails:
            print("FAIL: %s" % f, file=sys.stderr)
        print("lower_kind_check: FAIL (%d selftest case(s))" % len(fails),
              file=sys.stderr)
        return 1
    print("lower_kind_check: selftest OK (8 negatives red, clean copy green)")
    return 0


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if args.check:
        errs = check(args.root)
        if errs:
            for e in errs:
                print("FAIL: %s" % e, file=sys.stderr)
            print("lower_kind_check: FAIL (%d finding(s))" % len(errs),
                  file=sys.stderr)
            return 1
        print("lower_kind_check: OK (TStmtKind/TExprKind pinned; two"
              " exhaustive kind matches)")
        return 0
    ap.print_usage()
    return 2


if __name__ == "__main__":
    sys.exit(main())
