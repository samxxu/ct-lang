#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the UnitGraphNsRec host is function-scope.

`build/UnitGraph.type.ct` kept the one `UnitGraphNsRec` instance in the
file-scope value definition `static struct UnitGraphNsRec g_ct_UnitGraphNsRec;`
(D-117 (b), register row `selfhost/ct-ast/build/UnitGraph.type.ct:88
g_ct_UnitGraphNsRec`).  Stage II deletes that definition and holds the same
process-lifetime instance in a function-local `static struct UnitGraphNsRec`
inside the existing `UnitGraphNsRec::get()` accessor.  `--class b` drops
109 -> 108 with no new file-scope data, no new (a) value, no new type/field,
no new method and no `char *`/goto.

`UnitGraphNsRec` is a zero-field type with ONE trait impl
(`impl ct_UnitGraphNsRecOps for UnitGraphNsRec`, the single
`unitgraph_cache_order_rec` instance method), so the generated C carries the
`__build_ct_unitgraphnsrecops_vptr` trait-vptr static initialiser.  The
emitter's `emit_vptr_stmts` path already initialises the function-local static
of `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host` and the stage II
host slices; this slice relies on the same path, verified by the two-round
seed re-sign, `check-seed` and the build/cache behaviour fixtures.

`UnitGraphNsRec::get()` is the accessor `unitgraph_cache_order` calls; its
name, signature and visibility are unchanged and it stays the only member of
`impl UnitGraphNsRec` (no new get()/method).  The `ct_UnitGraphNsRecOps`
method stays an instance method (D-116: no static method called through an
instance handle), `UnitGraph` keeps its two static graph queries and its two
fields, and `UnitGraphNsRec` keeps zero fields.  `g_pkg` / `g_pat` are
untouched.

The checker pins: no `g_ct_UnitGraphNsRec` name left in the code, the unit has
no file-scope data definition left at all, exactly one `UnitGraphNsRec::get()`
returning its single function-local static `UnitGraphNsRec`, `impl
UnitGraphNsRec` unchanged (get only, no instance member, no static member
added), the two `impl UnitGraph` static queries intact, the one
`ct_UnitGraphNsRecOps` trait-impl instance method intact, the trait impl kept,
and the type layouts unchanged.

Usage:
  python3 tools/unitgraph_state_check.py --check
  python3 tools/unitgraph_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "build", "UnitGraph.type.ct")
HOLDER = "UnitGraphNsRec"
ACCESSOR = "get"
SESSION = "unit_graph_ns_rec_session"
RETIRED = "g_ct_UnitGraphNsRec"
# `impl UnitGraphNsRec`: get() only.
FACTORY_METHODS = ["get"]
# `impl UnitGraph`: the two static graph queries.
UNIT_GRAPH_METHODS = ["unitgraph_reaches", "unitgraph_cache_order"]
# `impl ct_UnitGraphNsRecOps for UnitGraphNsRec`: one trait instance method.
METHODS = ["unitgraph_cache_order_rec"]
# `struct UnitGraph`: two declarators, unchanged.
UNIT_GRAPH_FIELDS = ["units", "n"]
UNIT_TYPES = ["UnitGraph", "UnitGraphNsRec"]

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


def check_source(src):
    """Return the list of shape failures for one UnitGraph unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != UNIT_TYPES:
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), UNIT_TYPES))
    else:
        names = [re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", h)
                 for h in structs["UnitGraph"][1]]
        got = [m.group(1) for m in names if m]
        if got != UNIT_GRAPH_FIELDS:
            fails.append("UnitGraph fields changed: %s, expected %s"
                         % (got, UNIT_GRAPH_FIELDS))
        if structs[HOLDER][1]:
            fails.append("%s gained fields: %s"
                         % (HOLDER, structs[HOLDER][1]))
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

    factory = _impl_body(code, r"\b(?:impl|methods)\s+" + HOLDER + r"\b")
    if factory is None:
        fails.append("expected exactly one impl %s block" % HOLDER)
    else:
        names = _statics(factory)
        if sorted(names) != sorted(FACTORY_METHODS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (HOLDER, names, FACTORY_METHODS))
        inst = _methods(factory)
        if inst:
            fails.append("impl %s gained instance members: %s" % (HOLDER, inst))

    graphs = _impl_bodies(code, r"\b(?:impl|methods)\s+UnitGraph\b")
    if len(graphs) != 2:
        fails.append("expected exactly two impl UnitGraph blocks, found %d"
                     % len(graphs))
    else:
        names = []
        inst = []
        for graph in graphs:
            names.extend(_statics(graph))
            inst.extend(_methods(graph))
        if sorted(names) != sorted(UNIT_GRAPH_METHODS):
            fails.append("impl UnitGraph static methods are %s, expected "
                         "exactly %s" % (names, UNIT_GRAPH_METHODS))
        if inst:
            fails.append("impl UnitGraph gained instance members: %s" % inst)

    trait_body = _impl_body(
        code, r"\b(?:impl|methods)\s+ct_UnitGraphNsRecOps\s+for\s+" + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl ct_UnitGraphNsRecOps for " + HOLDER)
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(METHODS):
            fails.append("impl ct_UnitGraphNsRecOps for %s instance methods "
                         "changed: %s" % (HOLDER, found))
        if re.search(r"(?m)^[ \t]*(?:pub\s+)?static\s[^\n;{}]*\([^;{}]*\)\s*\{",
                     trait_body):
            fails.append("a static method was added to impl "
                         "ct_UnitGraphNsRecOps for " + HOLDER)

    trait_decl = _impl_body(code, r"\bpub\s+trait\s+ct_UnitGraphNsRecOps\b")
    if trait_decl is None:
        fails.append("expected pub trait ct_UnitGraphNsRecOps")
    elif "unitgraph_cache_order_rec" not in trait_decl:
        fails.append("ct_UnitGraphNsRecOps lost its recursive method")

    return fails


def _positive():
    return """
namespace build;

pub struct UnitGraph {
    struct Unit *units;
    int n;
};

impl UnitGraph {
    pub static int unitgraph_reaches(struct UnitGraph *g, int from, int to)
    {
        (void)g;
        (void)from;
        (void)to;
        return 0;
    }
}

impl UnitGraph {
    pub static int unitgraph_cache_order(struct UnitGraph *g, int u, int *state, int *order,
                               int *n)
    {
        struct UnitGraphNsRec *ns = UnitGraphNsRec::get();
        return ns->unitgraph_cache_order_rec(g, u, state, order, n);
    }
}

struct UnitGraphNsRec;
pub trait ct_UnitGraphNsRecOps {
    int unitgraph_cache_order_rec(struct UnitGraph *g, int u, int *state, int *order,
                               int *n);
}

pub struct UnitGraphNsRec {
} use ct_UnitGraphNsRecOps;

impl UnitGraphNsRec {
    pub static struct UnitGraphNsRec *get()
    {
        static struct UnitGraphNsRec unit_graph_ns_rec_session;
        return &unit_graph_ns_rec_session;
    }
}

impl ct_UnitGraphNsRecOps for UnitGraphNsRec {
int unitgraph_cache_order_rec(struct UnitGraph *g, int u, int *state, int *order,
                              int *n)
{
    int k;

    (void)g;
    (void)u;
    (void)state;
    (void)order;
    (void)k;
    (void)n;
    return 0;
}
}
"""


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct UnitGraphNsRec unit_graph_ns_rec_session;\n"
             "        return &unit_graph_ns_rec_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_ct_UnitGraphNsRec;")
         .replace("impl UnitGraphNsRec {",
                  "static struct UnitGraphNsRec g_ct_UnitGraphNsRec;\n\n"
                  "impl UnitGraphNsRec {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &unit_graph_ns_rec_session;",
                          "return &g_ct_UnitGraphNsRec;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("impl UnitGraphNsRec {",
                          "/* retired g_ct_UnitGraphNsRec: */\n"
                          "impl UnitGraphNsRec {", 1),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct UnitGraphNsRec unit_graph_ns_rec_session;",
                          "static struct UnitGraphNsRec *unit_graph_ns_rec_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &unit_graph_ns_rec_session;",
             "        static struct UnitGraphNsRec other;\n"
             "        return &unit_graph_ns_rec_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &unit_graph_ns_rec_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct UnitGraphNsRec *get()",
                          "pub static struct UnitGraphNsRec *unitgraph_ns()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &unit_graph_ns_rec_session;",
                          "        unit_graph_ns_rec_session->unitgraph_cache_order_rec(0, 0, 0, 0, 0);\n"
                          "        return &unit_graph_ns_rec_session;"),
         False)
    case("extra_factory_method",
         POSITIVE.replace("impl UnitGraphNsRec {\n",
                          "impl UnitGraphNsRec {\n"
                          "    pub static struct UnitGraphNsRec *make()\n"
                          "    {\n"
                          "        static struct UnitGraphNsRec other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("factory_instance_member",
         POSITIVE.replace("impl UnitGraphNsRec {\n",
                          "impl UnitGraphNsRec {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("graph_query_removed",
         POSITIVE.replace("    pub static int unitgraph_reaches(struct UnitGraph *g, int from, int to)\n"
                          "    {\n        (void)g;\n        (void)from;\n"
                          "        (void)to;\n        return 0;\n    }\n", ""),
         False)
    case("graph_instance_member",
         POSITIVE.replace("impl UnitGraph {\n",
                          "impl UnitGraph {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("method_removed",
         POSITIVE.replace(
             "int unitgraph_cache_order_rec(struct UnitGraph *g, int u, int *state, int *order,\n"
             "                              int *n)\n"
             "{\n    int k;\n\n    (void)g;\n    (void)u;\n    (void)state;\n"
             "    (void)order;\n    (void)k;\n    (void)n;\n    return 0;\n}\n",
             ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl ct_UnitGraphNsRecOps for UnitGraphNsRec {\n",
                          "impl ct_UnitGraphNsRecOps for UnitGraphNsRec {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("unit_graph_field_dropped",
         POSITIVE.replace("    int n;\n", ""), False)
    case("unit_graph_field_added",
         POSITIVE.replace("    int n;\n",
                          "    int n;\n    int extra;\n"), False)
    case("nsrec_field_added",
         POSITIVE.replace("pub struct UnitGraphNsRec {\n}",
                          "pub struct UnitGraphNsRec {\n    int extra;\n}"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl ct_UnitGraphNsRecOps for UnitGraphNsRec {\n", ""),
         False)
    case("second_unit_type",
         POSITIVE.replace("pub struct UnitGraph {",
                          "pub struct ExtraKind {\n}\n"
                          "pub struct UnitGraph {", 1),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("pub struct UnitGraph {",
                          "static int g_extra_count;\n"
                          "pub struct UnitGraph {", 1),
         False)
    case("get_with_void",
         POSITIVE.replace("pub static struct UnitGraphNsRec *get()",
                          "pub static struct UnitGraphNsRec *get(void)"),
         True)
    case("trait_method_lost",
         POSITIVE.replace("    int unitgraph_cache_order_rec(struct UnitGraph *g, int u, int *state, int *order,\n"
                          "                               int *n);\n", ""),
         False)

    if failures:
        for f in failures:
            print("unitgraph_state_check selftest: FAIL: " + f)
        return 1
    print("unitgraph_state_check selftest: ok (24 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong return, wrong "
          "accessor, instance-handle call, extra factory method, factory "
          "instance member, graph query removed, graph instance member, method "
          "removed, static method added, UnitGraph field dropped/added, "
          "UnitGraphNsRec field added, trait impl gone, second unit type, "
          "second file-scope value, get() with void, trait method lost)")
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
        print("unitgraph_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("unitgraph_state_check: FAIL: " + f)
        return 1
    print("unitgraph_state_check: ok (no g_ct_UnitGraphNsRec in %s; the unit "
          "has no file-scope data left; UnitGraphNsRec::get() returns the one "
          "function-local static UnitGraphNsRec; UnitGraphNsRec keeps zero "
          "fields and get() stays the only impl UnitGraphNsRec member; "
          "UnitGraph keeps its two static queries and two fields; the one "
          "ct_UnitGraphNsRecOps trait method stays an instance method)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
