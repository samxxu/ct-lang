#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the Memory host is function-scope.

`semantics/Memory.type.ct` kept the one `Memory` instance in the file-scope
value definition `static struct Memory g_memory;` (D-117 (b), register row
`selfhost/ct-ast/semantics/Memory.type.ct:731 g_memory`).  Stage II moves the
holding slot into a function-local `static struct Memory` inside the existing
`Memory::get()` factory and deletes the file-scope definition (and its "the
instance lives after the impls" comment, whose substance moves into the
factory comment).  `--class b` drops 112 -> 111 with no new file-scope data,
no new (a) value, no new type/field, and no method added to `impl Memory`.

`Memory` carries ONE trait impl (`impl MemoryOps for Memory`, the 12 trait
instance methods), so the generated C carries the `__semantics_memoryops_vptr`
trait-vptr static initialiser; the method that calls it through a `struct
Memory *` comes from `CheckEntry`.  The emitter's `emit_vptr_stmts` path
already initialises the function-local static of `EmitBoundary.c`'s `entry`,
`StmtMatch.c`'s `match_host`, the stage II host slices and stage II's
eighteenth slice (`Cache`); this slice relies on the same path, verified by
the two-round seed re-sign, `check-seed` and the memory/ownership fixtures.

`Memory::get()` is the accessor `main.ct:107` calls
(`mem = semantics::Memory::get();`); its name, signature and visibility are
unchanged and it stays the only member of the `impl Memory` factory block (no
new get()/method).  `MemoryOps`'s 12 instance methods stay instance methods
(D-116: no static method called through an instance handle), the inherent
`impl Memory` surface (30 methods) and `MemoryScanNs::mentions_live` stay, and
the 7-field layout (`struct OwnTable own` / `struct LeakState leak` embeds)
stays.  `g_pkg` and `g_pat` are untouched.

The checker pins: no `g_memory` name left in the code (the factory comment may
still name it as history), the unit has no file-scope data definition left at
all, exactly one `Memory::get()` returning its single function-local static
`Memory`, the factory block unchanged (get only, no instance member, no static
member added), the 12 `MemoryOps` instance methods intact, the trait impl
kept, the inherent `impl Memory` (30 instance methods) and `MemoryScanNs`
(one static helper) surfaces intact, and the 7-field layout unchanged.

Usage:
  python3 tools/memory_state_check.py --check
  python3 tools/memory_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "semantics", "Memory.type.ct")
HOLDER = "Memory"
ACCESSOR = "get"
SESSION = "memory_session"
RETIRED = "g_memory"
TRAIT = "MemoryOps"
NS = "MemoryScanNs"
# `impl Memory` (REF-3b factory block): get() only.
FACTORY_METHODS = ["get"]
# `impl MemoryOps for Memory`: the 12 trait instance methods.
METHODS = ["own_factory_ok", "expr_mentions", "expr_returns", "leak_decl",
           "leak_scope", "leak_assign", "leak_return", "leak_delete",
           "warn_leak", "fail", "last_error", "in_layer_file"]
# `impl Memory` (REF-3b inherent block): 30 instance methods + 2 accessor runs.
INHERENT = ["expr_alloc", "ret_same_struct", "own_reserve", "mark_owned",
            "path", "set_path", "arena", "set_arena", "sym", "set_sym",
            "in_builtin_layer", "set_in_builtin_layer",
            "own_decl", "set_own_decl", "nowner", "set_nowner",
            "own_kind", "set_own_kind", "own_var", "set_own_var",
            "own_base", "set_own_base",
            "leak_active", "set_leak_active", "leak_frame", "set_leak_frame",
            "leak_impl", "set_leak_impl", "ret_owned", "set_ret_owned"]
# `impl MemoryOps for Memory`: name spelled out by the trait body too.
NS_STATICS = ["mentions_live"]
# `struct Memory`: 7 declarators, unchanged.
FIELDS = ["arena", "sym", "path", "in_builtin_layer", "own", "leak", "errmsg"]
# Every file-scope `struct`/`union` body of the unit, unchanged.  The trait
# `MemoryOps` and the zero-field `MemoryScanNs` end in `;` and are not struct
# bodies; they are pinned by their own impl checks below.
UNIT_TYPES = ["OwnTable", "LeakState", "Memory"]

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
              r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]*\*[ \t]*"
              r"|void[ \t]+|int[ \t]+|unsigned[ \t]+long[ \t]+"
              r"|struct[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*\*[ \t]*)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")
_PUB_MEMBER_RE = (r"(?m)^[ \t]*pub[ \t]+"
                  r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]*\*[ \t]*"
                  r"|void[ \t]+|int[ \t]+|unsigned[ \t]+long[ \t]+)"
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
    """Return the list of shape failures for one Memory unit source."""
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
    if HOLDER in structs:
        heads = structs[HOLDER][1]
        if len(heads) != len(FIELDS):
            fails.append("%s field count is %d, expected %d (%s)"
                         % (HOLDER, len(heads), len(FIELDS), " ".join(heads)))
        names = []
        for head in heads:
            m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", head)
            if m:
                names.append(m.group(1))
        for name in FIELDS:
            if names.count(name) != 1:
                fails.append("%s lost its %s declarator" % (HOLDER, name))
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

    # The factory block (the one `impl Memory` whose only member is get()):
    # two `impl Memory` blocks exist, so locate by the get() header span.
    if len(definitions) == 1:
        factory = _factory_body(code, definitions[0].start())
        if factory is None:
            fails.append("the %s::%s() factory is not the only member of its "
                         "impl block" % (HOLDER, ACCESSOR))
        else:
            names = _statics(factory)
            if sorted(names) != sorted(FACTORY_METHODS):
                fails.append("the factory impl %s static methods are %s, "
                             "expected exactly %s"
                             % (HOLDER, names, FACTORY_METHODS))
            inst = _methods(factory)
            if inst and inst != [ACCESSOR]:
                fails.append("the factory impl %s gained instance members: %s"
                             % (HOLDER, inst))

    trait_body = _impl_body(code, r"\b(?:impl|methods)\s+" + TRAIT + r"\s+for\s+"
                            + HOLDER + r"\b")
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

    inherent = _inherent_body(code)
    if inherent is None:
        fails.append("expected exactly one inherent impl %s block" % HOLDER)
    else:
        found = _methods(inherent)
        if sorted(found) != sorted(INHERENT):
            fails.append("inherent impl %s instance methods changed: %s"
                         % (HOLDER, found))
        if _statics(inherent):
            fails.append("inherent impl %s gained static methods: %s"
                         % (HOLDER, _statics(inherent)))

    ns_body = _impl_body(code, r"\b(?:impl|methods)\s+" + NS + r"\b")
    if ns_body is None:
        fails.append("expected impl " + NS)
    else:
        found = _statics(ns_body)
        if sorted(found) != sorted(NS_STATICS):
            fails.append("impl %s static members changed: %s"
                         % (NS, found))

    return fails


def _factory_body(code, at):
    """The `impl Memory { ... }` body whose block opens at/after `at`."""
    start = code.rfind("{", 0, at)
    if start < 0:
        return None
    return _brace_body(code, start)


def _inherent_body(code):
    """The one `impl Memory` block that is NOT the get() factory."""
    bodies = []
    for m in re.finditer(r"\b(?:impl|methods)\s+" + HOLDER + r"\s*\{", code):
        bodies.append(_brace_body(code, m.end() - 1))
    rest = [b for b in bodies if _statics(b) != FACTORY_METHODS]
    if len(rest) != 1:
        return None
    return rest[0]


def _positive():
    trait_body = "\n".join(
        "    %s %s(int n)\n    {\n        (void)self;\n        (void)n;\n"
        "        return 0;\n    }" % (ret, n)
        for n, ret in [("own_factory_ok", "int"), ("expr_mentions", "int"),
                       ("expr_returns", "int"), ("leak_decl", "int"),
                       ("leak_scope", "int"), ("leak_assign", "int"),
                       ("leak_return", "int"), ("leak_delete", "int"),
                       ("warn_leak", "int"), ("fail", "int"),
                       ("last_error", "const char *"),
                       ("in_layer_file", "int")])
    inherent = "\n".join(
        "    %s %s(int n)\n    {\n        (void)self;\n        (void)n;\n"
        "        return 0;\n    }" % (ret, n)
        for n, ret in [(n, "int") for n in INHERENT])
    return """
namespace semantics;
pub trait MemoryOps {
    int own_factory_ok(int n);
}

pub struct OwnTable {
    int nowner;
}

pub struct LeakState {
    int active;
}

pub struct Memory {
    struct Arena *arena;
    struct Symbols *sym;
    const char *path;
    int in_builtin_layer;
    struct OwnTable own;
    struct LeakState leak;
    const char *errmsg;
} use MemoryOps;

struct MemoryScanNs;
impl MemoryScanNs {
    pub static int mentions_live(struct Memory *self, int e)
    {
        (void)self;
        (void)e;
        return 0;
    }
}

impl MemoryOps for Memory {
%s
}

/* REF-3b: `Memory` behaviour on its own type. */
impl Memory {
%s
}

/* REF-3b: `Memory` factories.
   SH-209 D-117 stage II: the one instance is a function-local `static` held by
   the factory itself (so the file scope carries no holding slot), which also
   keeps it after the impls -- its vptr initialisers need the vtable forward
   declarations the emitter places with each impl. */
impl Memory {
    pub static struct Memory * get()
{
    static struct Memory memory_session;
    return &memory_session;
}
}
""" % (trait_body, inherent)


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("    static struct Memory memory_session;\n"
             "    return &memory_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "    return &g_memory;")
         .replace("pub struct OwnTable {",
                  "static struct Memory g_memory;\n"
                  "pub struct OwnTable {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &memory_session;", "return &g_memory;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("/* REF-3b: `Memory` factories.",
                          "/* retired g_memory: REF-3b: `Memory` factories."),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "    return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct Memory memory_session;",
                          "static struct Memory *memory_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "    return &memory_session;",
             "    static struct Memory other;\n"
             "    return &memory_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &memory_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct Memory * get()",
                          "pub static struct Memory * memory()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("    return &memory_session;",
                          "    memory_session->leak_decl(1);\n"
                          "    return &memory_session;"),
         False)
    case("extra_factory_method",
         POSITIVE.replace("/* REF-3b: `Memory` factories.",
                          "/* factory */\n"
                          "impl Memory {\n"
                          "    pub static struct Memory *make()\n"
                          "    {\n"
                          "        static struct Memory other;\n"
                          "        return &other;\n    }\n}\n"
                          "/* REF-3b: `Memory` factories.", 1),
         False)
    case("factory_instance_member",
         POSITIVE.replace("impl Memory {\n    pub static struct Memory * get()",
                          "impl Memory {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n\n"
                          "    pub static struct Memory * get()", 1),
         False)
    case("trait_method_removed",
         POSITIVE.replace(
             "    int in_layer_file(int n)\n    {\n        (void)self;\n"
             "        (void)n;\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl MemoryOps for Memory {\n",
                          "impl MemoryOps for Memory {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("inherent_method_removed",
         POSITIVE.replace(
             "    int set_ret_owned(int n)\n    {\n        (void)self;\n"
             "        (void)n;\n        return 0;\n    }", ""),
         False)
    case("inherent_static_added",
         POSITIVE.replace("impl Memory {\n",
                          "impl Memory {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("ns_helper_removed",
         POSITIVE.replace(
             "    pub static int mentions_live(struct Memory *self, int e)\n"
             "    {\n        (void)self;\n        (void)e;\n"
             "        return 0;\n    }", ""),
         False)
    case("field_dropped",
         POSITIVE.replace("    const char *errmsg;\n", ""), False)
    case("field_added",
         POSITIVE.replace("    const char *errmsg;\n",
                          "    const char *errmsg;\n    int extra;\n"), False)
    case("trait_impl_gone",
         POSITIVE.replace("impl MemoryOps for Memory {\n", ""), False)
    case("second_unit_type",
         POSITIVE.replace("pub struct OwnTable {",
                          "pub struct ExtraKind {\n}\n"
                          "pub struct OwnTable {", 1),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("pub struct OwnTable {",
                          "static int g_extra_count;\n"
                          "pub struct OwnTable {", 1),
         False)
    case("get_without_void",
         POSITIVE.replace("pub static struct Memory * get()",
                          "pub static struct Memory * get(void)"),
         True)

    if failures:
        for f in failures:
            print("memory_state_check selftest: FAIL: " + f)
        return 1
    print("memory_state_check selftest: ok (23 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong return, wrong "
          "accessor, instance-handle call, extra factory method, factory "
          "instance member, trait method removed, static method added, "
          "inherent method removed, inherent static added, ns helper removed, "
          "field dropped, field added, trait impl gone, second unit type, "
          "second file-scope value, get() without void)")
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
        print("memory_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("memory_state_check: FAIL: " + f)
        return 1
    print("memory_state_check: ok (no g_memory in %s; the unit has no "
          "file-scope data left; Memory::get() returns the one function-local "
          "static Memory; Memory keeps its 7 fields, the 12 MemoryOps instance "
          "methods, the 30 inherent methods and MemoryScanNs::mentions_live "
          "stay, and get() stays the only factory member)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
