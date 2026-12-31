#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprCallCheck host is function-scope.

`grammar/ExprCallCheck.type.ct` kept the one `ExprCallCheck` instance in the
file-scope value definition `static struct ExprCallCheck g_expr_call_check;`
(D-117 (b), register row
`selfhost/ct-ast/grammar/ExprCallCheck.type.ct:217 g_expr_call_check`).  Stage
II moves the holding slot into a function-local `static struct ExprCallCheck`
inside the existing `ExprCallCheck::get()` accessor and deletes the file-scope
definition.  `--class b` drops 119 -> 118 with no new file-scope data, no new
(a) value, no new type/field, and no method added to `ExprCallCheck` (its
type-cap row stays host/2/9: 2 fields + 8 ExprBinding instance methods + the
existing get()).

`ExprCallCheck` has a trait impl (`impl ExprBinding for ExprCallCheck`), so the
generated C has a trait-vptr static initialiser.  The emitter's
`emit_vptr_stmts` path already initialises the function-local static of
`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II
host slices; this slice relies on the same path, verified by the two-round
seed re-sign and `check-seed`.

The checker pins: no retired `g_expr_call_check` name in the code, no
file-scope data and no file-scope type in the unit, exactly one
`ExprCallCheck::get()` returning its single function-local static
`ExprCallCheck`, no extra static method on `impl ExprCallCheck` (get only), no
static method called through an instance handle (D-116), the 8 ExprBinding
instance methods intact (no static method added to the trait impl), and the
`impl Expr { argtype_mismatch_text }` method kept as an instance method.

Usage:
  python3 tools/exprcallcheck_state_check.py --check
  python3 tools/exprcallcheck_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprCallCheck.type.ct")
ACCESSOR = "get"
HOLDER = "ExprCallCheck"
STATICS = ["get"]
METHODS = [
    "binding_convert", "arity_check", "map_arity", "argtype_mismatch",
    "argtype_check", "argtype_check_static", "record_call", "recv_mut_check",
]

_DG09 = None


def _dg09():
    """The one D-117 (a)/(b) scanner, loaded without changing sys.path."""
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


def _impl_body(code, header):
    """The body of the single `header { ... }` block, or None."""
    matches = list(re.finditer(header + r"\s*\{", code))
    if len(matches) != 1:
        return None
    return _brace_body(code, matches[0].end() - 1)


def check_source(src):
    """Return the list of shape failures for one ExprCallCheck unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    if dg._structs(src):
        fails.append("the unit gained a file-scope type: %s"
                     % ", ".join(sorted(dg._structs(src))))
    if re.search(r"\bg_expr_call_check\b", code):
        fails.append("the retired g_expr_call_check name is still in the code")

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one %s::%s() accessor, found %d"
                     % (HOLDER, ACCESSOR, len(definitions)))
    else:
        body = _brace_body(code, definitions[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+" + HOLDER + r"\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("%s() has %d function-local static %s stores, "
                         "expected 1" % (ACCESSOR, len(stores), HOLDER))
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)

    accessor = _impl_body(code, r"\b(?:impl|methods)\s+" + HOLDER)
    if accessor is None:
        fails.append("expected exactly one impl %s block" % HOLDER)
    else:
        names = re.findall(
            r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", accessor)
        if sorted(names) != sorted(STATICS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (HOLDER, names, STATICS))

    binding = _impl_body(code, r"\b(?:impl|methods)\s+ExprBinding\s+for\s+" + HOLDER)
    if binding is None:
        fails.append("expected exactly one impl ExprBinding for " + HOLDER)
    else:
        found = re.findall(r"(?m)^[ \t]+int\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
                           binding)
        if sorted(found) != sorted(METHODS):
            fails.append("ExprBinding instance methods changed: %s" % found)
        if re.search(r"\bstatic\s+int\s+[A-Za-z_][A-Za-z0-9_]*\s*\(", binding):
            fails.append("a static method was added to impl ExprBinding")

    expr_impl = _impl_body(code, r"\b(?:impl|methods)\s+Expr\b")
    if expr_impl is None:
        fails.append("expected exactly one impl Expr block")
    elif not re.search(
            r"(?m)^[ \t]*(?:pub\s+)?int\s+argtype_mismatch_text\s*\(",
            expr_impl):
        fails.append("impl Expr lost argtype_mismatch_text")
    elif re.search(
            r"(?m)^[ \t]*(?:pub\s+)?static\s+int\s+argtype_mismatch_text\s*\(",
            expr_impl):
        fails.append("argtype_mismatch_text was made static")

    return fails


def _positive():
    methods = "\n".join(
        "    int %s(void)\n    {\n        return 0;\n    }" % name
        for name in METHODS)
    return """
impl ExprCallCheck {
    pub static struct ExprCallCheck *get()
    {
        static struct ExprCallCheck expr_call_check_session;
        return &expr_call_check_session;
    }
}
impl ExprBinding for ExprCallCheck {
%s
}
impl Expr {
    int argtype_mismatch_text(int args, int fi, int ti, int mi, const char **out)
    {
        return 0;
    }
}
""" % methods


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(
             "        static struct ExprCallCheck expr_call_check_session;\n"
             "        return &expr_call_check_session;",
             "        return &g_expr_call_check;")
         .replace("impl ExprCallCheck {",
                  "static struct ExprCallCheck g_expr_call_check;\n"
                  "impl ExprCallCheck {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_call_check_session;",
                          "return &g_expr_call_check;"),
         False)
    case("no_local_store",
         POSITIVE.replace(
             "        static struct ExprCallCheck expr_call_check_session;\n"
             "        return &expr_call_check_session;",
             "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace(
             "static struct ExprCallCheck expr_call_check_session;",
             "static struct ExprCallCheck *expr_call_check_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &expr_call_check_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprCallCheck *get()",
                          "pub static struct ExprCallCheck *getter()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_call_check_session;",
                          "        expr_call_check_session->foo();\n"
                          "        return &expr_call_check_session;"),
         False)
    case("extra_static_method",
         POSITIVE.replace("impl ExprCallCheck {\n",
                          "impl ExprCallCheck {\n"
                          "    pub static struct ExprCallCheck *other(void)\n"
                          "    {\n"
                          "        static struct ExprCallCheck other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("mismatch_text_removed",
         POSITIVE.replace(
             "    int argtype_mismatch_text(int args, int fi, int ti, int mi,"
             " const char **out)\n"
             "    {\n        return 0;\n    }\n", ""),
         False)
    case("type_definition_added",
         POSITIVE.replace("impl ExprCallCheck {",
                          "pub struct ExprCallCheck {\n    int x;\n}\n"
                          "impl ExprCallCheck {", 1),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    int binding_convert(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ExprBinding for ExprCallCheck {\n",
                          "impl ExprBinding for ExprCallCheck {\n"
                          "    static int helper(void) { return 0; }\n"),
         False)

    if failures:
        for f in failures:
            print("exprcallcheck_state_check selftest: FAIL: " + f)
        return 1
    print("exprcallcheck_state_check selftest: ok (13 cases: positive, "
          "file-scope value, legacy name, no local store, handle store, wrong "
          "return, wrong accessor, instance-handle call, extra static method, "
          "mismatch helper removed, type definition added, method removed, "
          "static method added)")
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
        print("exprcallcheck_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprcallcheck_state_check: FAIL: " + f)
        return 1
    print("exprcallcheck_state_check: ok (no file-scope data in %s; "
          "ExprCallCheck::get() returns the one function-local static "
          "ExprCallCheck; the 8 ExprBinding instance methods remain)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
