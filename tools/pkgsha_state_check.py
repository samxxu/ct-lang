#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the PkgShaNsRec host is function-scope.

`pkg/PkgStore.type.ct` kept the one `PkgShaNsRec` instance in the file-scope
value definition `static struct PkgShaNsRec g_ct_PkgShaNsRec;` (D-117 (b),
register row `selfhost/ct-ast/pkg/PkgStore.type.ct:449 g_ct_PkgShaNsRec`).
Stage II deletes that definition and holds the same process-lifetime instance
in a function-local `static struct PkgShaNsRec pkg_sha_ns_rec_session;` inside
the existing `PkgShaNsRec::get()` accessor, which returns its address.
`--class b` drops 105 -> 104 with no new file-scope data, no new (a) value, no
new type/field, no new method and no `char *`/goto.

`PkgShaNsRec` carries `use ct_PkgShaNsRecOps;`, whose one instance method is
`sha_collect_rec` (the recursive SHA store walk).  `PkgShaNs::sha_collect` keeps
its static wrapper and still binds `struct PkgShaNsRec *ns = PkgShaNsRec::get()`
before `ns->sha_collect_rec(dir, rel, sp)`.  The trait implementation and `get()`
stay static/instance as before: no static method is called through an instance
handle (D-116).  The emitter's `emit_vptr_stmts` path already initialises the
function-local static of `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
`match_host` and the earlier stage II host slices; this slice relies on the
same path, verified by the two-round seed re-sign, `check-seed` and the package
manager behaviour fixtures.

`PkgShaNsRec::get()` keeps its name, `pub static` visibility and
`struct PkgShaNsRec *` signature; its only caller `PkgStore.type.ct:461`
(`struct PkgShaNsRec *ns = PkgShaNsRec::get();`) is unchanged.  `impl
PkgShaNsRec` keeps the existing `ror32` static inline helper and `get()` only,
with no instance member added.  The other file-scope (b) value in this file,
`g_ct_PkgStoreNsRec` (owned by the next slice), is untouched and stays the only
mutable file-scope definition in the unit; the two const tables `g_hexd` /
`g_sha_k` are unchanged.  `g_pkg` / `g_pat` are untouched.

The checker pins: no `g_ct_PkgShaNsRec` name left in the code, the unit's
mutable file-scope data is exactly the untouched `g_ct_PkgStoreNsRec` row, the
7 type layouts unchanged, exactly one `PkgShaNsRec::get()` returning its single
function-local static `PkgShaNsRec` (`pkg_sha_ns_rec_session`), the two
`impl PkgShaNsRec` blocks holding exactly `ror32` + `get` as statics and no
instance member, the `ct_PkgShaNsRecOps` trait declaration and its one-entry
impl, the `PkgShaNs::sha_collect` wrapper call surface, and the untouched
`PkgStoreNsRec::get()` returning the file-scope `g_ct_PkgStoreNsRec`.

Usage:
  python3 tools/pkgsha_state_check.py --check
  python3 tools/pkgsha_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "pkg", "PkgStore.type.ct")
HOLDER = "PkgShaNsRec"
ACCESSOR = "get"
SESSION = "pkg_sha_ns_rec_session"
RETIRED = "g_ct_PkgShaNsRec"
# `impl PkgShaNsRec`: the existing static inline ror32 plus get() only.
FACTORY_STATICS = ["get", "ror32"]
# `impl ct_PkgShaNsRecOps for PkgShaNsRec`: its one trait instance method.
TRAIT_METHODS = ["sha_collect_rec"]
TRAIT = "ct_PkgShaNsRecOps"
# The unit's seven structs; none added or removed.
UNIT_TYPES = ["PkgShaNs", "PkgShaNsRec", "PkgStore", "PkgStoreNs",
              "PkgStoreNsRec", "Sha256", "ShaPaths"]
# The next slice's (b) value stays the only mutable file-scope definition.
REMAINING = [("g_ct_PkgStoreNsRec", "b")]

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
              r"|long[ \t]+|unsigned[ \t]+long[ \t]+)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")
_PUB_MEMBER_RE = (r"(?m)^[ \t]*pub[ \t]+"
                  r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+"
                  r"|int[ \t]+|long[ \t]+|unsigned[ \t]+long[ \t]+)"
                  r"(?P<b>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")


def _methods(body):
    """Member definitions at impl-body top level (multi-line or one-line)."""
    out = []
    for rx, grp in ((_MEMBER_RE, "a"), (_PUB_MEMBER_RE, "b")):
        for m in re.finditer(rx, body):
            if m.group(grp) not in out:
                out.append(m.group(grp))
    return out


def _declarator_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", head)
    return m.group(1) if m else head


def check_source(src):
    """Return the list of shape failures for the PkgStore unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = [(r["name"], r["class"]) for r in dg.scan_text(src)
            if not r["const"]]
    if rows != REMAINING:
        fails.append("the unit's mutable file-scope data is %s, expected "
                     "exactly %s" % (rows, REMAINING))
    structs = dg._structs(src)
    if sorted(structs) != UNIT_TYPES:
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), UNIT_TYPES))
    else:
        got = [_declarator_name(h) for h in structs[HOLDER][1]]
        if got:
            fails.append("%s fields are %s, expected none" % (HOLDER, got))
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

    factory_blocks = _impl_bodies(code, r"\bimpl\s+" + HOLDER + r"\b")
    if len(factory_blocks) != 2:
        fails.append("expected exactly two impl %s blocks, found %d"
                     % (HOLDER, len(factory_blocks)))
    else:
        names = []
        inst = []
        for block in factory_blocks:
            names += _statics(block)
            inst += _methods(block)
        if sorted(names) != sorted(FACTORY_STATICS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (HOLDER, names, FACTORY_STATICS))
        if inst:
            fails.append("impl %s gained instance members: %s" % (HOLDER, inst))
    if not re.search(r"\bstatic\s+inline\s+unsigned\s+int\s+ror32\s*\(",
                     code):
        fails.append("the existing static inline ror32 helper changed")

    trait_impls = list(re.finditer(
        r"(?m)^[ \t]*(?:pub[ \t]+)?impl\b[^\n{]*\bfor\s+" + HOLDER + r"\b",
        code))
    if len(trait_impls) != 1:
        fails.append("expected exactly one trait impl for %s, found %d"
                     % (HOLDER, len(trait_impls)))
    trait_body = _impl_body(
        code, r"\bimpl\s+" + TRAIT + r"\s+for\s+" + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl %s for %s" % (TRAIT, HOLDER))
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(TRAIT_METHODS):
            fails.append("impl %s for %s instance methods changed: %s"
                         % (TRAIT, HOLDER, found))
        if _statics(trait_body):
            fails.append("a static method was added to impl %s for %s"
                         % (TRAIT, HOLDER))

    trait_decl = _impl_body(code, r"\bpub\s+trait\s+" + TRAIT + r"\b")
    if trait_decl is None:
        fails.append("expected pub trait " + TRAIT)
    else:
        protos = re.findall(
            r"(?m)^[ \t]*(?:int|void|long)\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
            trait_decl)
        if sorted(set(protos)) != sorted(TRAIT_METHODS):
            fails.append("trait %s prototypes are %s, expected exactly %s"
                         % (TRAIT, protos, TRAIT_METHODS))
    if not re.search(r"\bstruct\s+" + HOLDER
                     + r"\s*\{\s*\}\s*use\s+" + TRAIT + r"\s*;", code):
        fails.append("struct %s lost its empty body and use %s;"
                     % (HOLDER, TRAIT))

    if len(re.findall(r"\b" + HOLDER + r"::" + ACCESSOR + r"\s*\(\s*\)",
                      code)) != 1:
        fails.append("expected exactly one %s::%s() call site"
                     % (HOLDER, ACCESSOR))
    if not re.search(r"struct\s+" + HOLDER + r"\s*\*\s*ns\s*=\s*"
                     + HOLDER + r"::" + ACCESSOR + r"\s*\(\s*\)\s*;", code):
        fails.append("PkgShaNs::sha_collect lost its %s::%s() bind"
                     % (HOLDER, ACCESSOR))
    if not re.search(r"return\s+ns\s*->\s*sha_collect_rec\s*\(\s*dir\s*,\s*"
                     r"rel\s*,\s*sp\s*\)\s*;", code):
        fails.append("PkgShaNs::sha_collect lost its sha_collect_rec call")

    store_defs = list(re.finditer(
        r"\bpub\s+static\s+struct\s+PkgStoreNsRec\s*\*\s*get\s*\(\s*"
        r"(?:void)?\s*\)\s*\{", code))
    if len(store_defs) != 1:
        fails.append("the untouched PkgStoreNsRec::get() accessor changed")
    else:
        sbody = _brace_body(code, store_defs[0].end() - 1)
        if not re.search(r"\breturn\s*&\s*g_ct_PkgStoreNsRec\s*;", sbody):
            fails.append("PkgStoreNsRec::get() no longer returns "
                         "&g_ct_PkgStoreNsRec")

    return fails


POSITIVE = """namespace pkg;

pub trait ct_PkgShaNsRecOps {
    int sha_collect_rec(const char *dir, const char *rel, struct ShaPaths *sp);
}

pub struct PkgShaNsRec {
} use ct_PkgShaNsRecOps;

struct PkgShaNs {
}

struct PkgStore {
}

struct PkgStoreNs {
}

struct PkgStoreNsRec {
}

struct Sha256 {
    unsigned int h[8];
}

struct ShaPaths {
    char *dir;
}

static struct PkgStoreNsRec g_ct_PkgStoreNsRec;

impl PkgShaNsRec {
    static inline unsigned int ror32(unsigned int x, unsigned int n)
    {
        n &= 31u;
        return n == 0u ? x : (x >> n) | (x << (32u - n));
    }
}

impl PkgShaNsRec {
    pub static struct PkgShaNsRec *get()
    {
        static struct PkgShaNsRec pkg_sha_ns_rec_session;
        return &pkg_sha_ns_rec_session;
    }
}

impl PkgShaNs {
    pub static int sha_collect(const char *dir, const char *rel, struct ShaPaths *sp)
    {
        struct PkgShaNsRec *ns = PkgShaNsRec::get();
        return ns->sha_collect_rec(dir, rel, sp);
    }
}

impl ct_PkgShaNsRecOps for PkgShaNsRec {
int sha_collect_rec(const char *dir, const char *rel, struct ShaPaths *sp)
{
    return 0;
}
}

impl PkgStoreNsRec {
    pub static struct PkgStoreNsRec *get()
    {
        return &g_ct_PkgStoreNsRec;
    }
}
"""


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct PkgShaNsRec pkg_sha_ns_rec_session;\n"
             "        return &pkg_sha_ns_rec_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_ct_PkgShaNsRec;")
         .replace("impl PkgShaNsRec {",
                  "static struct PkgShaNsRec g_ct_PkgShaNsRec;\n\n"
                  "impl PkgShaNsRec {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &pkg_sha_ns_rec_session;",
                          "return &g_ct_PkgShaNsRec;"),
         False)
    case("legacy_name_comment_ok",
         POSITIVE.replace("impl PkgShaNsRec {",
                          "/* retired g_ct_PkgShaNsRec: */\n"
                          "impl PkgShaNsRec {", 1),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct PkgShaNsRec pkg_sha_ns_rec_session;",
                          "static struct PkgShaNsRec *pkg_sha_ns_rec_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &pkg_sha_ns_rec_session;",
             "        static struct PkgShaNsRec other;\n"
             "        return &pkg_sha_ns_rec_session;"),
         False)
    case("wrong_session_name",
         POSITIVE.replace("pkg_sha_ns_rec_session", "other_session"),
         False)
    case("return_other",
         POSITIVE.replace("return &pkg_sha_ns_rec_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct PkgShaNsRec *get()",
                          "pub static struct PkgShaNsRec *pkg_sha_get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &pkg_sha_ns_rec_session;",
                          "        pkg_sha_ns_rec_session->ror32(1, 1);\n"
                          "        return &pkg_sha_ns_rec_session;"),
         False)
    case("extra_factory_method",
         POSITIVE.replace(
             "impl PkgShaNsRec {\n    pub static struct PkgShaNsRec *get()",
             "impl PkgShaNsRec {\n"
             "    pub static struct PkgShaNsRec *make()\n"
             "    {\n"
             "        return 0;\n    }\n"
             "    pub static struct PkgShaNsRec *get()"),
         False)
    case("factory_instance_member",
         POSITIVE.replace(
             "impl PkgShaNsRec {\n    pub static struct PkgShaNsRec *get()",
             "impl PkgShaNsRec {\n"
             "    int extra(void)\n"
             "    {\n        return 0;\n    }\n"
             "    pub static struct PkgShaNsRec *get()"),
         False)
    case("ror32_not_static",
         POSITIVE.replace("static inline unsigned int ror32",
                          "inline unsigned int ror32"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl ct_PkgShaNsRecOps for PkgShaNsRec {",
                          "impl OtherOps for PkgShaNsRec {"),
         False)
    case("trait_method_lost",
         POSITIVE.replace(
             "int sha_collect_rec(const char *dir, const char *rel, "
             "struct ShaPaths *sp)\n{\n    return 0;\n}\n", ""),
         False)
    case("trait_static_method_added",
         POSITIVE.replace("impl ct_PkgShaNsRecOps for PkgShaNsRec {\n",
                          "impl ct_PkgShaNsRecOps for PkgShaNsRec {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("host_field_added",
         POSITIVE.replace("pub struct PkgShaNsRec {\n} use",
                          "pub struct PkgShaNsRec {\n    int extra;\n} use"),
         False)
    case("host_trait_use_dropped",
         POSITIVE.replace("} use ct_PkgShaNsRecOps;", "}"), False)
    case("trait_prototype_removed",
         POSITIVE.replace(
             "pub trait ct_PkgShaNsRecOps {\n"
             "    int sha_collect_rec(const char *dir, const char *rel, "
             "struct ShaPaths *sp);\n}",
             "pub trait ct_PkgShaNsRecOps {\n}"),
         False)
    case("store_ns_global_removed",
         POSITIVE.replace("static struct PkgStoreNsRec g_ct_PkgStoreNsRec;\n", ""),
         False)
    case("store_ns_get_touched",
         POSITIVE.replace("return &g_ct_PkgStoreNsRec;", "return 0;"), False)
    case("second_file_scope_value",
         POSITIVE.replace("namespace pkg;\n",
                          "namespace pkg;\n\nstatic int g_extra_count;\n", 1),
         False)
    case("extra_unit_type",
         POSITIVE.replace("struct PkgStore {",
                          "struct ExtraKind {\n}\n\nstruct PkgStore {", 1),
         False)
    case("get_with_void",
         POSITIVE.replace("pub static struct PkgShaNsRec *get()",
                          "pub static struct PkgShaNsRec *get(void)"),
         True)
    case("wrapper_call_changed",
         POSITIVE.replace("return ns->sha_collect_rec(dir, rel, sp);",
                          "return ns->sha_collect_rec(rel, dir, sp);"),
         False)
    case("wrapper_get_removed",
         POSITIVE.replace("struct PkgShaNsRec *ns = PkgShaNsRec::get();",
                          "struct PkgShaNsRec *ns = 0;"),
         False)

    if failures:
        for f in failures:
            print("pkgsha_state_check selftest: FAIL: " + f)
        return 1
    print("pkgsha_state_check selftest: ok (27 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong session name, "
          "wrong return, wrong accessor, instance-handle call, extra factory "
          "method, factory instance member, ror32 not static, trait impl gone, "
          "trait method lost, trait static added, host field added, host use "
          "dropped, trait prototype removed, g_ct_PkgStoreNsRec removed, "
          "PkgStoreNsRec::get() touched, second file-scope value, extra unit "
          "type, get() with void, wrapper call changed, wrapper get removed)")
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
        print("pkgsha_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("pkgsha_state_check: FAIL: " + f)
        return 1
    print("pkgsha_state_check: ok (no g_ct_PkgShaNsRec in %s; the unit's only "
          "mutable file-scope data is the untouched g_ct_PkgStoreNsRec row; "
          "PkgShaNsRec::get() returns the one function-local static "
          "PkgShaNsRec pkg_sha_ns_rec_session; PkgShaNsRec keeps its 7-type "
          "unit surface, ror32 + get statics only, the ct_PkgShaNsRecOps trait "
          "impl's one instance method and the PkgShaNs::sha_collect wrapper)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
