#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the StmtDefer session is function-scope.

`grammar/StmtDefer.type.ct` kept the one `StmtDefer` instance in the file-scope
value definition `static struct StmtDefer g_stmt_defer;` (D-117 (b), register
row `grammar/StmtDefer.type.ct:111 g_stmt_defer`).  Stage II moves the holding
slot into a function-local `static struct StmtDefer` inside the existing
`StmtDeferNs::host()` accessor and deletes the file-scope definition.
`--class b` drops 125 -> 124 with no new file-scope data, no new (a) value, no
new type/field, and no method added to `StmtDefer` (its type-cap row stays
11 fields / 13 methods).

`StmtDefer` has a trait impl, so the generated C has a trait-vptr static
initialiser.  The emitter's `emit_vptr_stmts` path already initialises the
function-local static of `EmitBoundary.c`'s `entry` and `StmtMatch.c`'s
`match_host`; this slice relies on the same path, verified by the two-round
seed re-sign and `check-seed`.

The checker pins: no retired `g_stmt_defer` name in the code, no file-scope
data in the unit, exactly one `StmtDeferNs::host()` returning its single
function-local static `StmtDefer`, no new `get()` method, no static method
called through an instance handle (D-116), the `StmtDeferNs` facade still
zero-field with only `host()`, the 13 `StmtDeferOps` instance methods intact,
and the `Stmt::autodrop_append` helper still on `Stmt`.

Usage:
  python3 tools/stmtdefer_state_check.py --check
  python3 tools/stmtdefer_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "StmtDefer.type.ct")
ACCESSOR = "host"
HOLDER = "StmtDefer"
FACADE = "StmtDeferNs"
OTHER_HELPER = "autodrop_append"
METHODS = [
    "defer_ahead", "err_ahead", "errdefer_ahead", "errdefer_own_refs",
    "trailing_alias", "parse_trailing_defer", "defer_active_depth",
    "defer_mark_block", "defer_add", "defer_run_node", "defer_prepend",
    "try_attach", "defer_flush_block",
]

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


def check_source(src):
    """Return the list of shape failures for one StmtDefer unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    if re.search(r"\bg_stmt_defer\b", code):
        fails.append("the retired g_stmt_defer name is still in the code")

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one %s::%s() accessor, found %d"
                     % (FACADE, ACCESSOR, len(definitions)))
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

    if re.search(r"\bpub\s+static\s+struct\s+" + HOLDER
                 + r"\s*\*\s*get\s*\([^)]*\)", code):
        fails.append("a new %s::get() method was added" % HOLDER)

    st = re.search(r"\bpub\s+struct\s+" + FACADE + r"\s*\{([^}]*)\}", code)
    if not st:
        fails.append("the %s facade declaration is missing" % FACADE)
    elif st.group(1).strip():
        fails.append("%s gained fields: %s" % (FACADE, st.group(1).strip()))

    facade = _impl_body(code, r"\b(?:impl|methods)\s+" + FACADE)
    if facade is None:
        fails.append("expected exactly one impl %s block" % FACADE)
    else:
        names = re.findall(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", facade)
        if names != [ACCESSOR]:
            fails.append("impl %s methods are %s, expected only %s"
                         % (FACADE, names, ACCESSOR))

    ops = _impl_body(code, r"\b(?:impl|methods)\s+StmtDeferOps\s+for\s+" + HOLDER)
    if ops is None:
        fails.append("expected exactly one impl StmtDeferOps for StmtDefer")
    else:
        found = re.findall(r"(?m)^[ \t]+int\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
                           ops)
        if sorted(found) != sorted(METHODS):
            fails.append("StmtDeferOps instance methods changed: %s" % found)
        if re.search(r"\bstatic\s+int\s+[A-Za-z_][A-Za-z0-9_]*\s*\(", ops):
            fails.append("a static method was added to impl StmtDeferOps")

    if not re.search(r"\b(?:impl|methods)\s+Stmt\s*\{[^}]*\bpub\s+int\s+"
                     + OTHER_HELPER + r"\s*\(", code):
        fails.append("the Stmt::%s helper is missing" % OTHER_HELPER)
    return fails


def _positive():
    methods = "\n".join(
        "    int %s(void)\n    {\n        return 0;\n    }" % name
        for name in METHODS)
    return """
pub struct StmtDefer {
    int e;
}
pub struct StmtDeferNs {
}
impl StmtDeferNs {
    pub static struct StmtDefer *host()
    {
        static struct StmtDefer stmt_defer_session;
        return &stmt_defer_session;
    }
}
impl StmtDeferOps for StmtDefer {
%s
}
impl Stmt {
    pub int autodrop_append(int blk, int base, int *tail)
    {
        return 0;
    }
}
""" % methods


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace("        static struct StmtDefer stmt_defer_session;\n"
                          "        return &stmt_defer_session;",
                          "        return &g_stmt_defer;")
         .replace("pub struct StmtDeferNs {",
                  "static struct StmtDefer g_stmt_defer;\n"
                  "pub struct StmtDeferNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &stmt_defer_session;",
                          "return &g_stmt_defer;"),
         False)
    case("no_local_store",
         POSITIVE.replace("        static struct StmtDefer stmt_defer_session;\n"
                          "        return &stmt_defer_session;",
                          "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct StmtDefer stmt_defer_session;",
                          "static struct StmtDefer *stmt_defer_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &stmt_defer_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct StmtDefer *host()",
                          "pub static struct StmtDefer *getter()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &stmt_defer_session;",
                          "        stmt_defer_session->foo();\n"
                          "        return &stmt_defer_session;"),
         False)
    case("new_get_method",
         POSITIVE.replace("        return &stmt_defer_session;\n    }\n}",
                          "        return &stmt_defer_session;\n    }\n"
                          "    pub static struct StmtDefer *get(void)\n"
                          "    {\n"
                          "        static struct StmtDefer other;\n"
                          "        return &other;\n    }\n}"),
         False)
    case("facade_field_added",
         POSITIVE.replace("pub struct StmtDeferNs {\n}",
                          "pub struct StmtDeferNs {\n    int x;\n}"),
         False)
    case("method_removed",
         POSITIVE.replace("    int defer_flush_block(void)\n"
                          "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl StmtDeferOps for StmtDefer {\n",
                          "impl StmtDeferOps for StmtDefer {\n"
                          "    static int helper(void) { return 0; }\n"),
         False)
    case("autodrop_removed",
         POSITIVE.replace("impl Stmt {\n"
                          "    pub int autodrop_append(int blk, int base, int *tail)\n"
                          "    {\n        return 0;\n    }\n}",
                          ""),
         False)

    if failures:
        for f in failures:
            print("stmtdefer_state_check selftest: FAIL: " + f)
        return 1
    print("stmtdefer_state_check selftest: ok (13 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "wrong accessor, instance-handle call, new get(), facade field added, "
          "method removed, static method added, autodrop helper removed)")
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
        print("stmtdefer_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("stmtdefer_state_check: FAIL: " + f)
        return 1
    print("stmtdefer_state_check: ok (no file-scope data in %s; "
          "StmtDeferNs::host() returns the one function-local static "
          "StmtDefer; the 13 StmtDeferOps instance methods remain)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
