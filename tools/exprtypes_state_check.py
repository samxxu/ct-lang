#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: the two ExprTypes host singletons are
function-scope.

`grammar/ExprTypes.h.ct` kept two (b) file-scope value definitions, both used
only inside `ExprTypesHost::get()`:

  static struct ExprTypesHost g_expr_types; -> expr_types_host_session
  static struct ChkHost       g_chk_host;   -> chk_host_session

This D-119 bundle deletes the two definitions and holds the same
process-lifetime instances in function-local `static` objects inside
`ExprTypesHost::get()`, wiring the `ChkHost` table and `TypeChkNs::chk_bind`
to the local sessions.  `--class b` drops 61 -> 59 (two rows), the register
diffs to 0, `ns_stateful_types` stays 15, and no new type/field/method/get()/
`char *`/goto is introduced.

`ExprTypesHost` carries trait impls (`ExprTypes`/`ExprTry`), so its trait-vptr
initialiser moves into the function-local static through the emitter's
existing `emit_vptr_stmts` path; `ChkHost` is a plain callback table.  The
two-round seed re-sign, `check-seed` and the expression-type fixtures gate it.

Usage:
  python3 tools/exprtypes_state_check.py --check
  python3 tools/exprtypes_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprTypes.h.ct")
RETIRED = ["g_expr_types", "g_chk_host"]
KEPT = []

_DG09 = None


def _dg09():
    global _DG09
    if _DG09 is None:
        spec = importlib.util.spec_from_file_location(
            "check_dg09_scope", os.path.join(HERE, "check-dg09-scope.py"))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        _DG09 = mod
    return _DG09


def _brace_body(code, open_at):
    depth = 0
    i = open_at
    while i < len(code):
        if code[i] == "{":
            depth += 1
        elif code[i] == "}":
            depth -= 1
            if depth == 0:
                return code[open_at + 1:i]
        i += 1
    return ""


def _get_body(code):
    m = re.search(r"\bpub\s+static\s+struct\s+ExprTypesHost\s*\*\s*get\s*"
                  r"\(\s*\)\s*\{", code)
    if not m:
        return None
    return _brace_body(code, m.end() - 1)


WIRES = [
    "chk_host_session.ctx = &expr_types_host_session",
    "chk_host_session.type = chk_h_type",
    "chk_host_session.type_text = chk_h_type_text",
    "chk_host_session.assignable = chk_h_assignable",
    "chk_host_session.mcall_args = chk_h_mcall_args",
    "chk_host_session.callptr_args = chk_h_callptr_args",
    "chk_host_session.brace_init = chk_h_brace_init",
    "TypeChkNs::chk_bind(&chk_host_session)",
    "return &expr_types_host_session",
]


def _has_stmt(body, stmt):
    return re.search(r"\s+".join(re.escape(w) for w in stmt.split()), body) \
        is not None


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = sorted(r["name"] for r in rows)
    if got != sorted(KEPT):
        fails.append("the unit file-scope data definitions are %s, expected "
                     "none (all two hosts are function-scope)" % got)
    for name in RETIRED:
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)

    body = _get_body(code)
    if body is None:
        fails.append("ExprTypesHost::get() definition is missing")
    else:
        found = re.findall(r"\bstatic\s+struct\s+([A-Za-z_][A-Za-z0-9_]*)\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want = [("ExprTypesHost", "expr_types_host_session"),
                ("ChkHost", "chk_host_session")]
        if sorted(found) != sorted(want):
            fails.append("ExprTypesHost::get() function-local statics are %s, "
                         "expected exactly %s" % (found, want))
        for stmt in WIRES:
            if not _has_stmt(body, stmt + ";"):
                fails.append("ExprTypesHost::get() no longer does `%s;`"
                             % stmt)
    return fails


def _positive():
    parts = ["/* synthetic positive */", "namespace grammar;", "",
             "pub struct ExprTypesHost {", "    int x;", "}", "",
             "pub struct ChkHost {", "    int x;", "}", "",
             "impl ExprTypesHost {",
             "    pub static struct ExprTypesHost *get()", "    {",
             "        static struct ExprTypesHost expr_types_host_session;",
             "        static struct ChkHost chk_host_session;"]
    for stmt in WIRES:
        parts.append("        %s;" % stmt)
    parts.append("    }")
    parts.append("}")
    return "\n".join(parts) + "\n"


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)

    # one migration negative per retired definition
    for old, typ in (("g_expr_types", "ExprTypesHost"), ("g_chk_host", "ChkHost")):
        src = POSITIVE.replace(
            "impl ExprTypesHost {",
            "static struct %s %s;\nimpl ExprTypesHost {" % (typ, old), 1)
        src = src.replace(old, old)  # no-op keep
        # replace the session name back with the old name everywhere
        local = ("expr_types_host_session" if old == "g_expr_types"
                 else "chk_host_session")
        src = src.replace("        static struct %s %s;\n" % (typ, local), "")
        src = src.replace(local, old)
        case("migration_" + old, src, False)

    # the local sessions are required
    for typ, local in (("ExprTypesHost", "expr_types_host_session"),
                       ("ChkHost", "chk_host_session")):
        src = POSITIVE.replace("        static struct %s %s;\n"
                               % (typ, local), "")
        case("no_local_" + local, src, False)

    # handle stores are rejected
    for typ, local in (("ExprTypesHost", "expr_types_host_session"),
                       ("ChkHost", "chk_host_session")):
        src = POSITIVE.replace("        static struct %s %s;\n" % (typ, local),
                               "        static struct %s *%s;\n" % (typ, local))
        case("handle_store_" + local, src, False)

    # each wire is required
    for stmt in WIRES:
        src = POSITIVE.replace("        %s;\n" % stmt, "")
        case("wire_lost_" + stmt.split()[0], src, False)

    case("comment_old_name_ok",
         POSITIVE.replace("namespace grammar;",
                          "namespace grammar;\n/* retired g_expr_types */", 1),
         True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace grammar;",
                          "namespace grammar;\nstatic int g_extra2;\n", 1),
         False)
    case("missing_get",
         POSITIVE.replace("pub static struct ExprTypesHost *get()",
                          "pub static struct ExprTypesHost *other()"),
         False)

    if failures:
        for f in failures:
            print("exprtypes_state_check selftest: FAIL: " + f)
        return 1
    print("exprtypes_state_check selftest: ok (positive + migration, "
          "missing-local and handle-store negatives per host + per-wire "
          "negatives + comment/extra-data/missing-get negatives)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--check", action="store_true")
    g.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    path = os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        print("exprtypes_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprtypes_state_check: FAIL: " + f)
        return 1
    print("exprtypes_state_check: ok (no g_expr_types/g_chk_host in %s; the "
          "two hosts are ExprTypesHost::get() function-local statics with "
          "every wire kept)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
