#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprInstantiateHost host is function-scope.

`grammar/ExprInstantiate.type.ct` kept the one `ExprInstantiateHost` instance
in the file-scope value definition
`static struct ExprInstantiateHost g_expr_instantiate;` (D-117 (b), register
row `selfhost/ct-ast/grammar/ExprInstantiate.type.ct:148 g_expr_instantiate`).
Stage II moves the holding slot into a function-local
`static struct ExprInstantiateHost` inside the existing
`ExprInstantiateHost::get()` accessor and deletes the file-scope definition.
`--class b` drops 118 -> 117 with no new file-scope data, no new (a) value, no
new type/field, and no method added to `ExprInstantiateHost` (its type-cap row
stays host/4/13: 4 fields + 12 trait instance methods + the existing get()).

`ExprInstantiateHost` has two trait impls (`impl ExprInstantiate for ...` and
`impl ExprInstantiateCallOps for ...`), so the generated C carries two
trait-vptr static initialisers.  The emitter's `emit_vptr_stmts` path already
initialises the function-local static of `EmitBoundary.c`'s `entry`,
`StmtMatch.c`'s `match_host`, and the stage II host slices (including the
two-vptr `ExprCallCheck` slice); this slice relies on the same path, verified
by the two-round seed re-sign and `check-seed`.

The checker pins: no retired `g_expr_instantiate` name in the code, no
file-scope data and no file-scope type in the unit, exactly one
`ExprInstantiateHost::get()` returning its single function-local static
`ExprInstantiateHost`, no extra static method on `impl ExprInstantiateHost`
(get only), no static method called through an instance handle (D-116), the 12
`ExprInstantiate` / `ExprInstantiateCallOps` instance methods intact (no
static method added to a trait impl), and the `impl Expr { expr_generic_param }`
method kept as an instance method.

Usage:
  python3 tools/exprinstantiate_state_check.py --check
  python3 tools/exprinstantiate_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprInstantiate.type.ct")
ACCESSOR = "get"
HOLDER = "ExprInstantiateHost"
STATICS = ["get"]
METHODS = [
    "generic_instance", "inst_subst_type", "inst_subst_type_text",
    "inst_arg_foreign", "container_vptr_type", "container_iface_ptr",
    "container_elem_foreign", "inst_make", "inst_register_nested",
    "inst_inherent_method", "inst_static_method", "static_call_ahead",
]

_DG09 = None

# An instance method of the two trait impls: `int name(` or, for
# `inst_subst_type_text`, `const char * name(`.  A `static` prefix is a
# different (forbidden) shape and matches STATIC_METHOD_RE only.
METHOD_RE = (r"(?m)^[ \t]+(?:int|const\s+char\s*\*)\s*"
             r"([A-Za-z_][A-Za-z0-9_]*)\s*\(")
# A `static` member declared at impl-body top level: the brace may follow on the
# next line (every method in these units opens its body that way).
STATIC_METHOD_RE = (r"(?m)^[ \t]*(?:pub\s+)?static\s"
                    r"[^\n;{}]*\([^;{}]*\)\s*\{")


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
    """Return the list of shape failures for one ExprInstantiate unit source."""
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
    if re.search(r"\bg_expr_instantiate\b", code):
        fails.append("the retired g_expr_instantiate name is still in the code")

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

    inst = _impl_body(code, r"\b(?:impl|methods)\s+ExprInstantiate\s+for\s+" + HOLDER)
    ops = _impl_body(code, r"\b(?:impl|methods)\s+ExprInstantiateCallOps\s+for\s+" + HOLDER)
    if inst is None or ops is None:
        fails.append("expected impl ExprInstantiate and impl "
                     "ExprInstantiateCallOps for " + HOLDER)
    else:
        # `inst_subst_type_text` returns `const char *`; every other instance
        # method returns `int`.
        found = re.findall(METHOD_RE, inst)
        found += re.findall(METHOD_RE, ops)
        if sorted(found) != sorted(METHODS):
            fails.append("ExprInstantiate/ExprInstantiateCallOps instance "
                         "methods changed: %s" % found)
        if re.search(STATIC_METHOD_RE, inst):
            fails.append("a static method was added to impl ExprInstantiate")
        if re.search(STATIC_METHOD_RE, ops):
            fails.append("a static method was added to impl "
                         "ExprInstantiateCallOps")

    expr_impl = _impl_body(code, r"\b(?:impl|methods)\s+Expr\b")
    if expr_impl is None:
        fails.append("expected exactly one impl Expr block")
    elif not re.search(
            r"(?m)^[ \t]*(?:pub\s+)?int\s+expr_generic_param\s*\(",
            expr_impl):
        fails.append("impl Expr lost expr_generic_param")
    elif re.search(
            r"(?m)^[ \t]*(?:pub\s+)?static\s+int\s+expr_generic_param\s*\(",
            expr_impl):
        fails.append("expr_generic_param was made static")

    return fails


def _positive():
    def method(name):
        # `inst_subst_type_text` is the one `const char *`-returning method.
        if name == "inst_subst_type_text":
            return ("    const char * %s(const char *spell)\n"
                    "    {\n        return spell;\n    }" % name)
        return "    int %s(void)\n    {\n        return 0;\n    }" % name

    body1 = "\n".join(method(name) for name in METHODS[:6])
    body2 = "\n".join(method(name) for name in METHODS[6:])
    return """
impl ExprInstantiateHost {
    pub static struct ExprInstantiateHost *get()
    {
        static struct ExprInstantiateHost expr_instantiate_session;
        return &expr_instantiate_session;
    }
}
impl ExprInstantiate for ExprInstantiateHost {
%s
}
impl ExprInstantiateCallOps for ExprInstantiateHost {
%s
}
impl Expr {
    int expr_generic_param(const char *name)
    {
        return 0;
    }
}
""" % (body1, body2)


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
             "        static struct ExprInstantiateHost expr_instantiate_session;\n"
             "        return &expr_instantiate_session;",
             "        return &g_expr_instantiate;")
         .replace("impl ExprInstantiateHost {",
                  "static struct ExprInstantiateHost g_expr_instantiate;\n"
                  "impl ExprInstantiateHost {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_instantiate_session;",
                          "return &g_expr_instantiate;"),
         False)
    case("no_local_store",
         POSITIVE.replace(
             "        static struct ExprInstantiateHost expr_instantiate_session;\n"
             "        return &expr_instantiate_session;",
             "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace(
             "static struct ExprInstantiateHost expr_instantiate_session;",
             "static struct ExprInstantiateHost *expr_instantiate_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &expr_instantiate_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprInstantiateHost *get()",
                          "pub static struct ExprInstantiateHost *host()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_instantiate_session;",
                          "        expr_instantiate_session->foo();\n"
                          "        return &expr_instantiate_session;"),
         False)
    case("extra_static_method",
         POSITIVE.replace("impl ExprInstantiateHost {\n",
                          "impl ExprInstantiateHost {\n"
                          "    pub static struct ExprInstantiateHost *other(void)\n"
                          "    {\n"
                          "        static struct ExprInstantiateHost other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("generic_param_removed",
         POSITIVE.replace(
             "    int expr_generic_param(const char *name)\n"
             "    {\n        return 0;\n    }\n", ""),
         False)
    case("type_definition_added",
         POSITIVE.replace("impl ExprInstantiateHost {",
                          "pub struct ExprInstantiateHost {\n    int x;\n}\n"
                          "impl ExprInstantiateHost {", 1),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    int generic_instance(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("subst_text_removed",
         POSITIVE.replace(
             "    const char * inst_subst_type_text(const char *spell)\n"
             "    {\n        return spell;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ExprInstantiate for ExprInstantiateHost {\n",
                          "impl ExprInstantiate for ExprInstantiateHost {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)

    if failures:
        for f in failures:
            print("exprinstantiate_state_check selftest: FAIL: " + f)
        return 1
    print("exprinstantiate_state_check selftest: ok (14 cases: positive, "
          "file-scope value, legacy name, no local store, handle store, wrong "
          "return, wrong accessor, instance-handle call, extra static method, "
          "generic-param helper removed, type definition added, method "
          "removed, subst-text removed, static method added)")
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
        print("exprinstantiate_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprinstantiate_state_check: FAIL: " + f)
        return 1
    print("exprinstantiate_state_check: ok (no file-scope data in %s; "
          "ExprInstantiateHost::get() returns the one function-local static "
          "ExprInstantiateHost; the 12 ExprInstantiate/ExprInstantiateCallOps "
          "instance methods remain)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
