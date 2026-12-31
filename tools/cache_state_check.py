#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the Cache host is function-scope.

`build/Cache.type.ct` kept the one `Cache` instance in the file-scope value
definition `static struct Cache g_cache;` (D-117 (b), register row
`selfhost/ct-ast/build/Cache.type.ct:273 g_cache`).  Stage II moves the
holding slot into a function-local `static struct Cache` inside the existing
`Cache::get()` factory and deletes the file-scope definition (and its
"instance lives after the impls" comment, whose substance moves into the
factory comment).  `--class b` drops 113 -> 112 with no new file-scope data,
no new (a) value, no new type/field, and no method added to `impl Cache`.

`Cache` carries ONE trait impl (`impl CacheOps for Cache`, the 6 methods
declared by `pub trait CacheOps`), so the generated C carries the
`__build_cacheops_vptr` trait-vptr static initialiser.  The emitter's
`emit_vptr_stmts` path already initialises the function-local static of
`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host` and the stage II host
slices; this slice relies on the same path, verified by the two-round seed
re-sign, `check-seed` and the cache behaviour fixtures.

`Cache::get()` is the accessor `main.ct:98` calls (then seeds
`cache->version = CTC_VERSION;`); its name, signature and visibility are
unchanged and it stays the only member of `impl Cache` (no new get()/method).
`CacheOps`'s 6 instance methods stay instance methods (D-116: no static method
called through an instance handle), and the one field (`version`) stays.
`g_pkg` and `g_pat` are untouched.

The checker pins: no `g_cache` name left in the code, the unit has no
file-scope data definition left at all, exactly one `Cache::get()` accessor
returning its single function-local static `Cache`, `impl Cache` unchanged
(get only, no instance member, no static member added), the 6 `CacheOps`
instance methods intact, the trait impl kept, and the one-field layout
unchanged.

Usage:
  python3 tools/cache_state_check.py --check
  python3 tools/cache_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "build", "Cache.type.ct")
HOLDER = "Cache"
ACCESSOR = "get"
SESSION = "cache_session"
RETIRED = "g_cache"
# `impl Cache`: get() only.
FACTORY_METHODS = ["get"]
# `impl CacheOps for Cache`: the 6 trait instance methods.
METHODS = ["digest", "key", "paths", "hit", "store", "file_digest"]
# `struct Cache`: one declarator, unchanged.
FIELDS = ["version"]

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
    """Return the list of shape failures for one Cache unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != [HOLDER]:
        fails.append("the unit file-scope types are %s, expected exactly [%s]"
                     % (sorted(structs), HOLDER))
    else:
        fields = " ".join(structs[HOLDER][1])
        if len(structs[HOLDER][1]) != len(FIELDS):
            fails.append("%s field count is %d, expected %d (%s)"
                         % (HOLDER, len(structs[HOLDER][1]), len(FIELDS),
                            fields))
        declared = [re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", h)
                    for h in structs[HOLDER][1]]
        names = [m.group(1) for m in declared if m]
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

    trait_body = _impl_body(code, r"\b(?:impl|methods)\s+CacheOps\s+for\s+" + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl CacheOps for " + HOLDER)
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(METHODS):
            fails.append("impl CacheOps for %s instance methods changed: %s"
                         % (HOLDER, found))
        if re.search(r"(?m)^[ \t]*(?:pub\s+)?static\s[^\n;{}]*\([^;{}]*\)\s*\{",
                     trait_body):
            fails.append("a static method was added to impl CacheOps for "
                         + HOLDER)

    return fails


def _positive():
    trait_body = "\n".join(
        "    %s %s(int n, long *out)\n    {\n"
        "        (void)self;\n        (void)n;\n        (void)out;\n"
        "        return 0;\n    }" % (ret, n)
        for n, ret in [("digest", "unsigned long"), ("key", "int"),
                       ("paths", "int"), ("hit", "int"), ("store", "void"),
                       ("file_digest", "unsigned long")])
    return """
namespace build;
pub struct Cache {
    const char *version;
} use CacheOps;

impl CacheOps for Cache {
%s
}

/* REF-3b T1: the factory is a static method, not a free `cache_get`.
   SH-209 D-117 stage II: the one instance is a function-local `static` held by
   the factory itself, so the file scope carries no holding slot. */
impl Cache {
    pub static struct Cache *get(void)
    {
        static struct Cache cache_session;
        return &cache_session;
    }
}
""" % trait_body


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("        static struct Cache cache_session;\n"
             "        return &cache_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_cache;")
         .replace("pub struct Cache {",
                  "static struct Cache g_cache;\n"
                  "pub struct Cache {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &cache_session;", "return &g_cache;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("/* REF-3b T1:",
                          "/* retired g_cache: REF-3b T1:"),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct Cache cache_session;",
                          "static struct Cache *cache_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &cache_session;",
             "        static struct Cache other;\n"
             "        return &cache_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &cache_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct Cache *get(void)",
                          "pub static struct Cache *cache()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &cache_session;",
                          "        cache_session->digest(\"x\");\n"
                          "        return &cache_session;"),
         False)
    case("extra_factory_method",
         POSITIVE.replace("impl Cache {\n",
                          "impl Cache {\n"
                          "    pub static struct Cache *make()\n"
                          "    {\n"
                          "        static struct Cache other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("factory_instance_member",
         POSITIVE.replace("impl Cache {\n",
                          "impl Cache {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    unsigned long file_digest(int n, long *out)\n"
             "    {\n        (void)self;\n        (void)n;\n"
             "        (void)out;\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl CacheOps for Cache {\n",
                          "impl CacheOps for Cache {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("field_dropped",
         POSITIVE.replace("    const char *version;\n", ""), False)
    case("field_added",
         POSITIVE.replace("    const char *version;\n",
                          "    const char *version;\n    int extra;\n"), False)
    case("trait_impl_gone",
         POSITIVE.replace("impl CacheOps for Cache {\n", ""), False)
    case("second_unit_type",
         POSITIVE.replace("pub struct Cache {",
                          "pub struct ExtraKind {\n}\n"
                          "pub struct Cache {", 1),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("pub struct Cache {",
                          "static int g_extra_count;\n"
                          "pub struct Cache {", 1),
         False)
    case("get_without_void",
         POSITIVE.replace("pub static struct Cache *get(void)",
                          "pub static struct Cache *get()"),
         True)

    if failures:
        for f in failures:
            print("cache_state_check selftest: FAIL: " + f)
        return 1
    print("cache_state_check selftest: ok (21 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong return, wrong "
          "accessor, instance-handle call, extra factory method, factory "
          "instance member, method removed, static method added, field "
          "dropped, field added, trait impl gone, second unit type, second "
          "file-scope value, get() without void)")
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
        print("cache_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("cache_state_check: FAIL: " + f)
        return 1
    print("cache_state_check: ok (no g_cache in %s; the unit has no file-scope "
          "data left; Cache::get() returns the one function-local static Cache; "
          "Cache keeps its one field, the 6 CacheOps instance methods stay "
          "instance methods and get() stays the only impl Cache member)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
