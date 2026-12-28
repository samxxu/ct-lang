#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the TypeCheck session is function-scope.

`semantics/TypeCheck.type.ct` kept the one `TypeCheck` instance in the
file-scope value definition `static struct TypeCheck g_type;` (D-117 (b),
register row `semantics/TypeCheck.type.ct:95 g_type`).  Stage II moves the
holding slot into a function-local `static struct TypeCheck` inside the
existing `TypeCheck::type_get()` accessor and deletes the file-scope
definition.  `--class b` drops 128 -> 127 with no new file-scope data, no new
(a) value, no new type/field, and no method added to `TypeCheck` (its
type-cap row is untouched).

The unit has no other file-scope data, so the checker pins the whole unit to
zero (a) and zero (b) rows after the slice.  The checker also pins: no retired
`g_type` name in the code, exactly one `TypeCheck::type_get()` with one
function-local `static struct TypeCheck` that it returns the address of, no
new `TypeCheck::get()` added, and no static method called through an instance
handle (D-116) introduced by the holder.

Usage:
  python3 tools/typecheck_state_check.py --check
  python3 tools/typecheck_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "semantics", "TypeCheck.type.ct")
ACCESSOR = "type_get"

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
    """Return the list of shape failures for one TypeCheck unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    b_rows = [r for r in rows if r["class"] == "b"]
    a_rows = [r for r in rows if r["class"] == "a"]
    if any(r["name"] == "g_type" for r in b_rows):
        fails.append("g_type is still a file-scope (b) definition")
    if b_rows:
        fails.append("the unit still has file-scope (b) data: %s"
                     % ", ".join(r["name"] for r in b_rows))
    if a_rows:
        fails.append("the unit gained file-scope (a) data: %s"
                     % ", ".join(r["name"] for r in a_rows))
    if re.search(r"\bg_type\b", code):
        fails.append("the retired g_type name is still in the code")

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+TypeCheck\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+TypeCheck\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one TypeCheck::%s() accessor, found %d"
                     % (ACCESSOR, len(definitions)))
    else:
        body = _brace_body(code, definitions[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+TypeCheck\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("%s() has %d function-local static TypeCheck "
                         "stores, expected 1" % (ACCESSOR, len(stores)))
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(\s*\)", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)

    if re.search(r"\bpub\s+static\s+struct\s+TypeCheck\s*\*\s*get\s*\([^)]*\)",
                 code):
        fails.append("a new TypeCheck::get() method was added")
    return fails


POSITIVE = """
pub struct TypeCheck {
    struct Arena *arena;
};

impl TypeCheck {
pub static struct TypeCheck *type_get(void)
{
    static struct TypeCheck type_session;
    return &type_session;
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
         POSITIVE.replace("    static struct TypeCheck type_session;\n"
                          "    return &type_session;",
                          "    return &g_type;")
         .replace("pub struct TypeCheck {",
                  "static struct TypeCheck g_type;\n"
                  "pub struct TypeCheck {"),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &type_session;", "return &g_type;"),
         False)
    case("no_local_store",
         POSITIVE.replace("    static struct TypeCheck type_session;\n"
                          "    return &type_session;",
                          "    return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct TypeCheck type_session;",
                          "static struct TypeCheck *type_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &type_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("type_get", "type_getter"), False)
    case("instance_handle_call",
         POSITIVE.replace("return &type_session;",
                          "return &type_session; type_session->foo();"),
         False)
    case("new_get_method",
         POSITIVE.replace("}\n}\n",
                          "}\npub static struct TypeCheck *get(void)\n"
                          "{\n    static struct TypeCheck other;\n"
                          "    return &other;\n}\n}\n"),
         False)

    if failures:
        for f in failures:
            print("typecheck_state_check selftest: FAIL: " + f)
        return 1
    print("typecheck_state_check selftest: ok (9 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "wrong accessor, instance-handle call, new get())")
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
        print("typecheck_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("typecheck_state_check: FAIL: " + f)
        return 1
    print("typecheck_state_check: ok (no file-scope data in %s; "
          "TypeCheck::%s() returns the one function-local static "
          "TypeCheck)" % (TARGET, ACCESSOR))
    return 0


if __name__ == "__main__":
    sys.exit(main())
