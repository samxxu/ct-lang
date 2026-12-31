#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the StmtSwitchHost host is function-scope.

`grammar/StmtSwitch.type.ct` kept the one `StmtSwitchHost` instance in the
file-scope value definition
`static struct StmtSwitchHost g_stmt_switch;` (D-117 (b), register row
`selfhost/ct-ast/grammar/StmtSwitch.type.ct:155 g_stmt_switch`).
Stage II moves the holding slot into a function-local
`static struct StmtSwitchHost` inside the existing
`StmtSwitchNs::host()` accessor and deletes the file-scope definition
(and its R3-3 comment).  `--class b` drops 114 -> 113 with no new file-scope
data, no new (a) value, no new type/field, and no method added to
`StmtSwitchNs` (host stays its one and only static member).

`StmtSwitchHost` carries ONE trait impl
(`impl StmtSwitch for StmtSwitchHost`, the 8 methods declared by
`grammar/StmtCore.type.ct:100`), so the generated C carries the
`__grammar_stmtswitch_vptr` trait-vptr static initialiser.  The emitter's
`emit_vptr_stmts` path already initialises the function-local static of
`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II host
slices (one, two and three vptr types); this slice relies on the same path,
verified by the two-round seed re-sign and `check-seed`.

The unit also carries `impl Stmt` (2 instance methods + the static helper
`ensure_label_rows`) and that is NOT part of this slice.  `g_pkg` and `g_pat`
are untouched.

The checker pins: no retired `g_stmt_switch` name in the code, the unit has no
file-scope data definition left at all, exactly one `StmtSwitchNs::host()`
returning its single function-local static `StmtSwitchHost`, the `StmtSwitchNs`
method set unchanged (host, one static member, no instance member), no static
method called through an instance handle (D-116), the 8 `StmtSwitch` instance
methods intact, the host trait impl kept, the `impl Stmt` surface of the same
file (2 instance methods + 1 static helper) untouched, and the host layout
owned by `StmtCore.type.ct` (3 fields: e, switch_depth, case_hi).

Usage:
  python3 tools/stmtswitch_state_check.py --check
  python3 tools/stmtswitch_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "StmtSwitch.type.ct")
CORE = os.path.join("selfhost", "ct-ast", "grammar", "StmtCore.type.ct")
NS = "StmtSwitchNs"
HOLDER = "StmtSwitchHost"
ACCESSOR = "host"
SESSION = "stmt_switch_session"
RETIRED = "g_stmt_switch"
# `impl StmtSwitchNs`: host() only.
NS_METHODS = ["host"]
# `impl StmtSwitch for StmtSwitchHost`: the 8 trait instance methods.
METHODS = ["parse_switch_body", "parse_case_value", "parse_label", "label_ahead",
           "label_find", "parse_named_label", "parse_goto", "map_fold_num"]
# `impl Stmt` in the same unit: 2 instance methods + 1 static helper.
STMT_METHODS = ["ensure_label_capacity", "ensure_goto_capacity"]
STMT_STATICS = ["ensure_label_rows"]
# `struct StmtSwitchHost` in StmtCore.type.ct: 3 declarators, unchanged.
CORE_FIELDS = ["e", "switch_depth", "case_hi"]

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
              r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+|int[ \t]+)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")
_PUB_MEMBER_RE = (r"(?m)^[ \t]*pub[ \t]+"
                  r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+"
                  r"|int[ \t]+)(?P<b>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")


def _methods(body):
    """Member definitions at impl-body top level (multi-line or one-line)."""
    out = []
    for rx, grp in ((_MEMBER_RE, "a"), (_PUB_MEMBER_RE, "b")):
        for m in re.finditer(rx, body):
            if m.group(grp) not in out:
                out.append(m.group(grp))
    return out


def check_source(src):
    """Return the list of shape failures for one StmtSwitch unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != [NS]:
        fails.append("the unit file-scope types are %s, expected exactly [%s]"
                     % (sorted(structs), NS))
    else:
        for name in sorted(structs):
            if structs[name][1]:
                fails.append("%s gained fields: %s" % (name, structs[name][1]))
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*void\s*\)\s*\{", code))
    if not definitions:
        definitions = list(re.finditer(
            r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
            + ACCESSOR + r"\s*\(\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one %s::%s() accessor, found %d"
                     % (NS, ACCESSOR, len(definitions)))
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

    ns_body = _impl_body(code, r"\b(?:impl|methods)\s+" + NS + r"\b")
    if ns_body is None:
        fails.append("expected exactly one impl %s block" % NS)
    else:
        names = _statics(ns_body)
        if sorted(names) != sorted(NS_METHODS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (NS, names, NS_METHODS))
        inst = _methods(ns_body)
        if inst:
            fails.append("impl %s gained instance members: %s" % (NS, inst))

    trait_body = _impl_body(code, r"\b(?:impl|methods)\s+StmtSwitch\s+for\s+" + HOLDER + r"\b")
    if trait_body is None:
        fails.append("expected impl StmtSwitch for " + HOLDER)
    else:
        found = _methods(trait_body)
        if sorted(found) != sorted(METHODS):
            fails.append("impl StmtSwitch for %s instance methods changed: "
                         "%s" % (HOLDER, found))
        if re.search(r"(?m)^[ \t]*(?:pub\s+)?static\s[^\n;{}]*\([^;{}]*\)\s*\{",
                     trait_body):
            fails.append("a static method was added to impl StmtSwitch for "
                         + HOLDER)

    stmt_body = _impl_body(code, r"\b(?:impl|methods)\s+Stmt\b")
    if stmt_body is None:
        fails.append("expected exactly one impl Stmt block")
    else:
        found = _methods(stmt_body)
        if sorted(found) != sorted(STMT_METHODS):
            fails.append("impl Stmt instance methods of the unit changed: %s"
                         % found)
        stat = _statics(stmt_body)
        if sorted(stat) != sorted(STMT_STATICS):
            fails.append("impl Stmt static methods of the unit changed: %s"
                         % stat)

    return fails


def check_core(src):
    """The host layout stays in StmtCore.type.ct: 3 declarators, same names."""
    fails = []
    dg = _dg09()
    structs = dg._structs(src)
    if HOLDER not in structs:
        fails.append("%s has no struct %s definition" % (CORE, HOLDER))
        return fails
    fields = " ".join(structs[HOLDER][1])
    if len(structs[HOLDER][1]) != len(CORE_FIELDS):
        fails.append("%s field count is %d, expected %d (%s)"
                     % (HOLDER, len(structs[HOLDER][1]), len(CORE_FIELDS),
                        fields))
    declared = [re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", h)
                for h in structs[HOLDER][1]]
    names = [m.group(1) for m in declared if m]
    for name in CORE_FIELDS:
        if names.count(name) != 1:
            fails.append("%s lost its %s declarator" % (HOLDER, name))
    return fails


def _positive():
    ns_body = ""
    trait_body = "\n".join(
        "    int %s(int n, long *out)\n    {\n"
        "        (void)n;\n        (void)out;\n        return 0;\n    }" % n
        for n in METHODS)
    stmt_body = "\n".join(
        "    pub int %s(int need)\n    {\n        (void)need;\n"
        "        return 0;\n    }" % n
        for n in STMT_METHODS)
    stmt_body = (
        "    static int ensure_label_rows(Vec<LabelRow> *rows, int need)\n"
        "    {\n        (void)rows;\n        (void)need;\n        return 0;\n"
        "    }\n" + stmt_body)
    return """
namespace grammar;
impl Stmt {
%s
}
/* REF-3c O7.7: the one host instance is reached through an explicit
   static-only namespace. no-state: the namespace carries no state of its
   own; the instance and the role's state stay on `StmtSwitchHost`. */
pub struct StmtSwitchNs {
}
impl StmtSwitchNs {
    pub static struct StmtSwitchHost *host()
    {
        static struct StmtSwitchHost stmt_switch_session;
        return &stmt_switch_session;
    }
%s
}
impl StmtSwitch for StmtSwitchHost {
%s
}
""" % (stmt_body, ns_body, trait_body)


POSITIVE = _positive()

CORE_POSITIVE = """
namespace grammar;
pub struct StmtSwitchHost {
    struct Stmt *e;
    int switch_depth;
    int case_hi;
};
"""


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    def ccase(name, src, want_ok):
        got = check_core(src)
        if bool(got) == want_ok:
            failures.append("core/%s: %r" % (name, got))

    STORE = ("        static struct StmtSwitchHost stmt_switch_session;\n"
             "        return &stmt_switch_session;")
    ccase("positive", CORE_POSITIVE, True)
    ccase("field_dropped",
          CORE_POSITIVE.replace("    int case_hi;\n", ""), False)
    ccase("no_type", CORE_POSITIVE.replace("StmtSwitchHost", "Other"), False)
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "        return &g_stmt_switch;")
         .replace("pub struct StmtSwitchNs {",
                  "static struct StmtSwitchHost g_stmt_switch;\n"
                  "pub struct StmtSwitchNs {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &stmt_switch_session;",
                          "return &g_stmt_switch;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("/* REF-3c O7.7:",
                          "/* retired g_stmt_switch: REF-3c O7.7:"),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace(
             "static struct StmtSwitchHost stmt_switch_session;",
             "static struct StmtSwitchHost *stmt_switch_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "        return &stmt_switch_session;",
             "        static struct StmtSwitchHost other;\n"
             "        return &stmt_switch_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &stmt_switch_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct StmtSwitchHost *host()",
                          "pub static struct StmtSwitchHost *get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("        return &stmt_switch_session;",
                          "        stmt_switch_session->parse_goto();\n"
                          "        return &stmt_switch_session;"),
         False)
    case("extra_ns_method",
         POSITIVE.replace("impl StmtSwitchNs {\n",
                          "impl StmtSwitchNs {\n"
                          "    pub static struct StmtSwitchHost *get()\n"
                          "    {\n"
                          "        static struct StmtSwitchHost other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("ns_instance_member",
         POSITIVE.replace("impl StmtSwitchNs {\n",
                          "impl StmtSwitchNs {\n"
                          "    int ci_extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("method_removed",
         POSITIVE.replace(
             "    int parse_goto(int n, long *out)\n"
             "    {\n        (void)n;\n        (void)out;\n        return 0;\n"
             "    }", ""),
         False)
    case("static_method_added",
         POSITIVE.replace("impl StmtSwitch for StmtSwitchHost {\n",
                          "impl StmtSwitch for StmtSwitchHost {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("ns_field_added",
         POSITIVE.replace("pub struct StmtSwitchNs {\n}",
                          "pub struct StmtSwitchNs {\n    int x;\n}"),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl StmtSwitch for StmtSwitchHost {\n", ""),
         False)
    case("second_unit_type",
         POSITIVE.replace("pub struct StmtSwitchNs {",
                          "pub struct ExtraNs {\n}\n"
                          "pub struct StmtSwitchNs {", 1),
         False)
    case("stmt_method_removed",
         POSITIVE.replace(
             "    pub int ensure_goto_capacity(int need)\n"
             "    {\n        (void)need;\n        return 0;\n    }\n", ""),
         False)
    case("stmt_helper_removed",
         POSITIVE.replace(
             "    static int ensure_label_rows(Vec<LabelRow> *rows, int need)\n"
             "    {\n        (void)rows;\n        (void)need;\n        return 0;\n"
             "    }\n", ""),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("pub struct StmtSwitchNs {",
                          "static int g_extra_count;\n"
                          "pub struct StmtSwitchNs {", 1),
         False)

    if failures:
        for f in failures:
            print("stmtswitch_state_check selftest: FAIL: " + f)
        return 1
    print("stmtswitch_state_check selftest: ok (24 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong return, wrong "
          "accessor, instance-handle call, extra ns method, ns instance member, "
          "method removed, static method added, ns field added, trait impl "
          "gone, second unit type, Stmt method/helper removed, second "
          "file-scope value; core positive, field dropped, no type)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--check", action="store_true")
    g.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    fails = []
    for rel, fn, what in ((TARGET, check_source, "unit"),
                          (CORE, check_core, "layout")):
        path = os.path.join(ROOT, rel)
        if not os.path.isfile(path):
            print("stmtswitch_state_check: no %s" % path, file=sys.stderr)
            return 2
        src = open(path, encoding="utf-8").read()
        fails.extend("%s: %s" % (what, f) for f in fn(src))
    if fails:
        for f in fails:
            print("stmtswitch_state_check: FAIL: " + f)
        return 1
    print("stmtswitch_state_check: ok (no g_stmt_switch in %s; the unit has no "
          "file-scope data left; StmtSwitchNs::host() returns the one "
          "function-local static StmtSwitchHost; the 8 StmtSwitch trait methods, "
          "the 2 impl Stmt methods and its 1 static helper remain; %s keeps the "
          "3-declarator StmtSwitchHost)" % (TARGET, CORE))
    return 0


if __name__ == "__main__":
    sys.exit(main())
