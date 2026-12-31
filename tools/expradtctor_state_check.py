#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ExprAdtCtor host is function-scope.

`grammar/ExprAdtCtor.h.ct` kept the one `ExprAdtCtor` instance in the
file-scope value definition `static struct ExprAdtCtor g_expr_adt_ctor;`
(D-117 (b), register row `selfhost/ct-ast/grammar/ExprAdtCtor.h.ct:48
g_expr_adt_ctor`).  Stage II deletes that definition and holds the same
process-lifetime instance in a function-local `static struct ExprAdtCtor`
inside the existing `ExprAdtCtor::get()` accessor.  `--class b` drops
107 -> 106 with no new file-scope data, no new (a) value, no new type/field,
no new method and no `char *`/goto.

`ExprAdtCtor` is a one-field (`struct Expr *e`) type with ONE trait impl,
`impl ExprNew for ExprAdtCtor` (the five instance methods `Box_member_deref`,
`new_ahead`, `parse_new_expr`, `adt_ctor_ahead`, `parse_adt_ctor`), so the
generated C carries the `__grammar_exprnew_vptr` trait-vptr static
initialiser.  The emitter's `emit_vptr_stmts` path already initialises the
function-local static of `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
`match_host` and the stage II host slices; this slice relies on the same path,
verified by the two-round seed re-sign, `check-seed` and the ADT-constructor
behaviour fixtures.

`ExprAdtCtor::get()` is the accessor `Expr.h.ct:7945` calls
(`g_expr.slices.adt_ctor = ExprAdtCtor::get();`); its name, signature and
visibility are unchanged and it stays the only member of `impl ExprAdtCtor`
(no new get()/method).  The five `ExprNew` trait methods stay instance methods
(D-116: no static method called through an instance handle), `ExprAdtCtor`
keeps its single `e` field in ExprCore.type.ct and its `use ExprNew;`, and
`g_pkg` / `g_pat` are untouched.

The checker pins: no `g_expr_adt_ctor` name left in the code, the unit has no
file-scope data definition left at all, exactly one `ExprAdtCtor::get()`
returning its single function-local static `ExprAdtCtor`
(`expr_adt_ctor_session`), `impl ExprAdtCtor` unchanged (get only, no instance
member, no static member added), the five `ExprNew` trait-impl instance
methods intact, the trait impl kept as the only trait impl for the host, the
host's one `e` field and its `use ExprNew;`, and no extra file-scope type in
the accessor unit.

Usage:
  python3 tools/expradtctor_state_check.py --check
  python3 tools/expradtctor_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ExprAdtCtor.h.ct")
HOST_SOURCE = os.path.join("selfhost", "ct-ast", "grammar", "ExprCore.type.ct")
HOLDER = "ExprAdtCtor"
ACCESSOR = "get"
SESSION = "expr_adt_ctor_session"
RETIRED = "g_expr_adt_ctor"
# `impl ExprAdtCtor`: get() only.
FACTORY_METHODS = ["get"]
# `impl ExprNew for ExprAdtCtor`: five trait instance methods.
METHODS = ["Box_member_deref", "new_ahead", "parse_new_expr",
           "adt_ctor_ahead", "parse_adt_ctor"]
# `struct ExprAdtCtor`: one declarator, unchanged.
HOST_FIELDS = ["e"]
TRAIT = "ExprNew"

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


def _impl_bodies(code, header):
    """Every body of the `header { ... }` blocks."""
    return [_brace_body(code, m.end() - 1)
            for m in re.finditer(header + r"\s*\{", code)]


def _statics(body):
    names = re.findall(
        r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
        r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", body)
    return names


# One member definition at impl-body top level: an instance method, whether it
# is written multi-line (`    int name(`) or on one line
# (`pub const char *name(`).  A `static` member never matches.
_MEMBER_RE = (r"(?m)^[ \t]*(?:pub[ \t]+)?"
              r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+|int[ \t]+"
              r"|unsigned[ \t]+long[ \t]+)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")
_PUB_MEMBER_RE = (r"(?m)^[ \t]*pub[ \t]+"
                  r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+"
                  r"|int[ \t]+|unsigned[ \t]+long[ \t]+)"
                  r"(?P<b>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")


def _methods(body):
    """Member definitions at impl-body top level (multi-line or one-line)."""
    out = []
    for rx, grp in ((_MEMBER_RE, "a"), (_PUB_MEMBER_RE, "b")):
        for m in re.finditer(rx, body):
            if m.group(grp) not in out:
                out.append(m.group(grp))
    return out


def check_source(src, host_src):
    """Return the list of shape failures for the ExprAdtCtor units."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)
    host_code = dg.preprocess(host_src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if structs:
        fails.append("the accessor unit gained file-scope types: %s"
                     % sorted(structs))
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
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
        else:
            if stores[0] != SESSION:
                fails.append("%s() function-local static is named %s, "
                             "expected %s" % (ACCESSOR, stores[0], SESSION))
            if not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                             body):
                fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)
        if re.search(r"[A-Za-z_][A-Za-z0-9_]*\s*->\s*[A-Za-z_]", body):
            fails.append("%s() dereferences an instance handle" % ACCESSOR)

    factory_blocks = _impl_bodies(code, r"\b(?:impl|methods)\s+" + HOLDER + r"\b")
    if len(factory_blocks) != 1:
        fails.append("expected exactly one impl %s block, found %d"
                     % (HOLDER, len(factory_blocks)))
    else:
        factory = factory_blocks[0]
        names = _statics(factory)
        if sorted(names) != sorted(FACTORY_METHODS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (HOLDER, names, FACTORY_METHODS))
        inst = _methods(factory)
        if inst:
            fails.append("impl %s gained instance members: %s" % (HOLDER, inst))

    trait_impls = list(re.finditer(
        r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\b[^\n{]*\bfor\s+" + HOLDER + r"\b",
        code))
    if len(trait_impls) != 1:
        fails.append("expected exactly one trait impl for %s, found %d"
                     % (HOLDER, len(trait_impls)))
    trait_re = (r"\b(?:impl|methods)\s+" + TRAIT + r"\s+for\s+" + HOLDER + r"\b")
    trait_body = _impl_body(code, trait_re)
    if trait_body is None:
        fails.append("expected impl %s for %s" % (TRAIT, HOLDER))
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(METHODS):
            fails.append("impl %s for %s instance methods changed: %s"
                         % (TRAIT, HOLDER, found))
        if re.search(r"(?m)^[ \t]*(?:pub\s+)?static\s[^\n;{}]*\([^;{}]*\)\s*\{",
                     trait_body):
            fails.append("a static method was added to impl %s for %s"
                         % (TRAIT, HOLDER))

    host_structs = dg._structs(host_src)
    if HOLDER not in host_structs:
        fails.append("the %s struct is missing from ExprCore.type.ct" % HOLDER)
    else:
        fields = host_structs[HOLDER][1]
        names = [re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*"
                           r"(?:\[[^\]]*\])?$", h) for h in fields]
        got = [m.group(1) for m in names if m]
        if got != HOST_FIELDS:
            fails.append("%s fields changed: %s, expected %s"
                         % (HOLDER, got, HOST_FIELDS))
        if not re.search(r"}\s*use\s+" + TRAIT + r"\s*;", host_code):
            fails.append("struct %s lost its use %s;" % (HOLDER, TRAIT))

    return fails


def _positive():
    return """
namespace grammar;

impl ExprAdtCtor {
    pub static struct ExprAdtCtor *get()
    {
        static struct ExprAdtCtor expr_adt_ctor_session;
        return &expr_adt_ctor_session;
    }
}

impl ExprNew for ExprAdtCtor {
    int Box_member_deref(int recv, int arrow, const char *fname, struct Pos srcpos, int *out)
    {
        (void)recv; (void)arrow; (void)fname; (void)srcpos; (void)out;
        return 0;
    }

    int new_ahead(void)
    {
        return 0;
    }

    int parse_new_expr(void)
    {
        return 0;
    }

    int adt_ctor_ahead()
    {
        return 0;
    }

    int parse_adt_ctor()
    {
        return 0;
    }
}
"""


POSITIVE = _positive()

HOST_POSITIVE = """
namespace grammar;

pub struct ExprAdtCtor {
    struct Expr *e;
} use ExprNew;
"""


def selftest():
    failures = []

    def case(name, src, host, want_ok):
        got = check_source(src, host)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct ExprAdtCtor expr_adt_ctor_session;\n"
             "        return &expr_adt_ctor_session;")
    case("positive", POSITIVE, HOST_POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_expr_adt_ctor;")
         .replace("impl ExprAdtCtor {",
                  "static struct ExprAdtCtor g_expr_adt_ctor;\n\n"
                  "impl ExprAdtCtor {", 1),
         HOST_POSITIVE, False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &expr_adt_ctor_session;",
                          "return &g_expr_adt_ctor;"),
         HOST_POSITIVE, False)
    case("legacy_name_comment_ok",
         POSITIVE.replace("impl ExprAdtCtor {",
                          "/* retired g_expr_adt_ctor: */\n"
                          "impl ExprAdtCtor {", 1),
         HOST_POSITIVE, True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         HOST_POSITIVE, False)
    case("handle_store",
         POSITIVE.replace("static struct ExprAdtCtor expr_adt_ctor_session;",
                          "static struct ExprAdtCtor *expr_adt_ctor_session;"),
         HOST_POSITIVE, False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &expr_adt_ctor_session;",
             "        static struct ExprAdtCtor other;\n"
             "        return &expr_adt_ctor_session;"),
         HOST_POSITIVE, False)
    case("wrong_session_name",
         POSITIVE.replace("expr_adt_ctor_session", "lexer_session"),
         HOST_POSITIVE, False)
    case("return_other",
         POSITIVE.replace("return &expr_adt_ctor_session;", "return 0;"),
         HOST_POSITIVE, False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct ExprAdtCtor *get()",
                          "pub static struct ExprAdtCtor *expr_adt_ctor()"),
         HOST_POSITIVE, False)
    case("instance_handle_call",
         POSITIVE.replace("        return &expr_adt_ctor_session;",
                          "        expr_adt_ctor_session->parse_new_expr();\n"
                          "        return &expr_adt_ctor_session;"),
         HOST_POSITIVE, False)
    case("extra_factory_method",
         POSITIVE.replace("impl ExprAdtCtor {\n",
                          "impl ExprAdtCtor {\n"
                          "    pub static struct ExprAdtCtor *make()\n"
                          "    {\n"
                          "        static struct ExprAdtCtor other;\n"
                          "        return &other;\n    }\n", 1),
         HOST_POSITIVE, False)
    case("factory_instance_member",
         POSITIVE.replace("impl ExprAdtCtor {\n",
                          "impl ExprAdtCtor {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         HOST_POSITIVE, False)
    case("method_removed",
         POSITIVE.replace(
             "    int parse_adt_ctor()\n    {\n        return 0;\n    }\n",
             ""),
         HOST_POSITIVE, False)
    case("static_method_added",
         POSITIVE.replace("impl ExprNew for ExprAdtCtor {\n",
                          "impl ExprNew for ExprAdtCtor {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         HOST_POSITIVE, False)
    case("trait_impl_gone",
         POSITIVE.replace("impl ExprNew for ExprAdtCtor {\n", ""),
         HOST_POSITIVE, False)
    case("second_trait_impl",
         POSITIVE + "\nimpl OtherOps for ExprAdtCtor {\n}\n",
         HOST_POSITIVE, False)
    case("host_field_dropped",
         POSITIVE, HOST_POSITIVE.replace("    struct Expr *e;\n", ""), False)
    case("host_field_added",
         POSITIVE,
         HOST_POSITIVE.replace("    struct Expr *e;\n",
                               "    struct Expr *e;\n    int extra;\n"),
         False)
    case("host_trait_use_dropped",
         POSITIVE,
         HOST_POSITIVE.replace("} use ExprNew;", "}"), False)
    case("second_file_scope_value",
         POSITIVE.replace("impl ExprAdtCtor {",
                          "static int g_extra_count;\n"
                          "impl ExprAdtCtor {", 1),
         HOST_POSITIVE, False)
    case("get_with_void",
         POSITIVE.replace("pub static struct ExprAdtCtor *get()",
                          "pub static struct ExprAdtCtor *get(void)"),
         HOST_POSITIVE, True)
    case("accessor_unit_type",
         POSITIVE.replace("impl ExprAdtCtor {",
                          "pub struct ExtraKind {\n}\n\n"
                          "impl ExprAdtCtor {", 1),
         HOST_POSITIVE, False)

    if failures:
        for f in failures:
            print("expradtctor_state_check selftest: FAIL: " + f)
        return 1
    print("expradtctor_state_check selftest: ok (23 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong session name, "
          "wrong return, wrong accessor, instance-handle call, extra factory "
          "method, factory instance member, method removed, static method "
          "added, trait impl gone, second trait impl, host field dropped/added, "
          "host use dropped, second file-scope value, get() with void, "
          "accessor unit type)")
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
    host_path = os.path.join(ROOT, HOST_SOURCE)
    for p in (path, host_path):
        if not os.path.isfile(p):
            print("expradtctor_state_check: no %s" % p, file=sys.stderr)
            return 2
    src = open(path, encoding="utf-8").read()
    host_src = open(host_path, encoding="utf-8").read()
    fails = check_source(src, host_src)
    if fails:
        for f in fails:
            print("expradtctor_state_check: FAIL: " + f)
        return 1
    print("expradtctor_state_check: ok (no g_expr_adt_ctor in %s; the unit "
          "has no file-scope data left; ExprAdtCtor::get() returns the one "
          "function-local static ExprAdtCtor; ExprAdtCtor keeps its one e "
          "field and get() stays the only impl ExprAdtCtor member; the five "
          "ExprNew trait methods stay instance methods)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
