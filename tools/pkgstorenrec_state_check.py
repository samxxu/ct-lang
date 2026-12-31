#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the PkgStoreNsRec host is function-scope.

`pkg/PkgStore.type.ct` kept the one `PkgStoreNsRec` instance in the file-scope
value definition `static struct PkgStoreNsRec g_ct_PkgStoreNsRec;` (D-117 (b),
register row `selfhost/ct-ast/pkg/PkgStore.type.ct:610 g_ct_PkgStoreNsRec`).
Stage II deletes that definition and holds the same process-lifetime instance
in a function-local `static struct PkgStoreNsRec pkg_store_ns_rec_session;`
inside the existing `PkgStoreNsRec::get()` accessor, which returns its address.
`--class b` drops 103 -> 102 with no new file-scope data, no new (a) value, no
new type/field, no new method and no `char *`/goto.  The unit has no mutable
file-scope data left after this slice (only the two const tables `g_hexd` /
`g_sha_k`).

`PkgStoreNsRec` carries `use ct_PkgStoreNsRecOps;`, whose one instance method
is `pkgo_copy_tree_rec` (the recursive store-copy walk).  `PkgStoreNs::
pkgo_copy_tree` keeps its static wrapper and still binds
`struct PkgStoreNsRec *ns = PkgStoreNsRec::get()` before
`ns->pkgo_copy_tree_rec(self_, src, dst)`.  The trait implementation and
`get()` stay static/instance as before: no static method is called through an
instance handle (D-116).  The emitter's `emit_vptr_stmts` path already
initialises the function-local static of `EmitBoundary.c`'s `entry`,
`StmtMatch.c`'s `match_host` and the earlier stage II host slices; this slice
relies on the same path, verified by the two-round seed re-sign, `check-seed`
and the package manager behaviour fixtures.

`PkgStoreNsRec::get()` keeps its name, `pub static` visibility and
`struct PkgStoreNsRec *` signature; its only caller `PkgStore.type.ct:634`
(`struct PkgStoreNsRec *ns = PkgStoreNsRec::get();`) is unchanged.  `impl
PkgStoreNsRec` keeps the existing static helper `pkgo_copy_tree_done` (the one
cleanup site for the recursive loop) and `get()` only, with no instance member
added.  `g_ct_PkgShaNsRec` (previous slice) stays migrated to its own
function-local static; `g_pkg` / `g_pat` are untouched.

The checker pins: no `g_ct_PkgStoreNsRec` name left in the code, the unit has
no mutable file-scope data and keeps exactly the two const tables, the 7 type
layouts unchanged, exactly one `PkgStoreNsRec::get()` returning its single
function-local static `PkgStoreNsRec` (`pkg_store_ns_rec_session`), the
`impl PkgStoreNsRec` static member set (`get` + `pkgo_copy_tree_done`) with no
instance member, the `ct_PkgStoreNsRecOps` trait declaration and its one-entry
impl, the `PkgStoreNs::pkgo_copy_tree` wrapper call surface, and the previous
`PkgShaNsRec` function-local holding slot.

Usage:
  python3 tools/pkgstorenrec_state_check.py --check
  python3 tools/pkgstorenrec_state_check.py --selftest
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
HOLDER = "PkgStoreNsRec"
ACCESSOR = "get"
SESSION = "pkg_store_ns_rec_session"
RETIRED = "g_ct_PkgStoreNsRec"
PREVIOUS_RETIRED = "g_ct_PkgShaNsRec"
# `impl PkgStoreNsRec`: the existing static helper plus get() only.
FACTORY_STATICS = ["get", "pkgo_copy_tree_done"]
# `impl ct_PkgStoreNsRecOps for PkgStoreNsRec`: its one trait instance method.
TRAIT_METHODS = ["pkgo_copy_tree_rec"]
TRAIT = "ct_PkgStoreNsRecOps"
# The unit's seven structs; none added or removed.
UNIT_TYPES = ["PkgShaNs", "PkgShaNsRec", "PkgStore", "PkgStoreNs",
              "PkgStoreNsRec", "Sha256", "ShaPaths"]
# The two const tables stay; there is no mutable file-scope data left.
CONST_TABLES = ["g_hexd", "g_sha_k"]
MUTABLE_GLOBALS = []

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

    rows = dg.scan_text(src)
    mutable = [(r["name"], r["class"]) for r in rows if not r["const"]]
    if mutable != MUTABLE_GLOBALS:
        fails.append("the unit's mutable file-scope data is %s, expected "
                     "none" % mutable)
    consts = sorted(r["name"] for r in rows if r["const"])
    if consts != sorted(CONST_TABLES):
        fails.append("the unit's const tables are %s, expected exactly %s"
                     % (consts, sorted(CONST_TABLES)))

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
    if re.search(r"\b" + PREVIOUS_RETIRED + r"\b", code):
        fails.append("the previous slice's %s name reappeared in the code"
                     % PREVIOUS_RETIRED)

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
        names = _statics(factory_blocks[0])
        if sorted(names) != sorted(FACTORY_STATICS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (HOLDER, names, FACTORY_STATICS))
        inst = _methods(factory_blocks[0])
        if inst:
            fails.append("impl %s gained instance members: %s" % (HOLDER, inst))
    if not re.search(
            r"\bpub\s+static\s+int\s+pkgo_copy_tree_done\s*\(\s*char\s*\*\s*s"
            r"\s*,\s*char\s*\*\s*t\s*,\s*int\s+rc\s*\)", code):
        fails.append("the existing static pkgo_copy_tree_done helper changed")

    trait_impls = list(re.finditer(
        r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\b[^\n{]*\bfor\s+" + HOLDER + r"\b",
        code))
    if len(trait_impls) != 1:
        fails.append("expected exactly one trait impl for %s, found %d"
                     % (HOLDER, len(trait_impls)))
    trait_body = _impl_body(
        code, r"\b(?:impl|methods)\s+" + TRAIT + r"\s+for\s+" + HOLDER + r"\b")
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
        fails.append("PkgStoreNs::pkgo_copy_tree lost its %s::%s() bind"
                     % (HOLDER, ACCESSOR))
    if not re.search(r"return\s+ns\s*->\s*pkgo_copy_tree_rec\s*\(\s*self_\s*,"
                     r"\s*src\s*,\s*dst\s*\)\s*;", code):
        fails.append("PkgStoreNs::pkgo_copy_tree lost its pkgo_copy_tree_rec "
                     "call")

    if not re.search(r"\bstatic\s+struct\s+PkgShaNsRec\s+"
                     r"pkg_sha_ns_rec_session\s*;", code):
        fails.append("the previous slice's PkgShaNsRec function-local static "
                     "is gone")

    return fails


POSITIVE = """namespace pkg;

pub trait ct_PkgShaNsRecOps {
    int sha_collect_rec(const char *dir, const char *rel, struct ShaPaths *sp);
}

pub trait ct_PkgStoreNsRecOps {
    int pkgo_copy_tree_rec(struct Pkg *self_, const char *src, const char *dst);
}

pub struct PkgShaNsRec {
} use ct_PkgShaNsRecOps;

struct PkgShaNs {
}

struct PkgStore {
    int unused;
}

struct PkgStoreNs {
}

pub struct PkgStoreNsRec {
} use ct_PkgStoreNsRecOps;

struct Sha256 {
    unsigned int h[8];
}

struct ShaPaths {
    char *dir;
}

static const char *g_hexd = "0123456789abcdef";
static const unsigned int g_sha_k[4] = { 0, 0, 0, 0 };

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
        static struct PkgStoreNsRec pkg_store_ns_rec_session;
        return &pkg_store_ns_rec_session;
    }

    pub static int pkgo_copy_tree_done(char *s, char *t, int rc)
    {
        return rc;
    }
}

impl PkgStoreNs {
    pub static int pkgo_copy_tree(struct Pkg *self_, const char *src, const char *dst)
    {
        struct PkgStoreNsRec *ns = PkgStoreNsRec::get();
        return ns->pkgo_copy_tree_rec(self_, src, dst);
    }
}

impl ct_PkgStoreNsRecOps for PkgStoreNsRec {
    int pkgo_copy_tree_rec(struct Pkg *self_, const char *src, const char *dst)
    {
        return 0;
    }
}
"""


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct PkgStoreNsRec pkg_store_ns_rec_session;\n"
             "        return &pkg_store_ns_rec_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_ct_PkgStoreNsRec;")
         .replace("impl PkgStoreNsRec {",
                  "static struct PkgStoreNsRec g_ct_PkgStoreNsRec;\n\n"
                  "impl PkgStoreNsRec {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &pkg_store_ns_rec_session;",
                          "return &g_ct_PkgStoreNsRec;"),
         False)
    case("legacy_name_comment_ok",
         POSITIVE.replace("impl PkgStoreNsRec {",
                          "/* retired g_ct_PkgStoreNsRec: */\n"
                          "impl PkgStoreNsRec {", 1),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct PkgStoreNsRec pkg_store_ns_rec_session;",
                          "static struct PkgStoreNsRec *pkg_store_ns_rec_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &pkg_store_ns_rec_session;",
             "        static struct PkgStoreNsRec other;\n"
             "        return &pkg_store_ns_rec_session;"),
         False)
    case("wrong_session_name",
         POSITIVE.replace("pkg_store_ns_rec_session", "other_session"),
         False)
    case("return_other",
         POSITIVE.replace("return &pkg_store_ns_rec_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct PkgStoreNsRec *get()",
                          "pub static struct PkgStoreNsRec *pkg_store_get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &pkg_store_ns_rec_session;",
                          "        pkg_store_ns_rec_session->pkgo_copy_tree_done(0, 0, 0);\n"
                          "        return &pkg_store_ns_rec_session;"),
         False)
    case("extra_factory_method",
         POSITIVE.replace(
             "impl PkgStoreNsRec {\n    pub static struct PkgStoreNsRec *get()",
             "impl PkgStoreNsRec {\n"
             "    pub static int make(void)\n"
             "    {\n        return 0;\n    }\n"
             "    pub static struct PkgStoreNsRec *get()"),
         False)
    case("factory_instance_member",
         POSITIVE.replace(
             "impl PkgStoreNsRec {\n    pub static struct PkgStoreNsRec *get()",
             "impl PkgStoreNsRec {\n"
             "    int extra(void)\n"
             "    {\n        return 0;\n    }\n"
             "    pub static struct PkgStoreNsRec *get()"),
         False)
    case("done_helper_gone",
         POSITIVE.replace(
             "    pub static int pkgo_copy_tree_done(char *s, char *t, int rc)\n"
             "    {\n        return rc;\n    }\n", ""),
         False)
    case("done_helper_not_static",
         POSITIVE.replace("pub static int pkgo_copy_tree_done",
                          "pub int pkgo_copy_tree_done"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl ct_PkgStoreNsRecOps for PkgStoreNsRec {",
                          "impl OtherOps for PkgStoreNsRec {"),
         False)
    case("trait_method_lost",
         POSITIVE.replace(
             "    int pkgo_copy_tree_rec(struct Pkg *self_, const char *src, "
             "const char *dst)\n    {\n        return 0;\n    }\n", ""),
         False)
    case("trait_static_method_added",
         POSITIVE.replace("impl ct_PkgStoreNsRecOps for PkgStoreNsRec {\n",
                          "impl ct_PkgStoreNsRecOps for PkgStoreNsRec {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("host_field_added",
         POSITIVE.replace("pub struct PkgStoreNsRec {\n} use",
                          "pub struct PkgStoreNsRec {\n    int extra;\n} use"),
         False)
    case("host_trait_use_dropped",
         POSITIVE.replace("} use ct_PkgStoreNsRecOps;", "}"), False)
    case("trait_prototype_removed",
         POSITIVE.replace(
             "pub trait ct_PkgStoreNsRecOps {\n"
             "    int pkgo_copy_tree_rec(struct Pkg *self_, const char *src, "
             "const char *dst);\n}",
             "pub trait ct_PkgStoreNsRecOps {\n}"),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("namespace pkg;\n",
                          "namespace pkg;\n\nstatic int g_extra_count;\n", 1),
         False)
    case("extra_unit_type",
         POSITIVE.replace("struct PkgStore {",
                          "struct ExtraKind {\n}\n\nstruct PkgStore {", 1),
         False)
    case("get_with_void",
         POSITIVE.replace("pub static struct PkgStoreNsRec *get()",
                          "pub static struct PkgStoreNsRec *get(void)"),
         True)
    case("wrapper_call_changed",
         POSITIVE.replace("return ns->pkgo_copy_tree_rec(self_, src, dst);",
                          "return ns->pkgo_copy_tree_rec(self_, dst, src);"),
         False)
    case("wrapper_get_removed",
         POSITIVE.replace("struct PkgStoreNsRec *ns = PkgStoreNsRec::get();",
                          "struct PkgStoreNsRec *ns = 0;"),
         False)
    case("const_table_removed",
         POSITIVE.replace("static const unsigned int g_sha_k[4] = "
                          "{ 0, 0, 0, 0 };\n", ""),
         False)
    case("previous_pkgsha_regressed",
         POSITIVE.replace("static struct PkgShaNsRec pkg_sha_ns_rec_session;\n",
                          "static struct PkgShaNsRec pkg_sha_ns_rec_session;\n")
         .replace("return &pkg_sha_ns_rec_session;",
                  "return &g_ct_PkgShaNsRec;", 1)
         .replace("impl PkgShaNsRec {\n    static inline",
                  "static struct PkgShaNsRec g_ct_PkgShaNsRec;\n\n"
                  "impl PkgShaNsRec {\n    static inline", 1),
         False)

    if failures:
        for f in failures:
            print("pkgstorenrec_state_check selftest: FAIL: " + f)
        return 1
    print("pkgstorenrec_state_check selftest: ok (28 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong session name, "
          "wrong return, wrong accessor, instance-handle call, extra factory "
          "method, factory instance member, done helper gone/not static, trait "
          "impl gone, trait method lost, trait static added, host field added, "
          "host use dropped, trait prototype removed, second file-scope value, "
          "extra unit type, get() with void, wrapper call changed, wrapper get "
          "removed, const table removed, previous pkgsha regressed)")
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
        print("pkgstorenrec_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("pkgstorenrec_state_check: FAIL: " + f)
        return 1
    print("pkgstorenrec_state_check: ok (no g_ct_PkgStoreNsRec in %s; the unit "
          "has no mutable file-scope data, only the g_hexd/g_sha_k const "
          "tables; PkgStoreNsRec::get() returns the one function-local static "
          "PkgStoreNsRec pkg_store_ns_rec_session; impl PkgStoreNsRec keeps "
          "get + pkgo_copy_tree_done, ct_PkgStoreNsRecOps keeps its one "
          "instance method, the wrapper call surface and the 7-type unit "
          "surface are unchanged, and PkgShaNsRec stays function-scope)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
