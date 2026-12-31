#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the OwnPlanner `OwnPlanner` host is function-scope.

`semantics/OwnershipPlanner.type.ct` kept its `OwnPlanner` instance in the
file-scope value definition `static struct OwnPlanner g_own;` (D-117 (b),
register row `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:269 g_own`).
This slice deletes that definition and holds the same process-lifetime
instance in a function-local `static struct OwnPlanner own_planner_session`
inside the EXISTING `OwnPlanner::get()` accessor, which returns its address.
`OwnRows::own_obj()` now reaches the planner through `OwnPlanner::get()`:
`struct OwnPlanner *o = OwnPlanner::get(); if (!o->rows) o->rows =
&own_rows_session; return o;` -- its own function-local
`static struct StrRetain own_rows_session` from the previous slice is kept
verbatim.  `get()`'s name, `pub static` visibility and
`struct OwnPlanner *` signature are unchanged, as is `own_obj()`'s
signature and `own_state()`'s reader.

`--class b` drops 109 -> 108 with no new file-scope data, no new (a) value,
no new type/field/method, no `char *`/goto and no static method called
through an instance handle (D-116).  The unit now has no mutable file-scope
definition at all -- only the two `const` lookup tables remain.

`OwnPlanner` carries an `impl OwnRec for OwnPlanner` trait impl (7 instance
methods), so the function-local static's vptr initialisation goes through the
same `emit_vptr_stmts` path validated by the earlier stage II slices
(`EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, ...).  The seed is
re-signed and `check-seed` must be byte-identical over two rounds.

`g_pkg` / `g_pat` are untouched.  The stage II probes pin the absolute
`b` / `rows` / `ns_stateful_types` numbers; this slice records `b=108`,
`rows=108` and `ns_stateful_types=15` (the unit never contributed a
zero-field `*Ns` type).

Usage:
  python3 tools/ownplanner_state_check.py --check
  python3 tools/ownplanner_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "semantics",
                      "OwnershipPlanner.type.ct")
HOLDER = "OwnPlanner"
SESSION = "own_planner_session"
ROWS_SESSION = "own_rows_session"
RETIRED = "g_own"
RETIRED_ROWS = "g_own_rows"
GET = "get"
OWN_OBJ = "own_obj"
OWN_STATE = "own_state"

PLANNER_FIELDS = ["rows", "host", "decision", "ret_move"]
RETAIN_FIELDS = ["live", "blocks", "fields", "locals", "pending",
                 "loop_pending", "switch_pending", "branch_hold",
                 "hitparam", "method", "recv"]
TRAIT_METHODS = ["sb_expr_is_zero", "sb_expr_type_text",
                 "sb_ret_place_unsafe", "sb_rhs_fresh", "sb_rhs_place",
                 "adt_owns", "adt_own_kind"]
PLANNER_STATICS = [GET]
PLANNER_INSTANCE = ["own_decide", "own_move_index"]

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


def _declarator_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", head)
    return m.group(1) if m else head


def _call_through_instance(body):
    """True when the body calls a method through an instance handle."""
    return bool(re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body))


def check_source(src):
    """Return the list of shape failures for one OwnershipPlanner unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = [r for r in dg.scan_text(src) if not r["const"]]
    if rows:
        fails.append("non-const file-scope data is %s, expected none "
                     "(g_own and g_own_rows are function-local now)"
                     % sorted(r["name"] for r in rows))
    for table in ("g_scalar_types", "g_life_prefixes"):
        consts = [r for r in dg.scan_text(src)
                  if r["name"] == table and r["const"]]
        if len(consts) != 1:
            fails.append("the const lookup table %s is gone" % table)
    for name in (RETIRED, RETIRED_ROWS):
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)

    structs = dg._structs(src)
    for name, want in ((HOLDER, PLANNER_FIELDS),
                       ("StrRetain", RETAIN_FIELDS)):
        if name not in structs:
            fails.append("the %s struct is gone" % name)
            continue
        got = [_declarator_name(h) for h in structs[name][1]]
        if got != want:
            fails.append("%s fields are %s, expected %s"
                         % (name, got, want))

    # OwnPlanner's single impl block: get() stays a static accessor and the
    # two instance methods stay instance members.
    impls = list(re.finditer(
        r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\s+OwnPlanner\s*\{", src))
    if len(impls) != 2:
        fails.append("expected exactly two `impl OwnPlanner` blocks, found %d"
                     % len(impls))
    statics = []
    inst = []
    for m in impls:
        impl_body = _brace_body(code, m.end() - 1)
        statics += re.findall(
            r"(?m)^[ \t]*(?:pub[ \t]+)?static\b[^\n]*?\b"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", impl_body)
        inst += re.findall(
            r"(?m)^[ \t]*(?:pub[ \t]+)?(?:int|void)[ \t]+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", impl_body)
    if statics != PLANNER_STATICS:
        fails.append("impl OwnPlanner static members are %s, expected %s"
                     % (statics, PLANNER_STATICS))
    if inst != PLANNER_INSTANCE:
        fails.append("impl OwnPlanner instance members are %s, expected %s"
                     % (inst, PLANNER_INSTANCE))

    get_defs = list(re.finditer(
        r"\bpub\s+static\s+struct\s+OwnPlanner\s*\*\s*" + GET
        + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(get_defs) != 1:
        fails.append("expected exactly one OwnPlanner::get() accessor, "
                     "found %d" % len(get_defs))
    else:
        body = _brace_body(code, get_defs[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+OwnPlanner\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if stores != [SESSION]:
            fails.append("get() has function-local static OwnPlanner stores "
                         "%s, expected exactly [%s]" % (stores, SESSION))
        if not re.search(r"\breturn\s*&\s*" + re.escape(SESSION)
                         + r"\s*;", body):
            fails.append("get() does not return the address of its local "
                         "static")
        extra = re.findall(r"(?m)^[ \t]*static\b[^\n;]*;", body)
        if len(extra) != 1:
            fails.append("get() declares %d local statics, expected 1"
                         % len(extra))
        if _call_through_instance(body):
            fails.append("get() calls a method through an instance handle")

    obj_defs = list(re.finditer(
        r"\bpub\s+static\s+struct\s+OwnPlanner\s*\*\s*"
        + OWN_OBJ + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(obj_defs) != 1:
        fails.append("expected exactly one OwnRows::own_obj() accessor, "
                     "found %d" % len(obj_defs))
    else:
        body = _brace_body(code, obj_defs[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+StrRetain\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if stores != [ROWS_SESSION]:
            fails.append("own_obj() has function-local static StrRetain "
                         "stores %s, expected exactly [%s]"
                         % (stores, ROWS_SESSION))
        gets = re.search(r"struct\s+OwnPlanner\s*\*\s*"
                         r"([A-Za-z_][A-Za-z0-9_]*)\s*=\s*"
                         r"OwnPlanner::get\s*\(\s*\)\s*;", body)
        if not gets:
            fails.append("own_obj() does not take its planner instance "
                         "through OwnPlanner::get()")
        handle = gets.group(1) if gets else r"\x00never"
        if not re.search(r"if\s*\(\s*!\s*" + re.escape(handle)
                         + r"->rows\s*\)\s*" + re.escape(handle)
                         + r"->rows\s*=\s*&\s*"
                         + re.escape(ROWS_SESSION) + r"\s*;", body):
            fails.append("own_obj() no longer seeds its planner's rows with "
                         "its local static")
        if not re.search(r"\breturn\s+" + re.escape(handle) + r"\s*;",
                         body):
            fails.append("own_obj() does not return its planner")
        extra = re.findall(r"(?m)^[ \t]*static\b[^\n;]*;", body)
        if len(extra) != 1:
            fails.append("own_obj() declares %d local statics, expected 1"
                         % len(extra))
        if _call_through_instance(body):
            fails.append("own_obj() calls a method through an instance handle")

    state_defs = list(re.finditer(
        r"\bpub\s+static\s+struct\s+StrRetain\s*\*\s*"
        + OWN_STATE + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(state_defs) != 1:
        fails.append("expected exactly one OwnRows::own_state() accessor, "
                     "found %d" % len(state_defs))
    else:
        body = _brace_body(code, state_defs[0].end() - 1)
        if not re.search(r"return\s*\(\s*struct\s+StrRetain\s*\*\s*\)\s*"
                         r"OwnRows::own_obj\(\)->rows\s*;", body):
            fails.append("own_state() no longer returns "
                         "OwnRows::own_obj()->rows")

    # The OwnRec trait impl for OwnPlanner keeps exactly its seven methods.
    trait_impls = list(re.finditer(
        r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\s+OwnRec\s+for\s+OwnPlanner\s*\{",
        src))
    if len(trait_impls) != 1:
        fails.append("expected exactly one `impl OwnRec for OwnPlanner`, "
                     "found %d" % len(trait_impls))
    else:
        body = _brace_body(code, trait_impls[0].end() - 1)
        found = re.findall(
            r"(?m)^[ \t]*(?:pub[ \t]+)?(?:const[ \t]+)?char[ \t]*\*[ \t]*"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", body)
        found += re.findall(
            r"(?m)^[ \t]*(?:pub[ \t]+)?int[ \t]+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", body)
        if sorted(found) != sorted(TRAIT_METHODS):
            fails.append("trait OwnRec for OwnPlanner methods are %s, "
                         "expected %s" % (found, TRAIT_METHODS))
    return fails


def _positive():
    """A compact source that carries exactly the pinned surface."""
    out = ["namespace semantics;", "",
           "static const char *g_scalar_types[] = { 0 };",
           "static const char *g_life_prefixes[] = { 0 };", "",
           "pub struct OwnHost {", "    int f;", "}", "",
           "pub trait OwnRec {"]
    for n in TRAIT_METHODS:
        ret = "const char *" if n == "sb_expr_type_text" else "int"
        out.append("    %s %s(struct OwnHost *h, int e, int d);"
                   % (ret, n))
    out.append("}")
    out += ["pub struct StrRetain {"]
    out.extend("    int %s;" % f for f in RETAIN_FIELDS)
    out.append("}")
    out += ["pub struct OwnPlanner {"]
    out.extend("    int %s;" % f for f in PLANNER_FIELDS)
    out.append("}")
    out += ["impl OwnPlanner {",
            "    pub static struct OwnPlanner * get()",
            "    {",
            "        static struct OwnPlanner " + SESSION + ";",
            "        return &" + SESSION + ";",
            "    }",
            "}"]
    out += ["impl OwnPlanner {",
            "    pub int own_decide(int n)",
            "    {",
            "        return 0;",
            "    }",
            "    int own_move_index()",
            "    {",
            "        return 0;",
            "    }",
            "}"]
    out += ["impl OwnRows {",
            "    pub static struct OwnPlanner * own_obj(void)",
            "{",
            "    static struct StrRetain " + ROWS_SESSION + ";",
            "    struct OwnPlanner *o = OwnPlanner::get();",
            "    if (!o->rows) o->rows = &" + ROWS_SESSION + ";",
            "    return o;",
            "}",
            "}"]
    out += ["impl OwnRows {",
            "    pub static struct StrRetain * own_state(void)",
            "{",
            "    return (struct StrRetain *)OwnRows::own_obj()->rows;",
            "}",
            "}"]
    out += ["impl OwnRec for OwnPlanner {"]
    for n in TRAIT_METHODS:
        ret = "const char *" if n == "sb_expr_type_text" else "int"
        out.append("    %s %s(struct OwnHost *h, int e, int d)" % (ret, n))
        out.append("    {")
        out.append("        return 0;")
        out.append("    }")
    out.append("}")
    return "\n".join(out)


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = "        static struct OwnPlanner " + SESSION + ";\n"
    ROWS_STORE = "    static struct StrRetain " + ROWS_SESSION + ";\n"
    RET = "        return &" + SESSION + ";\n"
    case("positive", POSITIVE, True)
    case("g_own_file_scope",
         POSITIVE.replace("impl OwnPlanner {",
                          "static struct OwnPlanner g_own;\n\n"
                          "impl OwnPlanner {", 1), False)
    case("g_own_rows_file_scope",
         POSITIVE.replace("impl OwnPlanner {",
                          "static struct StrRetain g_own_rows;\n\n"
                          "impl OwnPlanner {", 1), False)
    case("retired_name_in_comment_ok",
         POSITIVE.replace("impl OwnPlanner {",
                          "/* retired g_own / g_own_rows: */\n"
                          "impl OwnPlanner {", 1), True)
    case("get_no_local_store", POSITIVE.replace(STORE, ""), False)
    case("get_handle_store",
         POSITIVE.replace("static struct OwnPlanner " + SESSION + ";",
                          "static struct OwnPlanner *" + SESSION + ";"),
         False)
    case("get_two_local_stores",
         POSITIVE.replace(STORE, STORE
                          + "        static struct OwnPlanner other;\n"),
         False)
    case("get_wrong_local_name",
         POSITIVE.replace(SESSION, "planner"), False)
    case("get_returns_file_scope",
         POSITIVE.replace(RET, "        return &g_own;\n"), False)
    case("get_returns_wrong",
         POSITIVE.replace(RET, "        return 0;\n"), False)
    case("get_becomes_instance",
         POSITIVE.replace("    pub static struct OwnPlanner * get()",
                          "    pub struct OwnPlanner * get()"), False)
    case("extra_ownplanner_static",
         POSITIVE.replace("impl OwnPlanner {",
                          "impl OwnPlanner {\n"
                          "    pub static int extra(void)\n"
                          "    {\n        return 0;\n    }\n", 1),
         False)
    case("extra_ownplanner_instance",
         POSITIVE.replace("    pub int own_decide(int n)",
                          "    int extra(int n)\n"
                          "    {\n        return 0;\n    }\n\n"
                          "    pub int own_decide(int n)"), False)
    case("own_obj_no_local_store", POSITIVE.replace(ROWS_STORE, ""), False)
    case("own_obj_wrong_local_name",
         POSITIVE.replace(ROWS_SESSION, "other_rows"), False)
    case("own_obj_bypasses_get",
         POSITIVE.replace("struct OwnPlanner *o = OwnPlanner::get();",
                          "struct OwnPlanner *o = 0;"), False)
    case("own_obj_no_guard",
         POSITIVE.replace("if (!o->rows) o->rows = &" + ROWS_SESSION + ";",
                          "o->rows = &" + ROWS_SESSION + ";"), False)
    case("own_obj_returns_wrong",
         POSITIVE.replace("    return o;\n", "    return 0;\n"), False)
    case("own_obj_calls_through_instance",
         POSITIVE.replace("    return o;\n",
                          "    o->own_decide(0);\n    return o;\n"), False)
    case("own_state_changed",
         POSITIVE.replace("return (struct StrRetain *)"
                          "OwnRows::own_obj()->rows;",
                          "return 0;"), False)
    case("ownplanner_field_added",
         POSITIVE.replace("    int ret_move;\n",
                          "    int ret_move;\n    int extra;\n"), False)
    case("strretain_field_dropped",
         POSITIVE.replace("    int recv;\n", ""), False)
    case("own_obj_void_optional",
         POSITIVE.replace("own_obj(void)", "own_obj()"), True)
    case("trait_impl_gone",
         POSITIVE.replace("impl OwnRec for OwnPlanner {", ""), False)
    case("trait_method_removed",
         POSITIVE.replace("int adt_own_kind(struct OwnHost *h, int e, int d)",
                          ""), False)

    if failures:
        for f in failures:
            print("ownplanner_state_check selftest: FAIL: " + f)
        return 1
    print("ownplanner_state_check selftest: ok (25 cases: source positive, "
          "g_own file scope, g_own_rows file scope, retired name in comment "
          "ok, get() no local store, get() handle store, get() two locals, "
          "get() wrong local, get() returns file scope, get() returns wrong, "
          "get() becomes instance, extra OwnPlanner static, extra OwnPlanner "
          "instance, own_obj() no local store, own_obj() wrong local, "
          "own_obj() bypasses get(), own_obj() no guard, own_obj() returns "
          "wrong, own_obj() instance call, own_state() changed, OwnPlanner "
          "field added, StrRetain field dropped, own_obj() without void, "
          "trait impl gone, trait method removed)")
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
        print("ownplanner_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("ownplanner_state_check: FAIL: " + f)
        return 1
    print("ownplanner_state_check: ok (no g_own or g_own_rows at file scope "
          "in %s; OwnPlanner::get() holds its own function-local static and "
          "returns its address; OwnRows::own_obj() reaches the planner "
          "through get() and keeps its own function-local static StrRetain; "
          "own_decide/own_move_index stay instance members)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
