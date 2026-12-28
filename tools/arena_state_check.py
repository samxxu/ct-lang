#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the Arena session is function-scope.

`ast/Arena.type.ct` kept the one `Arena` instance in the file-scope value
definition `static struct Arena g_arena;` (D-117 (b), register row
`selfhost/ct-ast/ast/Arena.type.ct:177 g_arena`).  Stage II moves the holding
slot into a function-local `static struct Arena` inside the existing
`Arena::get()` accessor and deletes the file-scope definition.  `--class b`
drops 127 -> 126 with no new file-scope data, no new (a) value, no new
type/field, and no method added to `Arena` (its type-cap row is untouched).

The unit has no other file-scope data, so the checker pins the whole unit to
zero (a) and zero (b) rows after the slice.  The checker also pins: no retired
`g_arena` name in the code, exactly one `Arena::get()` with one function-local
`static struct Arena` that it returns the address of, no extra `get()` added,
and no static method called through an instance handle (D-116) introduced by
the holder.

Usage:
  python3 tools/arena_state_check.py --check
  python3 tools/arena_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "ast", "Arena.type.ct")
ACCESSOR = "get"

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


def check_source(src):
    """Return the list of shape failures for one Arena unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    b_rows = [r for r in rows if r["class"] == "b"]
    a_rows = [r for r in rows if r["class"] == "a"]
    if any(r["name"] == "g_arena" for r in b_rows):
        fails.append("g_arena is still a file-scope (b) definition")
    if b_rows:
        fails.append("the unit still has file-scope (b) data: %s"
                     % ", ".join(r["name"] for r in b_rows))
    if a_rows:
        fails.append("the unit gained file-scope (a) data: %s"
                     % ", ".join(r["name"] for r in a_rows))
    if re.search(r"\bg_arena\b", code):
        fails.append("the retired g_arena name is still in the code")

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+Arena\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+Arena\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one Arena::%s() accessor, found %d"
                     % (ACCESSOR, len(definitions)))
    else:
        body = _brace_body(code, definitions[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+Arena\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("%s() has %d function-local static Arena "
                         "stores, expected 1" % (ACCESSOR, len(stores)))
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(\s*\)", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)

    if len(re.findall(r"\bArena\s*\*\s*get\s*\(", code)) != 1:
        fails.append("expected exactly one Arena get() declaration")
    return fails


POSITIVE = """
pub struct Arena {
    struct Node *nodes;
    int  nnode;
    int  nodecap;
}

impl Arena {
pub static struct Arena *get(void)
{
    static struct Arena arena_session;
    return &arena_session;
}
}
"""


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace("    static struct Arena arena_session;\n"
                          "    return &arena_session;",
                          "    return &g_arena;")
         .replace("pub struct Arena {",
                  "static struct Arena g_arena;\n"
                  "pub struct Arena {"),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &arena_session;", "return &g_arena;"),
         False)
    case("no_local_store",
         POSITIVE.replace("    static struct Arena arena_session;\n"
                          "    return &arena_session;",
                          "    return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct Arena arena_session;",
                          "static struct Arena *arena_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &arena_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct Arena *get(void)",
                          "pub static struct Arena *getter(void)"), False)
    case("instance_handle_call",
         POSITIVE.replace("return &arena_session;",
                          "return &arena_session; arena_session->foo();"),
         False)
    case("new_get_method",
         POSITIVE.replace("}\n}\n",
                          "}\npub static struct Arena *get(void)\n"
                          "{\n    static struct Arena other;\n"
                          "    return &other;\n}\n}\n"),
         False)

    if failures:
        for f in failures:
            print("arena_state_check selftest: FAIL: " + f)
        return 1
    print("arena_state_check selftest: ok (9 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "wrong accessor, instance-handle call, extra get())")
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
        print("arena_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("arena_state_check: FAIL: " + f)
        return 1
    print("arena_state_check: ok (no file-scope data in %s; "
          "Arena::%s() returns the one function-local static "
          "Arena)" % (TARGET, ACCESSOR))
    return 0


if __name__ == "__main__":
    sys.exit(main())
