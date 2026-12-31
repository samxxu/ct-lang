#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the TypeInferHost singleton is function-scope.

`semantics/TypeInfer.type.ct` kept the one `TypeInferHost` instance in the
file-scope value definition `static struct TypeInferHost g_ti;` (D-117 (b),
register row `selfhost/ct-ast/semantics/TypeInfer.type.ct:107 g_ti`).  Stage II
deletes that definition and holds the same process-lifetime instance in a
function-local `static struct TypeInferHost type_infer_session;` inside the
existing `TypeInferHost::of(struct TypeCheck *tc)` factory, which sets the
session's `.ty` to the new `tc` on every call and returns its address.  This
keeps the original g_ti semantics: repeated `of(tc)` calls mutate the same
object rather than only initialising the first binding.  `--class b` drops
101 -> 100 with no new file-scope data, no new (a) value, no new type/field/
method and no `char *`/goto.

`of(tc)` is the only accessor: it has the same name, `pub static` visibility
and `struct TypeInferHost *` signature, and all 8 `TypeInferQuery` entry
points (`tc_expr_type`, `tc_expr_ctype`, `tc_expr_type_text`, `tc_expr_index`,
`tc_expr_addr`, `tc_expr_deref`, `tc_expr_member_or_arrow`, `ctype_member`)
still reach it through `TypeInferHost::of(h)`.  No get()/type/field/method is
added and no static method is called through an instance handle (D-116).

`TypeInferHost` carries `use TypeInferRec;` and one trait impl with the 8
inference methods; the emitter's `emit_vptr_stmts` path already initialises
the function-local static of EmitBoundary.c's `entry`, StmtMatch.c's
`match_host` and the earlier stage II host slices, so this slice relies on the
same path, verified by the two-round seed re-sign, `check-seed` and the type
inference behaviour fixtures.  `g_pkg` / `g_pat` are not touched.

The checker pins: no `g_ti` name left in the code, the unit has no file-scope
data definitions and exactly the 7 original file-scope types, exactly one
`TypeInferHost::of(struct TypeCheck *tc)` factory returning its single
function-local static `type_infer_session` and updating `.ty = tc` on every
call, `impl TypeInferHost` with only that static member, the `TypeInferRec`
trait declaration with its 8 prototypes and the one `impl TypeInferRec for
TypeInferHost` with exactly those 8 instance methods, the 8-entry
`TypeInferQuery` static surface all calling `TypeInferHost::of(h)`, and the
one-field `TypeInferHost` layout.

Usage:
  python3 tools/typeinfer_state_check.py --check
  python3 tools/typeinfer_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "semantics", "TypeInfer.type.ct")
HOLDER = "TypeInferHost"
ACCESSOR = "of"
SESSION = "type_infer_session"
RETIRED = "g_ti"
UNIT_TYPES = ["TypeInfer", "TypeInferBox", "TypeInferHost", "TypeInferIface",
              "TypeInferNode", "TypeInferNodeExtra", "TypeInferQuery"]
HOST_FIELDS = ["struct TypeCheck *ty"]
TRAIT = "TypeInferRec"
TRAIT_METHODS = ["tc_expr_type", "tc_expr_ctype", "tc_expr_type_text",
                 "tc_expr_index", "tc_expr_addr", "tc_expr_deref",
                 "tc_expr_member_or_arrow", "ctype_member"]
QUERY_STATICS = list(TRAIT_METHODS)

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


def _impl_bodies(code, header):
    return [_brace_body(code, m.end() - 1)
            for m in re.finditer(header + r"\s*\{", code)]


def _top_members(body):
    """(head, body) for each top-level member definition in an impl body."""
    i, n, out = 0, len(body), []
    while i < n:
        while i < n and body[i].isspace():
            i += 1
        if i >= n:
            break
        start = i
        while i < n and body[i] != "{":
            i += 1
        if i >= n:
            break
        head = body[start:i].strip()
        content = _brace_body(body, i)
        out.append((head, content))
        i += len(content) + 2
    return out


def _member_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", head)
    return m.group(1) if m else None


def _statics(body):
    names = []
    for head, _ in _top_members(body):
        if re.search(r"\bstatic\b", head):
            names.append(_member_name(head))
    return names


def _instances(body):
    names = []
    for head, _ in _top_members(body):
        if not re.search(r"\bstatic\b", head):
            names.append(_member_name(head))
    return names


def _member_bodies(body):
    out = {}
    for head, content in _top_members(body):
        out[_member_name(head)] = (head, content)
    return out


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still has file-scope data definitions: %s"
                     % [(r["name"], r["class"]) for r in rows])
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    structs = dg._structs(src)
    if sorted(structs) != UNIT_TYPES:
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), UNIT_TYPES))
    else:
        host = [h.strip() for h in structs[HOLDER][1]]
        if host != HOST_FIELDS:
            fails.append("%s fields are %s, expected %s"
                         % (HOLDER, host, HOST_FIELDS))
        anchor = [h.strip() for h in structs["TypeInfer"][1]]
        if anchor != ["int unused"]:
            fails.append("TypeInfer anchor fields changed: %s" % anchor)

    if not re.search(r"pub\s+struct\s+" + HOLDER
                     + r"\s*\{[^}]*\}\s*use\s+" + TRAIT + r"\s*;", code):
        fails.append("struct %s lost its use %s;" % (HOLDER, TRAIT))

    accessors = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*" + ACCESSOR
        + r"\s*\(\s*struct\s+TypeCheck\s*\*\s*tc\s*\)\s*\{", code))
    if len(accessors) != 1:
        fails.append("expected exactly one pub static %s::%s(struct TypeCheck "
                     "*tc) factory, found %d" % (HOLDER, ACCESSOR,
                                                 len(accessors)))
    else:
        body = _brace_body(code, accessors[0].end() - 1)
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
            if not re.search(r"\breturn\s*&\s*" + re.escape(stores[0])
                             + r"\s*;", body):
                fails.append("%s() does not return its local static" % ACCESSOR)
            if not re.search(r"\b" + re.escape(stores[0])
                             + r"\.ty\s*=\s*tc\s*;", body):
                fails.append("%s() does not update its local static .ty from "
                             "the new tc on every call" % ACCESSOR)
        if re.search(r"(?:->|\.)\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)

    factory_blocks = _impl_bodies(code, r"\b(?:impl|methods)\s+" + HOLDER + r"\b")
    if len(factory_blocks) != 1:
        fails.append("expected exactly one impl %s block, found %d"
                     % (HOLDER, len(factory_blocks)))
    else:
        if sorted(_statics(factory_blocks[0])) != [ACCESSOR]:
            fails.append("impl %s static members are %s, expected exactly "
                         "[%s]" % (HOLDER, _statics(factory_blocks[0]),
                                   ACCESSOR))
        inst = _instances(factory_blocks[0])
        if inst:
            fails.append("impl %s gained instance members: %s" % (HOLDER, inst))

    trait_impls = list(re.finditer(
        r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\b[^\n{]*\bfor\s+" + HOLDER + r"\b",
        code))
    if len(trait_impls) != 1:
        fails.append("expected exactly one trait impl for %s, found %d"
                     % (HOLDER, len(trait_impls)))
    trait_blocks = _impl_bodies(
        code, r"\b(?:impl|methods)\s+" + TRAIT + r"\s+for\s+" + HOLDER + r"\b")
    if len(trait_blocks) != 1:
        fails.append("expected impl %s for %s" % (TRAIT, HOLDER))
    else:
        found = _instances(trait_blocks[0])
        if sorted(found) != sorted(TRAIT_METHODS):
            fails.append("impl %s for %s instance methods changed: %s"
                         % (TRAIT, HOLDER, found))
        if _statics(trait_blocks[0]):
            fails.append("a static method was added to impl %s for %s"
                         % (TRAIT, HOLDER))

    trait_decl = _impl_bodies(code, r"\bpub\s+trait\s+" + TRAIT + r"\b")
    if len(trait_decl) != 1:
        fails.append("expected one pub trait " + TRAIT)
    else:
        protos = re.findall(
            r"(?m)^[ \t]*(?:int|void|long)\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
            trait_decl[0])
        if sorted(set(protos)) != sorted(TRAIT_METHODS):
            fails.append("trait %s prototypes are %s, expected exactly %s"
                         % (TRAIT, protos, TRAIT_METHODS))

    query_blocks = _impl_bodies(code, r"\b(?:impl|methods)\s+TypeInferQuery\b")
    if len(query_blocks) != 1:
        fails.append("expected exactly one impl TypeInferQuery block, found %d"
                     % len(query_blocks))
    else:
        found = _statics(query_blocks[0])
        if sorted(found) != sorted(QUERY_STATICS):
            fails.append("impl TypeInferQuery static methods are %s, expected "
                         "exactly %s" % (found, QUERY_STATICS))
        if _instances(query_blocks[0]):
            fails.append("impl TypeInferQuery gained instance members: %s"
                         % _instances(query_blocks[0]))
        members = _member_bodies(query_blocks[0])
        for name in QUERY_STATICS:
            if name not in members:
                continue
            head, body = members[name]
            if not re.search(r"\b" + HOLDER + r"::of\s*\(\s*h\s*\)", body):
                fails.append("TypeInferQuery::%s no longer binds %s::of(h)"
                             % (name, HOLDER))
            if not re.search(r"\breturn\s+ti\s*->\s*" + name + r"\s*\(",
                             body):
                fails.append("TypeInferQuery::%s no longer dispatches through "
                             "its host instance" % name)

    return fails


# --- selftest fixtures -----------------------------------------------------
_PROTOS = "".join("    int %s(int a);\n" % n for n in TRAIT_METHODS)
_TRAIT_IMPL = "".join(
    "    int %s(int a)\n    {\n        return a;\n    }\n" % n
    for n in TRAIT_METHODS)
_QUERY = "".join(
    "    pub static int %s(struct TypeCheck *h, int n)\n"
    "    {\n        struct TypeInferHost *ti = TypeInferHost::of(h);\n"
    "        return ti->%s(n);\n    }\n" % (n, n)
    for n in QUERY_STATICS)
FACTORY = ("impl TypeInferHost {\n"
           "    pub static struct TypeInferHost * of(struct TypeCheck *tc)\n"
           "    {\n"
           "        static struct TypeInferHost type_infer_session;\n"
           "        type_infer_session.ty = tc;\n"
           "        return &type_infer_session;\n"
           "    }\n"
           "}\n")
POSITIVE = (
    "namespace semantics;\n"
    "pub struct TypeInfer {\n    int unused;\n}\n"
    "pub trait " + TRAIT + " {\n" + _PROTOS + "}\n"
    "pub struct TypeInferHost {\n    struct TypeCheck *ty;\n} use " + TRAIT + ";\n"
    "pub struct TypeInferIface {\n}\n"
    "pub struct TypeInferBox {\n}\n"
    "pub struct TypeInferNode {\n}\n"
    "pub struct TypeInferNodeExtra {\n}\n"
    "pub struct TypeInferQuery {\n}\n"
    + FACTORY
    + "impl " + TRAIT + " for " + HOLDER + " {\n" + _TRAIT_IMPL + "}\n"
    + "impl TypeInferQuery {\n" + _QUERY + "}\n")


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct TypeInferHost type_infer_session;\n"
             "        type_infer_session.ty = tc;\n"
             "        return &type_infer_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace("impl TypeInferIface {",
                          "static struct TypeInferHost g_ti;\n"
                          "impl TypeInferIface {", 1)
         .replace(STORE, "        return &g_ti;"),
         False)
    case("retired_name_in_code",
         POSITIVE.replace("return &type_infer_session;", "return &g_ti;"),
         False)
    case("retired_name_comment_ok",
         POSITIVE.replace("impl TypeInferIface {",
                          "/* retired g_ti: */\nimpl TypeInferIface {", 1),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"), False)
    case("handle_store",
         POSITIVE.replace("static struct TypeInferHost type_infer_session;",
                          "static struct TypeInferHost *type_infer_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &type_infer_session;",
             "        static struct TypeInferHost other;\n"
             "        return &type_infer_session;"),
         False)
    case("wrong_session_name",
         POSITIVE.replace("type_infer_session", "host_session"), False)
    case("wrong_return",
         POSITIVE.replace("return &type_infer_session;", "return 0;"), False)
    case("ty_update_missing", POSITIVE.replace(
        "        type_infer_session.ty = tc;\n", ""), False)
    case("ty_update_wrong_source", POSITIVE.replace(
        "type_infer_session.ty = tc;", "type_infer_session.ty = 0;"), False)
    case("instance_handle_call",
         POSITIVE.replace("        return &type_infer_session;",
                          "        type_infer_session.tc_expr_type(0);\n"
                          "        return &type_infer_session;"), False)
    case("of_not_pub",
         POSITIVE.replace("pub static struct TypeInferHost * of",
                          "static struct TypeInferHost * of"), False)
    case("of_wrong_signature",
         POSITIVE.replace("of(struct TypeCheck *tc)", "of(void)"), False)
    case("extra_factory_static",
         POSITIVE.replace("impl TypeInferHost {\n",
                          "impl TypeInferHost {\n"
                          "    pub static int make(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("factory_instance_member",
         POSITIVE.replace("impl TypeInferHost {\n",
                          "impl TypeInferHost {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("second_factory_impl",
         POSITIVE + FACTORY, False)
    case("get_added",
         POSITIVE.replace(
             "        return &type_infer_session;\n    }\n}\n",
             "        return &type_infer_session;\n    }\n\n"
             "    pub static struct TypeInferHost *get(void)\n"
             "    {\n        return 0;\n    }\n}\n", 1),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl " + TRAIT + " for " + HOLDER + " {",
                          "impl OtherOps for " + HOLDER + " {"), False)
    case("trait_method_lost",
         POSITIVE.replace(
             "    int tc_expr_index(int a)\n    {\n        return a;\n    }\n",
             ""), False)
    case("trait_static_added",
         POSITIVE.replace("impl " + TRAIT + " for " + HOLDER + " {\n",
                          "impl " + TRAIT + " for " + HOLDER + " {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"), False)
    case("trait_prototype_removed",
         POSITIVE.replace("    int tc_expr_index(int a);\n", ""), False)
    case("query_method_lost",
         POSITIVE.replace(
             "    pub static int tc_expr_index(struct TypeCheck *h, int n)\n"
             "    {\n        struct TypeInferHost *ti = TypeInferHost::of(h);\n"
             "        return ti->tc_expr_index(n);\n    }\n", ""), False)
    case("query_not_calling_of",
         POSITIVE.replace(
             "        struct TypeInferHost *ti = TypeInferHost::of(h);\n"
             "        return ti->tc_expr_index(n);",
             "        struct TypeInferHost *ti = 0;\n"
             "        return ti->tc_expr_index(n);"), False)
    case("query_dispatch_changed",
         POSITIVE.replace("return ti->tc_expr_index(n);",
                          "return ti->tc_expr_type(n);"), False)
    case("host_field_added",
         POSITIVE.replace("    struct TypeCheck *ty;\n} use",
                          "    struct TypeCheck *ty;\n    int extra;\n} use"),
         False)
    case("host_use_dropped",
         POSITIVE.replace("} use " + TRAIT + ";", "}"), False)
    case("anchor_field_changed",
         POSITIVE.replace("    int unused;\n", "    int other;\n", 1), False)
    case("new_file_scope_data",
         POSITIVE.replace("namespace semantics;\n",
                          "namespace semantics;\n\nstatic int g_extra_count;\n",
                          1), False)
    case("extra_unit_type",
         POSITIVE.replace("pub struct TypeInferIface {",
                          "pub struct ExtraKind {\n}\n\n"
                          "pub struct TypeInferIface {", 1), False)
    case("type_removed",
         POSITIVE.replace("pub struct TypeInferNodeExtra {\n}\n", ""), False)

    if failures:
        for f in failures:
            print("typeinfer_state_check selftest: FAIL: " + f)
        return 1
    print("typeinfer_state_check selftest: ok (31 cases: positive, file-scope "
          "value, retired name in code, comment ok, no local store, handle "
          "store, two local stores, wrong session name, wrong return, .ty "
          "update missing/wrong source, instance-handle call, of not pub, of "
          "wrong signature, extra factory static, factory instance member, "
          "second factory impl, get added, trait impl gone, trait method "
          "lost, trait static added, trait prototype removed, query method "
          "lost, query not calling of, query dispatch changed, host field "
          "added, host use dropped, anchor field changed, new file-scope "
          "data, extra unit type, type removed)")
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
        print("typeinfer_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("typeinfer_state_check: FAIL: " + f)
        return 1
    print("typeinfer_state_check: ok (no g_ti in %s; no file-scope data and "
          "exactly the 7 original types; of(tc) sets its one function-local "
          "static TypeInferHost type_infer_session .ty = tc and returns it; "
          "impl TypeInferHost keeps only of; TypeInferRec keeps its 8 "
          "protos/methods; the 8 TypeInferQuery statics still bind "
          "TypeInferHost::of(h) and dispatch through it)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
