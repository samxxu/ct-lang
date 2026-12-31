#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprOptional host is function-scope.

`grammar/ExprOptional.type.ct` kept the one `ExprOptionalHost` instance in the
file-scope value definition `static struct ExprOptionalHost g_expr_optional;`
(D-117 (b), register row
`selfhost/ct-ast/grammar/ExprOptional.type.ct:123 g_expr_optional`).  Stage II
moves the holding slot into a function-local
`static struct ExprOptionalHost` inside the existing `ExprOptionalHost::get()`
accessor and deletes the file-scope definition.  `--class b` drops
120 -> 119 with no new file-scope data, no new (a) value, no new type/field,
and no method added to `ExprOptionalHost` (its type-cap row stays host/1/8:
1 field + 6 trait instance methods + the existing get()/trait_inst_spell).

`ExprOptionalHost` has a trait impl, so the generated C has a trait-vptr static
initialiser.  The emitter's `emit_vptr_stmts` path already initialises the
function-local static of `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
`match_host`, and the stage II host slices; this slice relies on the same
path, verified by the two-round seed re-sign and `check-seed`.

The checker pins: no retired `g_expr_optional` name in the code, no file-scope
data and no file-scope type in the unit, exactly one `ExprOptionalHost::get()`
returning its single function-local static `ExprOptionalHost`, no extra static
method on `impl ExprOptionalHost` (get + trait_inst_spell only), no static
method called through an instance handle (D-116), and the 6 `ExprOptional` /
`ExprTraitInst` instance methods intact (no static method added to the trait
impls).

Usage:
  python3 tools/exproptional_state_check.py --check
  python3 tools/exproptional_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprOptional.type.ct")
ACCESSOR = "get"
HOLDER = "ExprOptionalHost"
STATICS = ["get", "trait_inst_spell"]
METHODS = [
    "opt_suffix_kind", "opt_result_ok", "opt_field", "opt_subscript",
    "opt_lvalue_check", "parse_trait_inst_type",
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
    """Return the list of shape failures for one ExprOptionalHost unit source."""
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
    if re.search(r"\bg_expr_optional\b", code):
        fails.append("the retired g_expr_optional name is still in the code")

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

    ops = _impl_body(code, r"\b(?:impl|methods)\s+ExprOptional\s+for\s+" + HOLDER)
    inst = _impl_body(code, r"\b(?:impl|methods)\s+ExprTraitInst\s+for\s+" + HOLDER)
    if ops is None or inst is None:
        fails.append("expected impl ExprOptional and impl ExprTraitInst for "
                     + HOLDER)
    else:
        found = re.findall(r"(?m)^[ \t]+int\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
                           ops)
        found += re.findall(r"(?m)^[ \t]+int\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
                            inst)
        if sorted(found) != sorted(METHODS):
            fails.append("ExprOptional/ExprTraitInst instance methods changed: "
                         "%s" % found)
        if re.search(r"\bstatic\s+int\s+[A-Za-z_][A-Za-z0-9_]*\s*\(", ops):
            fails.append("a static method was added to impl ExprOptional")
        if re.search(r"\bstatic\s+int\s+[A-Za-z_][A-Za-z0-9_]*\s*\(", inst):
            fails.append("a static method was added to impl ExprTraitInst")

    return fails


def _positive():
    methods = "\n".join(
        "    int %s(void)\n    {\n        return 0;\n    }" % name
        for name in METHODS[:-1])
    return """
impl ExprOptionalHost {
    pub static struct ExprOptionalHost *get()
    {
        static struct ExprOptionalHost expr_optional_session;
        return &expr_optional_session;
    }
    pub static const char *trait_inst_spell(const char *tname, int nargs,
                                            char **args)
    {
        return tname;
    }
}
impl ExprOptional for ExprOptionalHost {
%s
}
impl ExprTraitInst for ExprOptionalHost {
    int parse_trait_inst_type(char *out, int cap)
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
         POSITIVE.replace("        static struct ExprOptionalHost expr_optional_session;\n"
                          "        return &expr_optional_session;",
                          "        return &g_expr_optional;")
         .replace("impl ExprOptionalHost {",
                  "static struct ExprOptionalHost g_expr_optional;\n"
                  "impl ExprOptionalHost {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_optional_session;",
                          "return &g_expr_optional;"),
         False)
    case("no_local_store",
         POSITIVE.replace("        static struct ExprOptionalHost expr_optional_session;\n"
                          "        return &expr_optional_session;",
                          "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct ExprOptionalHost expr_optional_session;",
                          "static struct ExprOptionalHost *expr_optional_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &expr_optional_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprOptionalHost *get()",
                          "pub static struct ExprOptionalHost *getter()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_optional_session;",
                          "        expr_optional_session->foo();\n"
                          "        return &expr_optional_session;"),
         False)
    case("extra_static_method",
         POSITIVE.replace("impl ExprOptionalHost {\n",
                          "impl ExprOptionalHost {\n"
                          "    pub static struct ExprOptionalHost *other(void)\n"
                          "    {\n"
                          "        static struct ExprOptionalHost other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("helper_removed",
         POSITIVE.replace("    pub static const char *trait_inst_spell(const char *tname, int nargs,\n"
                          "                                            char **args)\n"
                          "    {\n"
                          "        return tname;\n"
                          "    }\n", ""),
         False)
    case("type_definition_added",
         POSITIVE.replace("impl ExprOptionalHost {",
                          "pub struct ExprOptionalHost {\n    int x;\n}\n"
                          "impl ExprOptionalHost {", 1),
         False)
    case("method_removed",
         POSITIVE.replace("    int opt_suffix_kind(void)\n"
                          "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ExprOptional for ExprOptionalHost {\n",
                          "impl ExprOptional for ExprOptionalHost {\n"
                          "    static int helper(void) { return 0; }\n"),
         False)

    if failures:
        for f in failures:
            print("exproptional_state_check selftest: FAIL: " + f)
        return 1
    print("exproptional_state_check selftest: ok (13 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "wrong accessor, instance-handle call, extra static method, helper "
          "removed, type definition added, method removed, static method added)")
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
        print("exproptional_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exproptional_state_check: FAIL: " + f)
        return 1
    print("exproptional_state_check: ok (no file-scope data in %s; "
          "ExprOptionalHost::get() returns the one function-local static "
          "ExprOptionalHost; the 6 ExprOptional/ExprTraitInst instance methods "
          "remain)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
