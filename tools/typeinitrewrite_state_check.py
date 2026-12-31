#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the TypeInitRewriteNs host is function-scope.

`semantics/TypeInitRewrite.type.ct` kept the one `TypeInitRewriteNs` instance
in the file-scope value definition
`static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;` (D-117 (b), register
row `selfhost/ct-ast/semantics/TypeInitRewrite.type.ct:47 g_ct_TypeInitRewriteNs`).
Stage II moves the holding slot into a function-local
`static struct TypeInitRewriteNs` inside the existing `TypeInitRewriteNs::get()`
factory and deletes the file-scope definition.  `--class b` drops 111 -> 110
with no new file-scope data, no new (a) value, no new type/field, no new method
and no `char *`/goto.

`TypeInitRewriteNs` carries ONE trait impl
(`impl ct_TypeInitRewriteOps for TypeInitRewriteNs`, the single instance method
`tc_needs_init_rec`), so the generated C carries the `__semantics_...` trait
vptr static initialiser; the method that calls it through a
`struct TypeInitRewriteNs *` is `tc_needs_init`.  The emitter's
`emit_vptr_stmts` path already initialises the function-local static of
`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II
host slices (`Cache`, `Memory`); this slice relies on the same path, verified
by the two-round seed re-sign, `check-seed` and the type-init fixtures.

`TypeInitRewriteNs::get()` is the accessor the unit's own static helper
`tc_needs_init` calls (`struct TypeInitRewriteNs *ns = TypeInitRewriteNs::get();`
then `ns->tc_needs_init_rec(self_, type);`); its name, signature and visibility
are unchanged (no new get()/method).  The six `impl TypeInitRewriteNs` blocks
keep their seven static members (`get`, `tc_needs_init`,
`tc_type_has_array_init`, `tc_init_item_text`, `tc_rewrite_init_names`,
`init_text_reserve`, `tc_rewrite_init_text`), the trait method stays an
instance method (D-116: no static method called through an instance handle),
the anchor `TypeInitRewrite` keeps its one `int unused` field and has no impl,
and `g_pkg`/`g_pat` are untouched.

The checker pins: no `g_ct_TypeInitRewriteNs` name left in the code (a comment
may still name it as history), the unit has no file-scope data definition left
at all, exactly one `TypeInitRewriteNs::get()` returning its single
function-local static `TypeInitRewriteNs`, the enclosing impl block keeps
exactly `get` + `tc_needs_init`, all six namespace impl blocks keep exactly
the seven statics, the trait impl keeps the one instance method and no static,
the two unit types and the anchor's field are unchanged.

Usage:
  python3 tools/typeinitrewrite_state_check.py --check
  python3 tools/typeinitrewrite_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "semantics", "TypeInitRewrite.type.ct")
HOLDER = "TypeInitRewriteNs"
ACCESSOR = "get"
SESSION = "type_init_rewrite_session"
RETIRED = "g_ct_TypeInitRewriteNs"
TRAIT = "ct_TypeInitRewriteOps"
ANCHOR = "TypeInitRewrite"
# The two file-scope struct types of the unit.
UNIT_TYPES = ["TypeInitRewrite", "TypeInitRewriteNs"]
# `struct TypeInitRewrite` anchor: exactly one placeholder declarator.
ANCHOR_FIELDS = ["unused"]
# `impl TypeInitRewriteNs`: six blocks, seven static members (get() first).
NS_IMPLS = 6
STATICS = ["get", "tc_needs_init", "tc_type_has_array_init",
           "tc_init_item_text", "tc_rewrite_init_names",
           "init_text_reserve", "tc_rewrite_init_text"]
# The impl block that carries get() also carries tc_needs_init.
FACTORY_STATICS = ["get", "tc_needs_init"]
# `impl ct_TypeInitRewriteOps for TypeInitRewriteNs`: one instance method.
TRAIT_METHODS = ["tc_needs_init_rec"]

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
# is written multi-line, on one line, or at column zero (this unit's trait
# impl and namespace blocks are unindented).  A `static` member never matches.
_MEMBER_RE = (r"(?m)^[ \t]*(?:pub[ \t]+)?"
              r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]*\*[ \t]*"
              r"|void[ \t]+|int[ \t]+|unsigned[ \t]+long[ \t]+"
              r"|struct[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*\*[ \t]*)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")


def _methods(body):
    """Member definitions at impl-body top level (instance methods)."""
    out = []
    for m in re.finditer(_MEMBER_RE, body):
        if m.group("a") not in out:
            out.append(m.group("a"))
    return out


def _ns_bodies(code):
    """Every `impl TypeInitRewriteNs { ... }` body, in source order."""
    out = []
    for m in re.finditer(r"\b(?:impl|methods)\s+" + HOLDER + r"\s*\{", code):
        out.append(_brace_body(code, m.end() - 1))
    return out


def _factory_body(code, at):
    """The `impl TypeInitRewriteNs { ... }` body whose block opens at/after `at`."""
    start = code.rfind("{", 0, at)
    if start < 0:
        return None
    return _brace_body(code, start)


def check_source(src):
    """Return the list of shape failures for one TypeInitRewrite unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != sorted(UNIT_TYPES):
        fails.append("the unit file-scope types are %s, expected %s"
                     % (sorted(structs), sorted(UNIT_TYPES)))
    if HOLDER in structs and len(structs[HOLDER][1]) != 0:
        fails.append("%s has %d fields, expected zero (%s)"
                     % (HOLDER, len(structs[HOLDER][1]),
                        " ".join(structs[HOLDER][1])))
    if ANCHOR in structs:
        heads = structs[ANCHOR][1]
        if len(heads) != len(ANCHOR_FIELDS):
            fails.append("%s field count is %d, expected %d (%s)"
                         % (ANCHOR, len(heads), len(ANCHOR_FIELDS),
                            " ".join(heads)))
        names = []
        for head in heads:
            m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", head)
            if m:
                names.append(m.group(1))
        for name in ANCHOR_FIELDS:
            if names.count(name) != 1:
                fails.append("%s lost its %s declarator" % (ANCHOR, name))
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
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)
        if re.search(r"[A-Za-z_][A-Za-z0-9_]*\s*->\s*[A-Za-z_]", body):
            fails.append("%s() dereferences an instance handle" % ACCESSOR)
        factory = _factory_body(code, definitions[0].start())
        if factory is None:
            fails.append("the %s::%s() factory block was not found"
                         % (HOLDER, ACCESSOR))
        else:
            names = _statics(factory)
            if sorted(names) != sorted(FACTORY_STATICS):
                fails.append("the factory impl %s static methods are %s, "
                             "expected exactly %s"
                             % (HOLDER, names, FACTORY_STATICS))
            inst = _methods(factory)
            if inst:
                fails.append("the factory impl %s gained instance members: %s"
                             % (HOLDER, inst))

    bodies = _ns_bodies(code)
    if len(bodies) != NS_IMPLS:
        fails.append("expected %d impl %s blocks, found %d"
                     % (NS_IMPLS, HOLDER, len(bodies)))
    else:
        found = []
        for body in bodies:
            found.extend(_statics(body))
            inst = _methods(body)
            if inst:
                fails.append("impl %s gained instance members: %s"
                             % (HOLDER, inst))
        if sorted(found) != sorted(STATICS):
            fails.append("impl %s static members changed: %s"
                         % (HOLDER, sorted(found)))

    trait_body = _impl_body(code, r"\b(?:impl|methods)\s+" + TRAIT + r"\s+for\s+"
                            + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl %s for %s" % (TRAIT, HOLDER))
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(TRAIT_METHODS):
            fails.append("impl %s for %s instance methods changed: %s"
                         % (TRAIT, HOLDER, found))
        if re.search(r"(?m)^[ \t]*(?:pub\s+)?static\s[^\n;{}]*\([^;{}]*\)\s*\{",
                     trait_body):
            fails.append("a static method was added to impl %s for %s"
                         % (TRAIT, HOLDER))

    trait_decl = _impl_body(code, r"\bpub\s+trait\s+" + TRAIT)
    if trait_decl is None:
        fails.append("expected trait " + TRAIT)
    elif not re.search(r"\bint\s+tc_needs_init_rec\s*\(", trait_decl):
        fails.append("trait %s lost tc_needs_init_rec" % TRAIT)

    if re.search(r"\b(?:impl|methods)\s+" + ANCHOR + r"\s*\{", code):
        fails.append("the %s anchor gained an impl block" % ANCHOR)

    return fails


def _positive():
    helpers = ["tc_type_has_array_init", "tc_init_item_text",
               "tc_rewrite_init_names", "tc_rewrite_init_text"]
    blocks = []
    blocks.append("""impl TypeInitRewriteNs {
    pub static struct TypeInitRewriteNs *get()
    {
        static struct TypeInitRewriteNs type_init_rewrite_session;
        return &type_init_rewrite_session;
    }

    pub static int tc_needs_init(struct TypeCheck *self_, const char *type)
    {
        struct TypeInitRewriteNs *ns = TypeInitRewriteNs::get();
        return ns->tc_needs_init_rec(self_, type);
    }
}""")
    for name in helpers:
        blocks.append("""impl TypeInitRewriteNs {
pub static int %s(struct TypeCheck *self_, const char *type)
    {
        (void)self_;
        (void)type;
        return 0;
    }
}""" % name)
    blocks.append("""impl TypeInitRewriteNs {
static int init_text_reserve(char **buf, int *cap, int need)
{
    (void)buf;
    (void)cap;
    (void)need;
    return 0;
}
}""")
    return """
namespace semantics;
pub trait ct_TypeInitRewriteOps {
    int tc_needs_init_rec(struct TypeCheck *self_, const char *type);
}

pub struct TypeInitRewriteNs {
} use ct_TypeInitRewriteOps;

%s

pub struct TypeInitRewrite {
    int unused;
}

impl ct_TypeInitRewriteOps for TypeInitRewriteNs {
int tc_needs_init_rec(struct TypeCheck *self_, const char *type)
    {
        (void)self_;
        (void)type;
        return 0;
    }
}

%s
""" % (blocks[0], "\n\n".join(blocks[1:]))


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct TypeInitRewriteNs type_init_rewrite_session;\n"
             "        return &type_init_rewrite_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_ct_TypeInitRewriteNs;")
         .replace("pub struct TypeInitRewriteNs {",
                  "static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;\n"
                  "pub struct TypeInitRewriteNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &type_init_rewrite_session;",
                          "return &g_ct_TypeInitRewriteNs;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("namespace semantics;",
                          "/* retired g_ct_TypeInitRewriteNs */\nnamespace semantics;"),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct TypeInitRewriteNs type_init_rewrite_session;",
                          "static struct TypeInitRewriteNs *type_init_rewrite_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace("        return &type_init_rewrite_session;",
                          "        static struct TypeInitRewriteNs other;\n"
                          "        return &type_init_rewrite_session;"),
         False)
    case("wrong_return",
         POSITIVE.replace("return &type_init_rewrite_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct TypeInitRewriteNs *get()",
                          "pub static struct TypeInitRewriteNs *fetch()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &type_init_rewrite_session;",
                          "        type_init_rewrite_session->tc_needs_init(0, 0);\n"
                          "        return &type_init_rewrite_session;"),
         False)
    case("extra_ns_static",
         POSITIVE.replace("impl TypeInitRewriteNs {\n",
                          "impl TypeInitRewriteNs {\n"
                          "    static int extra_helper(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("ns_static_removed",
         POSITIVE.replace(
             "pub static int tc_rewrite_init_text(",
             "pub static int tc_rewrite_init_text_v2("),
         False)
    case("ns_impl_removed",
         POSITIVE.replace("""
impl TypeInitRewriteNs {
pub static int tc_rewrite_init_text(struct TypeCheck *self_, const char *type)
    {
        (void)self_;
        (void)type;
        return 0;
    }
}""", ""),
         False)
    case("trait_method_removed",
         POSITIVE.replace(
             """impl ct_TypeInitRewriteOps for TypeInitRewriteNs {
int tc_needs_init_rec(struct TypeCheck *self_, const char *type)
    {
        (void)self_;
        (void)type;
        return 0;
    }
}""",
             """impl ct_TypeInitRewriteOps for TypeInitRewriteNs {
}"""),
         False)
    case("trait_static_added",
         POSITIVE.replace("impl ct_TypeInitRewriteOps for TypeInitRewriteNs {\n",
                          "impl ct_TypeInitRewriteOps for TypeInitRewriteNs {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl ct_TypeInitRewriteOps for TypeInitRewriteNs {\n", ""),
         False)
    case("ns_field_added",
         POSITIVE.replace("pub struct TypeInitRewriteNs {\n}",
                          "pub struct TypeInitRewriteNs {\n    int extra;\n}"),
         False)
    case("anchor_field_renamed",
         POSITIVE.replace("    int unused;", "    int changed;"), False)
    case("anchor_impl_added",
         POSITIVE.replace("impl ct_TypeInitRewriteOps for TypeInitRewriteNs {",
                          "impl TypeInitRewrite {\n    static int extra(void)\n"
                          "    {\n        return 0;\n    }\n}\n\n"
                          "impl ct_TypeInitRewriteOps for TypeInitRewriteNs {"),
         False)
    case("second_unit_type",
         POSITIVE.replace("pub struct TypeInitRewriteNs {",
                          "pub struct ExtraKind {\n}\n"
                          "pub struct TypeInitRewriteNs {", 1),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("pub struct TypeInitRewriteNs {",
                          "static int g_extra_count;\n"
                          "pub struct TypeInitRewriteNs {", 1),
         False)
    case("trait_helper_removed",
         POSITIVE.replace(
             "pub trait ct_TypeInitRewriteOps {\n"
             "    int tc_needs_init_rec(struct TypeCheck *self_, const char *type);\n"
             "}",
             "pub trait ct_TypeInitRewriteOps {\n}"),
         False)
    case("get_without_pub",
         POSITIVE.replace("    pub static struct TypeInitRewriteNs *get()",
                          "    static struct TypeInitRewriteNs *get()"),
         False)
    case("get_with_void_ok",
         POSITIVE.replace("pub static struct TypeInitRewriteNs *get()",
                          "pub static struct TypeInitRewriteNs *get(void)"),
         True)

    if failures:
        for f in failures:
            print("typeinitrewrite_state_check selftest: FAIL: " + f)
        return 1
    print("typeinitrewrite_state_check selftest: ok (24 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong return, wrong "
          "accessor, instance-handle call, extra ns static, ns static removed, "
          "ns impl removed, trait method removed, trait static added, trait "
          "impl gone, ns field added, anchor field renamed, anchor impl added, "
          "second unit type, second file-scope value, trait helper removed, "
          "get() without pub, get() with void)")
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
        print("typeinitrewrite_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("typeinitrewrite_state_check: FAIL: " + f)
        return 1
    print("typeinitrewrite_state_check: ok (no g_ct_TypeInitRewriteNs in %s; "
          "the unit has no file-scope data left; TypeInitRewriteNs::get() "
          "returns the one function-local static TypeInitRewriteNs; the six "
          "namespace impl blocks keep their seven statics, the trait impl "
          "keeps its one instance method and the TypeInitRewrite anchor keeps "
          "its int unused field)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
