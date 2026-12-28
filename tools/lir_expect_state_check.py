#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the LverNs1 session is function-scope.

`lir/LirExpect.type.ct` kept the one `LverNs1` instance in the file-scope
value definition `static struct LverNs1 g_lver1_state;` (D-117 (b), register
row `lir/LirExpect.type.ct:40 g_lver1_state`).  Stage II moves the holding
slot into a function-local `static struct LverNs1` inside the existing
`LverNs1::get()` accessor and deletes the file-scope definition.  `--class b`
drops 126 -> 125 with no new file-scope data, no new (a) value, no new
type/field, and no method added to `LverNs1` (its type-cap row is untouched).
The same unit's `g_lver2_view` owner view is out of this slice and must stay.

The checker pins: no retired `g_lver1_state` name in the code, exactly one
function-local static `LverNs1` inside the single `LverNs1::get()` that
returns its address, no extra `get()` added, no static method called through
an instance handle (D-116) introduced by the holder, the two `LverNs1` fields
unchanged, and the unit's only remaining (b) row is `g_lver2_view`.

Usage:
  python3 tools/lir_expect_state_check.py --check
  python3 tools/lir_expect_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "lir", "LirExpect.type.ct")
ACCESSOR = "get"
HOLDER = "LverNs1"
OTHER_ROW = "g_lver2_view"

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
    """Return the list of shape failures for one LirExpect unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    b_rows = [r for r in rows if r["class"] == "b"]
    a_rows = [r for r in rows if r["class"] == "a"]
    if any(r["name"] == "g_lver1_state" for r in b_rows):
        fails.append("g_lver1_state is still a file-scope (b) definition")
    names = sorted(r["name"] for r in b_rows)
    if names != [OTHER_ROW]:
        fails.append("the unit's file-scope (b) rows must be exactly %s, got %s"
                     % ([OTHER_ROW], names))
    if a_rows:
        fails.append("the unit gained file-scope (a) data: %s"
                     % ", ".join(r["name"] for r in a_rows))
    if re.search(r"\bg_lver1_state\b", code):
        fails.append("the retired g_lver1_state name is still in the code")

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one %s::%s() accessor, found %d"
                     % (HOLDER, ACCESSOR, len(definitions)))
    else:
        body = _brace_body(code, definitions[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+" + HOLDER + r"\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("%s() has %d function-local static %s "
                         "stores, expected 1" % (ACCESSOR, len(stores), HOLDER))
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(\s*\)", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)

    if re.search(r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*get\s*\([^)]*\)",
                 code):
        count = len(re.findall(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*get\s*\([^)]*\)",
            code))
        if count != 1:
            fails.append("a new %s::get() method was added" % HOLDER)

    st = re.search(r"\bpub\s+struct\s+" + HOLDER + r"\s*\{([^}]*)\}", code)
    if not st:
        fails.append("the %s struct declaration is missing" % HOLDER)
    else:
        fields = re.findall(r"\b([A-Za-z_][A-Za-z0-9_]*)\s*;", st.group(1))
        if fields != ["errors", "quiet"]:
            fails.append("%s fields changed: %s" % (HOLDER, fields))
    return fails


POSITIVE = """
pub struct LverNs1 {
    int errors;
    int quiet;
}
pub struct LverNs2 {
    struct LverNs1 *owner;
}
static struct LverNs2 g_lver2_view;
impl LverNs1 {
    pub static struct LverNs1 *get()
    {
        static struct LverNs1 lver1_session;
        return &lver1_session;
    }
}
impl LverNs2 {
    pub static struct LverNs2 *get()
    {
        g_lver2_view.owner = LverNs1::get();
        return &g_lver2_view;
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
         POSITIVE.replace("        static struct LverNs1 lver1_session;\n"
                          "        return &lver1_session;",
                          "        return &g_lver1_state;")
         .replace("static struct LverNs2 g_lver2_view;",
                  "static struct LverNs1 g_lver1_state;\n"
                  "static struct LverNs2 g_lver2_view;"),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &lver1_session;", "return &g_lver1_state;"),
         False)
    case("no_local_store",
         POSITIVE.replace("        static struct LverNs1 lver1_session;\n"
                          "        return &lver1_session;",
                          "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct LverNs1 lver1_session;",
                          "static struct LverNs1 *lver1_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &lver1_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct LverNs1 *get()", "pub static struct LverNs1 *getter()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("return &lver1_session;",
                          "return &lver1_session; lver1_session->foo();"),
         False)
    case("new_get_method",
         POSITIVE.replace("        return &lver1_session;\n    }\n}",
                          "        return &lver1_session;\n    }\n"
                          "    pub static struct LverNs1 *get(void)\n    {\n"
                          "        static struct LverNs1 other;\n"
                          "        return &other;\n    }\n}"),
         False)
    case("lver2_view_removed",
         POSITIVE.replace("static struct LverNs2 g_lver2_view;", "")
         .replace("g_lver2_view.owner = LverNs1::get();", "")
         .replace("return &g_lver2_view;", "return 0;"),
         False)
    case("field_added",
         POSITIVE.replace("    int quiet;\n", "    int quiet;\n    int extra;\n"),
         False)

    if failures:
        for f in failures:
            print("lir_expect_state_check selftest: FAIL: " + f)
        return 1
    print("lir_expect_state_check selftest: ok (11 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "wrong accessor, instance-handle call, new get(), lver2 view removed, "
          "field added)")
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
        print("lir_expect_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("lir_expect_state_check: FAIL: " + f)
        return 1
    print("lir_expect_state_check: ok (no file-scope g_lver1_state in %s; "
          "LverNs1::get() returns the one function-local static LverNs1; "
          "g_lver2_view remains the unit's only file-scope (b) row)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
