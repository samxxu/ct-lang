#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the StmtControl session is function-scope.

`grammar/StmtControl.type.ct` kept the one `StmtControlHost` instance in the
file-scope value definition `static struct StmtControlHost g_stmt_control;`
(D-117 (b), register row `grammar/StmtControl.type.ct:120 g_stmt_control`).
Stage II moves the holding slot into a function-local
`static struct StmtControlHost` inside the existing `StmtControlNs::host()`
accessor and deletes the file-scope definition.  `--class b` drops
123 -> 122 with no new file-scope data, no new (a) value, no new type/field,
and no method added to `StmtControl` (its type-cap row stays row/8/5).

`StmtControlHost` has a trait impl, so the generated C has a trait-vptr static
initialiser.  The emitter's `emit_vptr_stmts` path already initialises the
function-local static of `EmitBoundary.c`'s `entry` and `StmtMatch.c`'s
`match_host`; this slice relies on the same path, verified by the two-round
seed re-sign and `check-seed`.

The checker pins: no retired `g_stmt_control` name in the code, no file-scope
data in the unit, exactly one `StmtControlNs::host()` returning its single
function-local static `StmtControlHost`, no new `get()` method, no static method
called through an instance handle (D-116), the `StmtControlNs` facade still
zero-field with only `host()`, and the 5 `StmtControl` instance methods intact.

Usage:
  python3 tools/stmtcontrol_state_check.py --check
  python3 tools/stmtcontrol_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "StmtControl.type.ct")
ACCESSOR = "host"
HOLDER = "StmtControlHost"
FACADE = "StmtControlNs"
METHODS = [
    "stmt_terminates", "body_has_jump", "missing_return_check", "func_begin",
    "func_end",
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
    """Return the list of shape failures for one StmtControlHost unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    if re.search(r"\bg_stmt_control\b", code):
        fails.append("the retired g_stmt_control name is still in the code")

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

    ops = _impl_body(code, r"\b(?:impl|methods)\s+StmtControl\s+for\s+" + HOLDER)
    if ops is None:
        fails.append("expected exactly one impl StmtControl for StmtControlHost")
    else:
        found = re.findall(r"(?m)^[ \t]+int\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(",
                           ops)
        if sorted(found) != sorted(METHODS):
            fails.append("StmtControl instance methods changed: %s" % found)
        if re.search(r"\bstatic\s+int\s+[A-Za-z_][A-Za-z0-9_]*\s*\(", ops):
            fails.append("a static method was added to impl StmtControl")

    return fails


def _positive():
    methods = "\n".join(
        "    int %s(void)\n    {\n        return 0;\n    }" % name
        for name in METHODS)
    return """
pub struct StmtControlHost {
    int e;
}
pub struct StmtControlNs {
}
impl StmtControlNs {
    pub static struct StmtControlHost *host()
    {
        static struct StmtControlHost stmt_control_session;
        return &stmt_control_session;
    }
}
impl StmtControl for StmtControlHost {
%s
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
         POSITIVE.replace("        static struct StmtControlHost stmt_control_session;\n"
                          "        return &stmt_control_session;",
                          "        return &g_stmt_control;")
         .replace("pub struct StmtControlNs {",
                  "static struct StmtControlHost g_stmt_control;\n"
                  "pub struct StmtControlNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &stmt_control_session;",
                          "return &g_stmt_control;"),
         False)
    case("no_local_store",
         POSITIVE.replace("        static struct StmtControlHost stmt_control_session;\n"
                          "        return &stmt_control_session;",
                          "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct StmtControlHost stmt_control_session;",
                          "static struct StmtControlHost *stmt_control_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &stmt_control_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct StmtControlHost *host()",
                          "pub static struct StmtControlHost *getter()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &stmt_control_session;",
                          "        stmt_control_session->foo();\n"
                          "        return &stmt_control_session;"),
         False)
    case("new_get_method",
         POSITIVE.replace("        return &stmt_control_session;\n    }\n}",
                          "        return &stmt_control_session;\n    }\n"
                          "    pub static struct StmtControlHost *get(void)\n"
                          "    {\n"
                          "        static struct StmtControlHost other;\n"
                          "        return &other;\n    }\n}"),
         False)
    case("facade_field_added",
         POSITIVE.replace("pub struct StmtControlNs {\n}",
                          "pub struct StmtControlNs {\n    int x;\n}"),
         False)
    case("method_removed",
         POSITIVE.replace("    int func_end(void)\n"
                          "    {\n        return 0;\n    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl StmtControl for StmtControlHost {\n",
                          "impl StmtControl for StmtControlHost {\n"
                          "    static int helper(void) { return 0; }\n"),
         False)

    if failures:
        for f in failures:
            print("stmtcontrol_state_check selftest: FAIL: " + f)
        return 1
    print("stmtcontrol_state_check selftest: ok (12 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "wrong accessor, instance-handle call, new get(), facade field added, "
          "method removed, static method added)")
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
        print("stmtcontrol_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("stmtcontrol_state_check: FAIL: " + f)
        return 1
    print("stmtcontrol_state_check: ok (no file-scope data in %s; "
          "StmtControlNs::host() returns the one function-local static "
          "StmtControlHost; the 5 StmtControl instance methods remain)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
