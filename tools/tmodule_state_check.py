#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the TModule host is function-scope.

`tir/TModule.type.ct` kept the one `TModule` instance in the file-scope value
definition `static struct TModule g_tir;` (D-117 (b), register row
`selfhost/ct-ast/tir/TModule.type.ct:252 g_tir`).  Stage II deletes that
definition and holds the same process-lifetime instance in a function-local
`static struct TModule t_module_session;` inside the existing `TModule::get()`
accessor, which returns its address.  `--class b` drops 103 -> 102 with no new
file-scope data, no new (a) value, no new type/field/method and no `char *`/
goto.

`TModule::get()` is the cross-unit accessor (`TBuilder.type.ct:2441`,
`LirExpect.type.ct:152`, `Lower.h.ct:930`, `Lower.h.ct:1035`); its name,
signature and visibility are unchanged and no new get()/method/type/field is
added.  TModule has no trait impl in this unit (no vptr initialiser); the two
round seed re-sign, `check-seed` and the TIR/IR behaviour fixtures still gate
the source change.  The unit owns no other file-scope data after this slice;
`g_pkg` / `g_pat` live elsewhere and are not touched.

The checker pins: no `g_tir` name left in the code, the unit has no file-scope
data definitions and no file-scope type definitions, exactly one
`TModule::get()` returning its single function-local static `TModule`
(`t_module_session`), the 8 `impl TModule` blocks with exactly the 5 static
members (get + the 4 pure static helpers) and 89 instance members (including
the six const views and graph_has_cycle), the 6-field `TModule` layout in
`TModuleTypes.type.ct`, and no trait impl for TModule.

Usage:
  python3 tools/tmodule_state_check.py --check
  python3 tools/tmodule_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "tir", "TModule.type.ct")
TYPES_TARGET = os.path.join("selfhost", "ct-ast", "tir", "TModuleTypes.type.ct")
HOLDER = "TModule"
ACCESSOR = "get"
SESSION = "t_module_session"
RETIRED = "g_tir"
INHERENT_INSTANCE = 89
STATIC_MEMBERS = ["get", "tir_free_param", "tir_reserve", "tir_type_kind",
                  "tmod_spelling_free"]
REQUIRED_INSTANCE = [
    "stats_view", "files_view", "pools_view", "body_view", "adt_view",
    "graph_view", "graph_has_cycle",
]
HOST_FIELDS = ["pools", "body", "adt", "files", "graph", "stats"]

_DG09 = None


def _dg09():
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


def _impl_bodies(code, header):
    return [_brace_body(code, m.end() - 1)
            for m in re.finditer(header + r"\s*\{", code)]


def _top_members(body):
    """Top-level member heads (method definitions) inside an impl body."""
    i, n, out = 0, len(body), []
    while i < n:
        while i < n and body[i].isspace():
            i += 1
        if i >= n:
            break
        start = i
        while i < n and body[i] != "{":
            i += 1
        if i >= n:
            break
        out.append(body[start:i].strip())
        depth = 0
        while i < n:
            if body[i] == "{":
                depth += 1
            elif body[i] == "}":
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
    return out


def _member_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", head)
    return m.group(1) if m else None


def check_source(src, types_src=None):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still has file-scope data definitions: %s"
                     % [(r["name"], r["class"]) for r in rows])
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    structs = dg._structs(src)
    if structs:
        fails.append("the unit gained file-scope type definitions: %s"
                     % sorted(structs))

    if re.search(r"\b(?:impl|methods)\s+[A-Za-z_][A-Za-z0-9_]*\s+for\s+TModule\b", code):
        fails.append("TModule gained a trait impl")

    # p85_inventory's impl-header parser scans back to the previous `;`/`{`/`}`;
    # the unit's #define block would otherwise hide the first impl header and
    # free_fn_check would report get()/the views as free functions.  The
    # namespace terminator must stay directly in front of the first impl.
    first_impl = code.find("impl TModule")
    ns = code.rfind("namespace tir;", 0, max(first_impl, 0))
    if first_impl < 0 or ns < 0 or code[ns + len("namespace tir;"):first_impl].strip():
        fails.append("namespace tir; no longer directly precedes the first "
                     "impl TModule (the free_fn_check header terminator)")

    accessors = list(re.finditer(
        r"\bpub\s+static\s+struct\s+TModule\s*\*\s*" + ACCESSOR
        + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(accessors) != 1:
        fails.append("expected exactly one pub static TModule::get(void) "
                     "accessor, found %d" % len(accessors))
    else:
        body = _brace_body(code, accessors[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+TModule\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("get() has %d function-local static TModule stores, "
                         "expected 1" % len(stores))
        else:
            if stores[0] != SESSION:
                fails.append("get() function-local static is named %s, "
                             "expected %s" % (stores[0], SESSION))
            if not re.search(r"\breturn\s*&\s*" + re.escape(stores[0])
                             + r"\s*;", body):
                fails.append("get() does not return its local static")
        if re.search(r"(?:->|\.)\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("get() calls a method through an instance handle")

    blocks = _impl_bodies(code, r"\b(?:impl|methods)\s+TModule\b")
    if not blocks:
        fails.append("no impl TModule block found")
    statics, inst = [], []
    for block in blocks:
        for head in _top_members(block):
            if re.search(r"\bstatic\b", head):
                statics.append(_member_name(head))
            else:
                inst.append(_member_name(head))
    if sorted(statics) != sorted(STATIC_MEMBERS):
        fails.append("impl TModule static members are %s, expected %s"
                     % (sorted(statics), sorted(STATIC_MEMBERS)))
    if len(inst) != INHERENT_INSTANCE:
        fails.append("impl TModule has %d instance members, expected %d"
                     % (len(inst), INHERENT_INSTANCE))
    for name in REQUIRED_INSTANCE:
        if name not in inst:
            fails.append("impl TModule lost the required instance member %s"
                         % name)

    if types_src is not None:
        tcode = dg.preprocess(types_src)
        m = re.search(r"pub\s+struct\s+TModule\s*\{(.*?)\}", tcode, re.S)
        if not m:
            fails.append("the TModule struct declaration is gone")
        else:
            fields = []
            for line in m.group(1).splitlines():
                line = line.strip()
                if not line or ";" not in line:
                    continue
                stmt = line.split(";")[0].strip()
                mm = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", stmt)
                if mm:
                    fields.append(mm.group(1))
            if fields != HOST_FIELDS:
                fails.append("TModule fields changed: %s" % fields)
    return fails


# --- selftest fixtures -----------------------------------------------------
POSITIVE_TYPES = (
    "pub struct TModule {\n"
    + "".join("    int %s;\n" % f for f in ("pools", "body", "adt", "files",
                                            "graph", "stats"))
    + "}\n")

_INSTANCE = REQUIRED_INSTANCE + ["tmod_x%d" % i
                                 for i in range(INHERENT_INSTANCE
                                                - len(REQUIRED_INSTANCE))]

POSITIVE = (
    "namespace tir;\n"
    "impl TModule {\n"
    "pub static struct TModule *get(void)\n"
    "{\n"
    "    static struct TModule t_module_session;\n"
    "    return &t_module_session;\n"
    "}\n"
    "}\n"
    "impl TModule {\n"
    + "".join("    static int %s(int x){ return x; }\n" % n
              for n in STATIC_MEMBERS if n != "get")
    + "}\n"
    "impl TModule {\n"
    + "".join("    pub int %s(){ return 0; }\n" % n for n in _INSTANCE)
    + "}\n")


def selftest():
    failures = []

    def case(name, src, want_ok, types_src=POSITIVE_TYPES):
        fails = check_source(src, types_src)
        if want_ok and fails:
            failures.append("%s: expected pass, got %s" % (name, fails))
        if not want_ok and not fails:
            failures.append("%s: expected failure, got pass" % name)

    case("positive", POSITIVE, True)
    case("retired_definition", POSITIVE.replace(
        "impl TModule {\n", "static struct TModule g_tir;\nimpl TModule {\n", 1),
        False)
    case("retired_code", POSITIVE.replace(
        "return &t_module_session;", "return &g_tir;"), False)
    case("retired_in_comment_ok", POSITIVE.replace(
        "impl TModule {\n", "/* was g_tir */\nimpl TModule {\n", 1), True)
    case("no_local_store", POSITIVE.replace(
        "    static struct TModule t_module_session;\n", ""), False)
    case("handle_store", POSITIVE.replace(
        "static struct TModule t_module_session;",
        "static struct TModule *t_module_session;"), False)
    case("two_local_stores", POSITIVE.replace(
        "    static struct TModule t_module_session;\n",
        "    static struct TModule t_module_session;\n"
        "    static struct TModule other;\n"), False)
    case("wrong_session_name", POSITIVE.replace(
        "t_module_session", "module_session"), False)
    case("wrong_return", POSITIVE.replace(
        "return &t_module_session;", "return 0;"), False)
    case("instance_handle_call", POSITIVE.replace(
        "return &t_module_session;",
        "t_module_session.tmod_x0();\n    return &t_module_session;"), False)
    case("extra_static_method", POSITIVE.replace(
        "    static int tir_free_param(int x){ return x; }\n",
        "    static int tir_free_param(int x){ return x; }\n"
        "    static int extra(){ return 0; }\n"), False)
    case("get_not_pub", POSITIVE.replace(
        "pub static struct TModule *get(void)",
        "static struct TModule *get(void)"), False)
    case("instance_method_removed", POSITIVE.replace(
        "    pub int tmod_x0(){ return 0; }\n", ""), False)
    case("instance_method_added", POSITIVE.replace(
        "    pub int tmod_x0(){ return 0; }\n",
        "    pub int tmod_x0(){ return 0; }\n"
        "    pub int extra(){ return 0; }\n"), False)
    case("instance_method_made_static", POSITIVE.replace(
        "    pub int tmod_x0(){ return 0; }\n",
        "    pub static int tmod_x0(){ return 0; }\n"), False)
    case("required_view_removed", POSITIVE.replace(
        "    pub int graph_view(){ return 0; }\n", ""), False)
    case("field_added", POSITIVE, False, POSITIVE_TYPES.replace(
        "    int stats;\n", "    int stats;\n    int extra;\n"))
    case("field_dropped", POSITIVE, False, POSITIVE_TYPES.replace(
        "    int stats;\n", ""))
    case("new_file_scope_data", POSITIVE.replace(
        "impl TModule {\n", "static int g_extra_count;\nimpl TModule {\n", 1),
        False)
    case("new_unit_type", POSITIVE.replace(
        "impl TModule {\n", "pub struct ExtraKind {\n}\n\nimpl TModule {\n", 1),
        False)
    case("trait_impl_added", POSITIVE.replace(
        "impl TModule {\n",
        "impl TModuleOps for TModule {\n    pub void x(){ }\n}\nimpl TModule {\n",
        1), False)
    case("namespace_terminator_lost", POSITIVE.replace(
        "namespace tir;\nimpl TModule {", "namespace tir;\n#define EXTRA 1\nimpl TModule {", 1),
        False)
    case("no_impl", POSITIVE.replace("impl TModule {\n", "impl Other {\n"), False)

    if failures:
        for f in failures:
            print("tmodule_state_check selftest: FAIL: " + f)
        return 1
    print("tmodule_state_check selftest: ok (23 cases: positive, retired "
          "definition, retired code, retired name in comment ok, no local "
          "store, handle store, two local stores, wrong session name, wrong "
          "return, instance-handle call, extra static method, get not pub, "
          "instance method removed/added/made static, required view removed, "
          "field added/dropped, new file-scope data, new unit type, trait "
          "impl added, no impl, namespace terminator lost)")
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
    types_path = os.path.join(ROOT, TYPES_TARGET)
    if not os.path.isfile(path) or not os.path.isfile(types_path):
        print("tmodule_state_check: missing %s or %s" % (path, types_path),
              file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    types_src = open(types_path, encoding="utf-8").read()
    fails = check_source(src, types_src)
    if fails:
        for f in fails:
            print("tmodule_state_check: FAIL: " + f)
        return 1
    print("tmodule_state_check: ok (no g_tir in %s; no file-scope data/type "
          "definitions; get() returns the one function-local static TModule; "
          "5 static + 89 instance impl members, six const views and "
          "graph_has_cycle and the 6-field layout unchanged)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
