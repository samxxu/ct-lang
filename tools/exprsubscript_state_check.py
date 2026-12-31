#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprSubscriptHost host is function-scope.

`grammar/ExprSubscript.type.ct` kept the one `ExprSubscriptHost` instance in
the file-scope value definition
`static struct ExprSubscriptHost g_expr_subscript;` (D-117 (b), register
row `selfhost/ct-ast/grammar/ExprSubscript.type.ct:133 g_expr_subscript`).
Stage II moves the holding slot into a function-local
`static struct ExprSubscriptHost` inside the existing
`ExprSubscriptNs::host()` accessor and deletes the file-scope definition.
`--class b` drops 116 -> 115 with no new file-scope data, no new (a) value, no
new type/field, and no method added to `ExprSubscriptHost` (its type-cap row
keeps its 7 trait instance methods) and no method added to `ExprSubscriptNs`
(host + the 9 pure `ci_*` helpers stay exactly 10).

`ExprSubscriptHost` carries ONE trait impl
(`impl ExprSubscript for ExprSubscriptHost`), so the generated C carries the
`__grammar_exprsubscript_vptr` trait-vptr static initialiser.  The emitter's
`emit_vptr_stmts` path already initialises the function-local static of
`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II host
slices (one, two and three vptr types); this slice relies on the same path,
verified by the two-round seed re-sign and `check-seed`.

The checker pins: no retired `g_expr_subscript` name in the code, no
file-scope data in the unit (the zero-field `ExprSubscriptNs` and
`ExprSubscriptLookupNs` types stay, they are not file-scope data), exactly one
`ExprSubscriptNs::host()` returning its single function-local static
`ExprSubscriptHost`, the `ExprSubscriptNs` method set unchanged (host + the 9
`ci_*` helpers, all static members), the `ExprSubscriptLookupNs` helper set
unchanged, no static method called through an instance handle (D-116), the 7
`ExprSubscript` instance methods intact, and the host trait impl kept.

Usage:
  python3 tools/exprsubscript_state_check.py --check
  python3 tools/exprsubscript_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprSubscript.type.ct")
NS = "ExprSubscriptNs"
LOOKUP_NS = "ExprSubscriptLookupNs"
ACCESSOR = "host"
HOLDER = "ExprSubscriptHost"
# D-028's nine CI_* helpers all take the `struct Expr *host` first parameter
# and stay static pure members (see oo-type-spec ExprSubscriptNs row).
NS_METHODS = ["host", "ci_param_count", "ci_subst_type", "ci_param_type",
              "ci_is_private", "ci_collect", "ci_signature_text",
              "ci_candidates_text", "ci_emit_failure", "ci_probe"]
NS_STATICS = NS_METHODS
LOOKUP_METHODS = ["ckf_builtin_base", "ckf_is_adt", "ckf_receiver_ok",
                  "ckf_candidates_text"]
# `impl ExprSubscript for ExprSubscriptHost`: 3 `const char *` + 4 `int`
# instance methods (the trait surface; no accessor added).
METHODS = [
    "custom_index_label_text", "custom_index_label", "custom_index_method",
    "iface_index_method", "custom_index_write_form", "custom_index_suffix",
    "const_key_fold",
]

_DG09 = None

# An instance method of a trait impl: most return `int`; `custom_index_label_text`
# / `custom_index_suffix` return `const char *` and are instance methods too.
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


def _ns_statics(accessor):
    names = re.findall(
        r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
        r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", accessor)
    return names


def check_source(src):
    """Return the list of shape failures for one ExprSubscript unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != sorted([NS, LOOKUP_NS]):
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), sorted([NS, LOOKUP_NS])))
    else:
        for name in (NS, LOOKUP_NS):
            if structs[name][1]:
                fails.append("%s gained fields: %s" % (name, structs[name][1]))
    if re.search(r"\bg_expr_subscript\b", code):
        fails.append("the retired g_expr_subscript name is still in the code")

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

    accessor = _impl_body(code, r"\b(?:impl|methods)\s+" + NS + r"\b")
    if accessor is None:
        fails.append("expected exactly one impl %s block" % NS)
    else:
        names = _ns_statics(accessor)
        if sorted(names) != sorted(NS_STATICS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (NS, names, NS_STATICS))
        inst = re.findall(
            r"(?m)^[ \t]*(?:pub\s+)?(?:int|const\s+char\s*\*|void)\s*"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", accessor)
        if inst:
            fails.append("impl %s gained instance members: %s" % (NS, inst))

    lookup = _impl_body(code, r"\b(?:impl|methods)\s+" + LOOKUP_NS + r"\b")
    if lookup is None:
        fails.append("expected exactly one impl %s block" % LOOKUP_NS)
    else:
        names = _ns_statics(lookup)
        if sorted(names) != sorted(LOOKUP_METHODS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (LOOKUP_NS, names, LOOKUP_METHODS))

    trait_body = _impl_body(
        code, r"\b(?:impl|methods)\s+ExprSubscript\s+for\s+" + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl ExprSubscript for " + HOLDER)
    else:
        found = re.findall(METHOD_RE, trait_body)
        # keep the declaration order of METHODS for the comparison only
        if sorted(found) != sorted(METHODS):
            fails.append("impl ExprSubscript for %s instance methods changed: "
                         "%s" % (HOLDER, found))
        if re.search(STATIC_METHOD_RE, trait_body):
            fails.append("a static method was added to impl ExprSubscript for "
                         + HOLDER)

    return fails


def _positive():
    ns_body = "\n".join(
        "    pub static int %s(struct Expr *host)\n    {\n"
        "        (void)host;\n        return 0;\n    }" % n
        for n in NS_METHODS[1:])
    lookup_body = "\n".join(
        "    pub static int %s(const char *base)\n    {\n"
        "        (void)base;\n        return 0;\n    }" % n
        for n in LOOKUP_METHODS)
    trait_body = "\n".join(
        "    %s %s(void)\n    {\n        return 0;\n    }"
        % ("const char *" if n in ("custom_index_label_text",
                                   "custom_index_suffix") else "int", n)
        for n in METHODS)
    return """
pub struct ExprSubscriptNs {
}
impl ExprSubscriptNs {
    pub static struct ExprSubscriptHost *host()
    {
        static struct ExprSubscriptHost expr_subscript_session;
        return &expr_subscript_session;
    }
%s
}
pub struct ExprSubscriptLookupNs {
}
impl ExprSubscriptLookupNs {
%s
}
impl ExprSubscript for ExprSubscriptHost {
%s
}
""" % (ns_body, lookup_body, trait_body)


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct ExprSubscriptHost expr_subscript_session;\n"
             "        return &expr_subscript_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(
             STORE, "        return &g_expr_subscript;")
         .replace("pub struct ExprSubscriptNs {",
                  "static struct ExprSubscriptHost g_expr_subscript;\n"
                  "pub struct ExprSubscriptNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_subscript_session;",
                          "return &g_expr_subscript;"),
         False)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace(
             "static struct ExprSubscriptHost expr_subscript_session;",
             "static struct ExprSubscriptHost *expr_subscript_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &expr_subscript_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprSubscriptHost *host()",
                          "pub static struct ExprSubscriptHost *get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_subscript_session;",
                          "        expr_subscript_session->foo();\n"
                          "        return &expr_subscript_session;"),
         False)
    case("extra_ns_method",
         POSITIVE.replace("impl ExprSubscriptNs {\n",
                          "impl ExprSubscriptNs {\n"
                          "    pub static struct ExprSubscriptHost *get()\n"
                          "    {\n"
                          "        static struct ExprSubscriptHost other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("ns_helper_removed",
         POSITIVE.replace(
             "    pub static int ci_probe(struct Expr *host)\n"
             "    {\n        (void)host;\n        return 0;\n    }\n", ""),
         False)
    case("ns_helper_retired",
         POSITIVE.replace(
             "    pub static int ci_param_count(struct Expr *host)\n"
             "    {\n        (void)host;\n        return 0;\n    }\n",
             "    pub int ci_param_count(struct Expr *host)\n"
             "    {\n        (void)host;\n        return 0;\n    }\n"),
         False)
    case("ns_helper_instance",
         POSITIVE.replace("impl ExprSubscriptNs {\n",
                          "impl ExprSubscriptNs {\n"
                          "    int ci_extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("lookup_helper_removed",
         POSITIVE.replace(
             "    pub static int ckf_candidates_text(const char *base)\n"
             "    {\n        (void)base;\n        return 0;\n    }\n", ""),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    int const_key_fold(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("label_text_removed",
         POSITIVE.replace(
             "    const char * custom_index_label_text(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ExprSubscript for ExprSubscriptHost {\n",
                          "impl ExprSubscript for ExprSubscriptHost {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("ns_field_added",
         POSITIVE.replace("pub struct ExprSubscriptNs {\n}",
                          "pub struct ExprSubscriptNs {\n    int x;\n}"),
         False)
    case("lookup_ns_field_added",
         POSITIVE.replace("pub struct ExprSubscriptLookupNs {\n}",
                          "pub struct ExprSubscriptLookupNs {\n    int x;\n}"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace(
             "impl ExprSubscript for ExprSubscriptHost {\n", ""),
         False)

    if failures:
        for f in failures:
            print("exprsubscript_state_check selftest: FAIL: " + f)
        return 1
    print("exprsubscript_state_check selftest: ok (19 cases: positive, "
          "file-scope value, legacy name, no local store, handle store, wrong "
          "return, wrong accessor, instance-handle call, extra ns method, ns "
          "helper removed/retired/instance, lookup helper removed, method "
          "removed, label_text removed, static method added, ns field added, "
          "lookup ns field added, trait impl gone)")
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
        print("exprsubscript_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprsubscript_state_check: FAIL: " + f)
        return 1
    print("exprsubscript_state_check: ok (no file-scope data in %s; "
          "ExprSubscriptNs::host() returns the one function-local static "
          "ExprSubscriptHost; the 7 ExprSubscript instance methods and the 10 "
          "ExprSubscriptNs / 4 ExprSubscriptLookupNs static members remain)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
