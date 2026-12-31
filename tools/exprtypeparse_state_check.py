#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprTypeParseHost host is function-scope.

`grammar/ExprTypeParse.type.ct` kept the one `ExprTypeParseHost` instance in
the file-scope value definition
`static struct ExprTypeParseHost g_expr_type_parse;` (D-117 (b), register
row `selfhost/ct-ast/grammar/ExprTypeParse.type.ct:139 g_expr_type_parse`).
Stage II moves the holding slot into a function-local
`static struct ExprTypeParseHost` inside the existing
`ExprTypeParseNs::host()` accessor and deletes the file-scope definition.
`--class b` drops 115 -> 114 with no new file-scope data, no new (a) value, no
new type/field, and no method added to `ExprTypeParseNs` (host + the 2 pure
spelling helpers stay exactly 3 static members).

`ExprTypeParseHost` carries ONE trait impl
(`impl ExprTypeParse for ExprTypeParseHost`), so the generated C carries the
`__grammar_exprtypeparse_vptr` trait-vptr static initialiser.  The emitter's
`emit_vptr_stmts` path already initialises the function-local static of
`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II host
slices (one, two and three vptr types); this slice relies on the same path,
verified by the two-round seed re-sign and `check-seed`.

The unit keeps exactly one other file-scope data definition, the mutable
`static const char *g_expr_inst_override = 0;` (REF-3 O5b / R4-4, the shared
`My::Type` redirect owned by `Expr` per shared-state.tsv).  It is NOT part of
this slice and must stay exactly as it is: a slice that also retired it would
need its own D.

The checker pins: no retired `g_expr_type_parse` name in the code, the unit's
only file-scope data is that one `g_expr_inst_override` definition, exactly one
`ExprTypeParseNs::host()` returning its single function-local static
`ExprTypeParseHost`, the `ExprTypeParseNs` method set unchanged (host +
inst_spell + type_only_qualifiers, all static members), no static method called
through an instance handle (D-116), the 7 `ExprTypeParse` instance methods
intact, the host trait impl kept, and the `Expr`-unit methods of the same file
(the 12 members of its `impl Expr` block) untouched.

Usage:
  python3 tools/exprtypeparse_state_check.py --check
  python3 tools/exprtypeparse_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprTypeParse.type.ct")
NS = "ExprTypeParseNs"
HOLDER = "ExprTypeParseHost"
ACCESSOR = "host"
SESSION = "expr_type_parse_session"
# The shared `My::Type` redirect (REF-3 O5b / R4-4); out of this slice's scope.
KEEP = "g_expr_inst_override"
# `impl ExprTypeParseNs`: host() + the two stateless spelling helpers.
NS_METHODS = ["host", "inst_spell", "type_only_qualifiers"]
# `impl ExprTypeParse for ExprTypeParseHost`: the 7 trait instance methods.
METHODS = ["functor_type_ahead", "is_type_word", "type_append", "parse_type",
           "parse_type_text", "parse_inst_type", "parse_inst_type_text"]
# `impl Expr` in the same unit: the two type-name readers plus the ten type
# readers this file contributes to `Expr` (all instance methods, unchanged).
EXPR_METHODS = ["type_resolve_name", "type_resolve_token", "functor_ahead",
                "functor_arrow_on_line", "functor_params", "functor_parse",
                "tp_atomic", "tp_type_word", "tp_fnptr", "tp_align",
                "tp_qualified", "tp_ident_bare"]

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


def _statics(body):
    names = re.findall(
        r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
        r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", body)
    return names


# One member definition at impl-body top level: an instance method, whether it
# is written multi-line (`    int name(`) or on one line
# (`pub const char *name(`).  A `static` member never matches.
_MEMBER_RE = (r"(?m)^[ \t]+(?:pub[ \t]+)?"
              r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+|int[ \t]+)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")
_PUB_MEMBER_RE = (r"(?m)^[ \t]*pub[ \t]+"
                  r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+"
                  r"|int[ \t]+)(?P<b>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")


def _methods(body):
    """Member definitions at impl-body top level (multi-line or one-line)."""
    out = []
    for rx, grp in ((_MEMBER_RE, "a"), (_PUB_MEMBER_RE, "b")):
        for m in re.finditer(rx, body):
            if m.group(grp) not in out:
                out.append(m.group(grp))
    return out


def check_source(src):
    """Return the list of shape failures for one ExprTypeParse unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    others = [r for r in rows if r["name"] != KEEP]
    if others:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in others))
    kept = [r for r in rows if r["name"] == KEEP]
    if len(kept) != 1:
        fails.append("the unit's one kept file-scope definition %s is %d "
                     "(expected exactly 1, untouched)" % (KEEP, len(kept)))
    structs = dg._structs(src)
    if sorted(structs) != [NS]:
        fails.append("the unit file-scope types are %s, expected exactly [%s]"
                     % (sorted(structs), NS))
    elif structs[NS][1]:
        fails.append("%s gained fields: %s" % (NS, structs[NS][1]))
    if re.search(r"\bg_expr_type_parse\b", code):
        fails.append("the retired g_expr_type_parse name is still in the code")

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

    ns_body = _impl_body(code, r"\b(?:impl|methods)\s+" + NS + r"\b")
    if ns_body is None:
        fails.append("expected exactly one impl %s block" % NS)
    else:
        names = _statics(ns_body)
        if sorted(names) != sorted(NS_METHODS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (NS, names, NS_METHODS))
        inst = _methods(ns_body)
        if inst:
            fails.append("impl %s gained instance members: %s" % (NS, inst))

    trait_body = _impl_body(
        code, r"\b(?:impl|methods)\s+ExprTypeParse\s+for\s+" + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl ExprTypeParse for " + HOLDER)
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(METHODS):
            fails.append("impl ExprTypeParse for %s instance methods changed: "
                         "%s" % (HOLDER, found))
        if re.search(r"(?m)^[ \t]*(?:pub\s+)?static\s[^\n;{}]*\([^;{}]*\)\s*\{",
                     trait_body):
            fails.append("a static method was added to impl ExprTypeParse for "
                         + HOLDER)

    expr_body = _impl_body(code, r"\b(?:impl|methods)\s+Expr\b")
    if expr_body is None:
        fails.append("expected exactly one impl Expr block")
    else:
        found = _methods(expr_body)
        if sorted(found) != sorted(EXPR_METHODS):
            fails.append("impl Expr methods of the unit changed: %s" % found)

    return fails


def _positive():
    ns_body = "\n".join(
        "    pub static int %s(const char *s)\n    {\n"
        "        (void)s;\n        return 0;\n    }" % n
        for n in NS_METHODS[1:])
    trait_body = "\n".join(
        "    int %s(void)\n    {\n        return 0;\n    }" % n
        for n in METHODS)
    expr_body = "\n".join(
        "    pub const char *%s(const char *s)\n    {\n"
        "        return s;\n    }" % n
        for n in EXPR_METHODS)
    return """
static const char *g_expr_inst_override = 0;

pub struct ExprTypeParseNs {
}
impl ExprTypeParseNs {
    pub static struct ExprTypeParseHost *host()
    {
        static struct ExprTypeParseHost expr_type_parse_session;
        return &expr_type_parse_session;
    }
%s
}
impl ExprTypeParse for ExprTypeParseHost {
%s
}
impl Expr {
%s
}
""" % (ns_body, trait_body, expr_body)


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct ExprTypeParseHost expr_type_parse_session;\n"
             "        return &expr_type_parse_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_expr_type_parse;")
         .replace("pub struct ExprTypeParseNs {",
                  "static struct ExprTypeParseHost g_expr_type_parse;\n"
                  "pub struct ExprTypeParseNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_type_parse_session;",
                          "return &g_expr_type_parse;"),
         False)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace(
             "static struct ExprTypeParseHost expr_type_parse_session;",
             "static struct ExprTypeParseHost *expr_type_parse_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &expr_type_parse_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprTypeParseHost *host()",
                          "pub static struct ExprTypeParseHost *get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_type_parse_session;",
                          "        expr_type_parse_session->foo();\n"
                          "        return &expr_type_parse_session;"),
         False)
    case("extra_ns_method",
         POSITIVE.replace("impl ExprTypeParseNs {\n",
                          "impl ExprTypeParseNs {\n"
                          "    pub static struct ExprTypeParseHost *get()\n"
                          "    {\n"
                          "        static struct ExprTypeParseHost other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("ns_helper_removed",
         POSITIVE.replace(
             "    pub static int type_only_qualifiers(const char *s)\n"
             "    {\n        (void)s;\n        return 0;\n    }\n", ""),
         False)
    case("ns_helper_retired",
         POSITIVE.replace(
             "    pub static int inst_spell(const char *s)\n"
             "    {\n        (void)s;\n        return 0;\n    }\n",
             "    pub int inst_spell(const char *s)\n"
             "    {\n        (void)s;\n        return 0;\n    }\n"),
         False)
    case("ns_helper_instance",
         POSITIVE.replace("impl ExprTypeParseNs {\n",
                          "impl ExprTypeParseNs {\n"
                          "    int ci_extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    int parse_inst_type_text(void)\n"
             "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ExprTypeParse for ExprTypeParseHost {\n",
                          "impl ExprTypeParse for ExprTypeParseHost {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("ns_field_added",
         POSITIVE.replace("pub struct ExprTypeParseNs {\n}",
                          "pub struct ExprTypeParseNs {\n    int x;\n}"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl ExprTypeParse for ExprTypeParseHost {\n", ""),
         False)
    case("kept_global_gone",
         POSITIVE.replace("static const char *g_expr_inst_override = 0;\n", ""),
         False)
    case("kept_global_duplicated",
         POSITIVE.replace("static const char *g_expr_inst_override = 0;\n",
                          "static const char *g_expr_inst_override = 0;\n"
                          "static const char *g_expr_inst_override = 0;\n"),
         False)
    case("expr_method_removed",
         POSITIVE.replace(
             "    pub const char *type_resolve_token(const char *s)\n"
             "    {\n        return s;\n    }\n", ""),
         False)
    case("second_unit_type",
         POSITIVE.replace("pub struct ExprTypeParseNs {",
                          "pub struct ExtraNs {\n}\n"
                          "pub struct ExprTypeParseNs {", 1),
         False)

    if failures:
        for f in failures:
            print("exprtypeparse_state_check selftest: FAIL: " + f)
        return 1
    print("exprtypeparse_state_check selftest: ok (20 cases: positive, "
          "file-scope value, legacy name, no local store, handle store, wrong "
          "return, wrong accessor, instance-handle call, extra ns method, ns "
          "helper removed/retired/instance, method removed, static method "
          "added, ns field added, trait impl gone, kept global gone/duplicated, "
          "expr method removed, second unit type)")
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
        print("exprtypeparse_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprtypeparse_state_check: FAIL: " + f)
        return 1
    print("exprtypeparse_state_check: ok (no g_expr_type_parse in %s; the only "
          "file-scope data left is the out-of-scope %s; ExprTypeParseNs::host() "
          "returns the one function-local static ExprTypeParseHost; the 7 "
          "ExprTypeParse instance methods and the 3 ExprTypeParseNs static "
          "members remain)" % (TARGET, KEEP))
    return 0


if __name__ == "__main__":
    sys.exit(main())
