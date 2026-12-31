#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprStaticTypeHost host is function-scope.

`grammar/ExprStaticType.type.ct` kept the one `ExprStaticTypeHost` instance in
the file-scope value definition
`static struct ExprStaticTypeHost g_expr_static_type;` (D-117 (b), register
row `selfhost/ct-ast/grammar/ExprStaticType.type.ct:444 g_expr_static_type`).
Stage II moves the holding slot into a function-local
`static struct ExprStaticTypeHost` inside the existing
`ExprStaticTypeNs::host()` accessor and deletes the file-scope definition.
`--class b` drops 117 -> 116 with no new file-scope data, no new (a) value, no
new type/field, and no method added to `ExprStaticTypeHost` (its type-cap row
keeps its 17 trait instance methods) and no method added to
`ExprStaticTypeNs` (host + the 2 pure string helpers stay exactly 3).

`ExprStaticTypeHost` has THREE trait impls (`impl ExprStaticType for ...`,
`impl ExprStaticTypeCtypeOps for ...` and
`impl ExprStaticTypeFnptrOps for ...`), so the generated C carries three
trait-vptr static initialisers.  The emitter's `emit_vptr_stmts` path already
initialises the function-local static of `EmitBoundary.c`'s `entry`,
`StmtMatch.c`'s `match_host`, and the stage II host slices (including the
two-vptr `ExprInstantiateHost` / `ExprCallCheck` slices); this slice relies on
the same path for three vptrs, verified by the two-round seed re-sign and
`check-seed`.

The checker pins: no retired `g_expr_static_type` name in the code, no
file-scope data in the unit (the zero-field `ExprStaticTypeNs` type stays, it
is not file-scope data), exactly one `ExprStaticTypeNs::host()` returning its
single function-local static `ExprStaticTypeHost`, the `ExprStaticTypeNs`
method set unchanged (host + the 2 pure helpers), no static method called
through an instance handle (D-116), the 17 `ExprStaticType` /
`ExprStaticTypeCtypeOps` / `ExprStaticTypeFnptrOps` instance methods intact,
and the `impl Expr` method kept as an instance method.

Usage:
  python3 tools/exprstatictype_state_check.py --check
  python3 tools/exprstatictype_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprStaticType.type.ct")
NS = "ExprStaticTypeNs"
ACCESSOR = "host"
HOLDER = "ExprStaticTypeHost"
NS_METHODS = ["host", "fnptr_sig_parts", "fnptr_param_count"]
# `fnptr_sig_parts` / `fnptr_param_count` are pure helpers over their string
# arguments: they stay static (see oo-type-spec ExprStaticTypeNs row).
NS_STATICS = NS_METHODS
METHODS = [
    # impl ExprStaticType
    "parse_array_dims", "tok_is_type_name", "next_is_type_name",
    "offsetof_ahead", "fnptr_field", "const_ok",
    # impl ExprStaticTypeCtypeOps
    "ctype_expand_text", "ctype_expand", "fnptr_ret_text", "fnptr_ret",
    "peel_ptr_text", "peel_ptr", "static_ctype_text", "static_ctype",
    "container_init_check", "container_global_init_check",
    "container_subscript_kind", "container_write_check",
    "container_addr_check", "brace_arg_ok",
    # impl ExprStaticTypeFnptrOps
    "expr_fnptr_sig", "fnptr_sig_check",
]
# The `impl Expr` block in this unit: 1 `int` + 13 `const char *` members,
# all instance methods (the existing placeholder helpers; no accessor added).
EXPR_METHODS = [
    "expr_generic_token", "ctype_adtctor", "ctype_var", "ctype_try",
    "ctype_index", "ctype_deref", "ctype_addr", "ctype_member_or_arrow",
    "ctype_call", "ctype_opt", "ctype_mcall", "ctype_slice_index",
    "ctype_slice_get", "ctype_slice_range",
]

_DG09 = None

# An instance method of a trait impl: most return `int`; the `*_text`
# spellings (`ctype_expand_text`, `fnptr_ret_text`, `peel_ptr_text`,
# `static_ctype_text`) return `const char *` and are instance methods too.
METHOD_RE = (r"(?m)^[ \t]+(?:int|const\s+char\s*\*)\s*"
             r"([A-Za-z_][A-Za-z0-9_]*)\s*\(")
# A `static` member declared at impl-body top level.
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
    """Return the list of shape failures for one ExprStaticType unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != [NS]:
        fails.append("the unit file-scope types are %s, expected exactly [%s]"
                     % (sorted(structs), NS))
    elif structs[NS][1]:
        fails.append("%s gained fields: %s" % (NS, structs[NS][1]))
    if re.search(r"\bg_expr_static_type\b", code):
        fails.append("the retired g_expr_static_type name is still in the code")

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one %s::%s() accessor, found %d"
                     % (NS, ACCESSOR, len(definitions)))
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

    accessor = _impl_body(code, r"\b(?:impl|methods)\s+" + NS)
    if accessor is None:
        fails.append("expected exactly one impl %s block" % NS)
    else:
        names = re.findall(
            r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", accessor)
        if sorted(names) != sorted(NS_STATICS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (NS, names, NS_STATICS))

    trait_impls = [
        (r"\b(?:impl|methods)\s+ExprStaticType\s+for\s+" + HOLDER, "ExprStaticType"),
        (r"\b(?:impl|methods)\s+ExprStaticTypeCtypeOps\s+for\s+" + HOLDER,
         "ExprStaticTypeCtypeOps"),
        (r"\b(?:impl|methods)\s+ExprStaticTypeFnptrOps\s+for\s+" + HOLDER,
         "ExprStaticTypeFnptrOps"),
    ]
    found = []
    for header, trait in trait_impls:
        body = _impl_body(code, header)
        if body is None:
            fails.append("expected impl %s for %s" % (trait, HOLDER))
            continue
        found += re.findall(METHOD_RE, body)
        if re.search(STATIC_METHOD_RE, body):
            fails.append("a static method was added to impl " + trait)
    if sorted(found) != sorted(METHODS):
        fails.append("ExprStaticType*/ExprStaticTypeCtypeOps/"
                     "ExprStaticTypeFnptrOps instance methods changed: %s"
                     % found)

    expr_impl = _impl_body(code, r"\b(?:impl|methods)\s+Expr\b")
    if expr_impl is None:
        fails.append("expected exactly one impl Expr block")
    else:
        names = re.findall(
            r"(?m)^[ \t]*(?:pub\s+)?(?:int|const\s+char\s*\*)\s*"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(",
            expr_impl)
        if sorted(names) != sorted(EXPR_METHODS):
            fails.append("impl Expr members changed: %s (expected %s)"
                         % (names, EXPR_METHODS))
        if re.search(STATIC_METHOD_RE, expr_impl):
            fails.append("a static method was added to impl Expr")

    return fails


EXPR_BODY = ("\n".join(
    ["    int %s(void)\n    {\n        return 0;\n    }" % EXPR_METHODS[0]]
    + ["    const char * %s(void)\n    {\n        return 0;\n    }" % n
       for n in EXPR_METHODS[1:]]))


def _positive():
    def method(name):
        return "    int %s(void)\n    {\n        return 0;\n    }" % name

    body1 = "\n".join(method(n) for n in METHODS[:6])
    body2 = "\n".join(method(n) for n in METHODS[6:16])
    body3 = "\n".join(method(n) for n in METHODS[16:])
    expr = EXPR_BODY
    return """
pub struct ExprStaticTypeNs {
}
impl ExprStaticTypeNs {
    pub static struct ExprStaticTypeHost *host()
    {
        static struct ExprStaticTypeHost expr_static_type_session;
        return &expr_static_type_session;
    }
    pub static int fnptr_sig_parts(const char *t, const char **ret, const char **params)
    {
        return 0;
    }
    pub static int fnptr_param_count(const char *ps)
    {
        return 0;
    }
}
impl ExprStaticType for ExprStaticTypeHost {
%s
}
impl ExprStaticTypeCtypeOps for ExprStaticTypeHost {
%s
}
impl ExprStaticTypeFnptrOps for ExprStaticTypeHost {
%s
}
impl Expr {
%s
}
""" % (body1, body2, body3, expr)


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
             "        static struct ExprStaticTypeHost expr_static_type_session;\n"
             "        return &expr_static_type_session;",
             "        return &g_expr_static_type;")
         .replace("pub struct ExprStaticTypeNs {",
                  "static struct ExprStaticTypeHost g_expr_static_type;\n"
                  "pub struct ExprStaticTypeNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_static_type_session;",
                          "return &g_expr_static_type;"),
         False)
    case("no_local_store",
         POSITIVE.replace(
             "        static struct ExprStaticTypeHost expr_static_type_session;\n"
             "        return &expr_static_type_session;",
             "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace(
             "static struct ExprStaticTypeHost expr_static_type_session;",
             "static struct ExprStaticTypeHost *expr_static_type_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &expr_static_type_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprStaticTypeHost *host()",
                          "pub static struct ExprStaticTypeHost *get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_static_type_session;",
                          "        expr_static_type_session->foo();\n"
                          "        return &expr_static_type_session;"),
         False)
    case("extra_ns_method",
         POSITIVE.replace("impl ExprStaticTypeNs {\n",
                          "impl ExprStaticTypeNs {\n"
                          "    pub static struct ExprStaticTypeHost *get()\n"
                          "    {\n"
                          "        static struct ExprStaticTypeHost other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("ns_helper_removed",
         POSITIVE.replace(
             "    pub static int fnptr_param_count(const char *ps)\n"
             "    {\n        return 0;\n    }\n", ""),
         False)
    case("ns_helper_retired",
         POSITIVE.replace(
             "    pub static int fnptr_param_count(const char *ps)\n"
             "    {\n        return 0;\n    }\n",
             "    pub int fnptr_param_count(const char *ps)\n"
             "    {\n        return 0;\n    }\n"),
         False)
    case("expr_helper_removed",
         POSITIVE.replace(
             "    const char * ctype_opt(void)\n"
             "    {\n        return 0;\n    }\n", ""),
         False)
    case("expr_helper_static",
         POSITIVE.replace(
             "    int expr_generic_token(void)",
             "    static int expr_generic_token(void)"),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    int parse_array_dims(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("fnptr_method_removed",
         POSITIVE.replace(
             "    int fnptr_sig_check(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ExprStaticTypeCtypeOps for ExprStaticTypeHost {\n",
                          "impl ExprStaticTypeCtypeOps for ExprStaticTypeHost {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("ns_field_added",
         POSITIVE.replace("pub struct ExprStaticTypeNs {\n}",
                          "pub struct ExprStaticTypeNs {\n    int x;\n}"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace(
             "impl ExprStaticTypeFnptrOps for ExprStaticTypeHost {\n", ""),
         False)

    if failures:
        for f in failures:
            print("exprstatictype_state_check selftest: FAIL: " + f)
        return 1
    print("exprstatictype_state_check selftest: ok (18 cases: positive, "
          "file-scope value, legacy name, no local store, handle store, wrong "
          "return, wrong accessor, instance-handle call, extra ns method, ns "
          "helper removed/retired, expr helper removed/static, method removed, "
          "fnptr method removed, static method added, ns field added, trait "
          "impl gone)")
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
        print("exprstatictype_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprstatictype_state_check: FAIL: " + f)
        return 1
    print("exprstatictype_state_check: ok (no file-scope data in %s; "
          "ExprStaticTypeNs::host() returns the one function-local static "
          "ExprStaticTypeHost; the 17 ExprStaticType/ExprStaticTypeCtypeOps/"
          "ExprStaticTypeFnptrOps instance methods and the 3 ExprStaticTypeNs "
          "static members remain)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
