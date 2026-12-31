#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the TirEntry host is function-scope.

`tir/TBuilder.type.ct` kept the one `TirEntry` instance in the file-scope
value definition `static struct TirEntry g_tirentry;` (D-117 (b), register
row `selfhost/ct-ast/tir/TBuilder.type.ct:3040 g_tirentry`).  Stage II deletes
that definition and holds the same process-lifetime instance in a
function-local `static struct TirEntry tirentry_session;` inside the existing
`TirEntry::get()` accessor, which sets `tb = &g_tb` and returns its address.
`--class b` drops 101 -> 100 with no new file-scope data, no new (a) value, no
new type/field/method and no `char *`/goto.

`TirEntry::get()` is the cross-unit accessor (`Lower.h.ct:950/1048`,
`LowerEntry.type.ct:167`, `Driver.h.ct:1445`); its name, signature and
visibility are unchanged and no new get()/method/type/field is added.  The
companion file-scope `static struct TBuilder g_tb;` (the next slice's target),
the 6-field / 14-method `TBuilder` host and its two trait impls stay untouched;
`g_pkg` / `g_pat` live elsewhere and are not touched.  TirEntry has no trait
impl in this unit (no vptr initialiser); the two round seed re-sign,
`check-seed` and the TIR/IR behaviour fixtures still gate the source change.

The checker pins: no `g_tirentry` name left in the code, the unit's only
file-scope data definition is `g_tb`, the eight file-scope structs and their
layouts (TBuilder 6 fields / TirEntry 1 pointer field), exactly one
`TirEntry::get()` returning its single function-local static `tirentry_session`
after setting `.tb = &g_tb`, the 2 static + 4 instance `impl TirEntry` members,
the two `TBuilder` trait impls with 6 + 8 instance methods, and no trait impl
for TirEntry.

Usage:
  python3 tools/tirentry_state_check.py --check
  python3 tools/tirentry_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "tir", "TBuilder.type.ct")
HOLDER = "TirEntry"
ACCESSOR = "get"
SESSION = "tirentry_session"
RETIRED = "g_tirentry"
KEPT_GLOBAL = "g_tb"
STATIC_MEMBERS = ["get", "ct_tir_shadow_on"]
INSTANCE_MEMBERS = ["ct_tir_build_program", "ct_tir_shadow_program",
                    "ct_tir_build_unit", "ct_tir_shadow_unit"]
UNIT_STRUCTS = ["BuildContext", "TbState", "TypeBuilder", "ExprBuilder",
                "StmtBuilder", "BlockBuilder", "TBuilder", "TirEntry"]
STRUCT_FIELDS = {
    "BuildContext": ["struct Arena *arena", "struct Symbols *sym",
                     "struct TypeCheck *ty"],
    "TbState": ["struct BuildContext *ctx", "struct TModule *m", "int unit",
                "int file", "int scope", "int func_decl", "int self_type",
                "int in_template", "int ret_type", "int mod_unit",
                "int *stack", "int nstack", "int stackcap", "int failed"],
    "TypeBuilder": ["struct TbState *st"],
    "ExprBuilder": ["struct TbState *st", "struct TypeBuilder *types",
                    "struct StmtBuilder *stmts", "int depth"],
    "StmtBuilder": ["struct TbState *st", "struct TypeBuilder *types",
                    "struct ExprBuilder *exprs", "struct BlockBuilder *blocks"],
    "BlockBuilder": ["struct TbState *st", "struct StmtBuilder *stmts"],
    "TBuilder": ["struct BuildContext ctx", "struct TbState st",
                 "struct TypeBuilder types", "struct ExprBuilder exprs",
                 "struct StmtBuilder stmts", "struct BlockBuilder blocks"],
    "TirEntry": ["struct TBuilder *tb"],
}
TRAIT_IMPLS = {
    "TBuilderOps": ["build", "top_decl", "instances", "fault",
                    "record_structs", "record_adts"],
    "TBuilderDeclOps": ["func_decl", "struct_decl", "enum_decl",
                        "typedef_decl", "global_decl", "impl_decl",
                        "overload_suffix", "add_inst"],
}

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


def check_source(src):
    """Return the list of shape failures for one TBuilder unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if [(r["name"], r["class"]) for r in rows] != [(KEPT_GLOBAL, "b")]:
        fails.append("file-scope data is %s, expected only the kept (b) %s"
                     % ([(r["name"], r["class"]) for r in rows],
                        KEPT_GLOBAL))
    if not re.search(r"\bstatic\s+struct\s+TBuilder\s+g_tb\s*;", code):
        fails.append("the kept file-scope g_tb definition is gone")
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    structs = dg._structs(src)
    if sorted(structs) != sorted(UNIT_STRUCTS):
        fails.append("the unit file-scope type set changed: %s"
                     % sorted(structs))
    for name in UNIT_STRUCTS:
        if name not in structs:
            continue
        got = list(structs[name][1])
        if got != STRUCT_FIELDS[name]:
            fails.append("%s fields are %s, expected %s"
                         % (name, got, STRUCT_FIELDS[name]))

    if re.search(r"\b(?:impl|methods)\s+[A-Za-z_][A-Za-z0-9_]*\s+for\s+TirEntry\b",
                 code):
        fails.append("TirEntry gained a trait impl")

    # The inherent impl: get() remains a pub static accessor with its single
    # function-local static; ct_tir_shadow_on stays a pure static; the four
    # build/shadow entries stay instance methods.
    intended = _impl_bodies(code, r"\b(?:impl|methods)\s+TirEntry\b")
    if len(intended) != 1:
        fails.append("expected exactly one `impl TirEntry` block, found %d"
                     % len(intended))
    else:
        statics, inst = [], []
        for head in _top_members(intended[0]):
            if re.search(r"\bstatic\b", head):
                statics.append(_member_name(head))
            else:
                inst.append(_member_name(head))
        if statics != STATIC_MEMBERS:
            fails.append("impl TirEntry static members are %s, expected %s"
                         % (statics, STATIC_MEMBERS))
        if inst != INSTANCE_MEMBERS:
            fails.append("impl TirEntry instance members are %s, expected %s"
                         % (inst, INSTANCE_MEMBERS))

    accessors = list(re.finditer(
        r"\bpub\s+static\s+struct\s+TirEntry\s*\*\s*" + ACCESSOR
        + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(accessors) != 1:
        fails.append("expected exactly one pub static TirEntry::get() "
                     "accessor, found %d" % len(accessors))
    else:
        body = _brace_body(code, accessors[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+TirEntry\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if stores != [SESSION]:
            fails.append("get() has function-local static TirEntry stores "
                         "%s, expected exactly [%s]" % (stores, SESSION))
        if not re.search(r"\b" + re.escape(SESSION) + r"\s*\.\s*tb\s*=\s*"
                         r"&\s*" + KEPT_GLOBAL + r"\s*;", body):
            fails.append("get() does not set the local static's tb to "
                         "&g_tb")
        if not re.search(r"\breturn\s*&\s*" + re.escape(SESSION)
                         + r"\s*;", body):
            fails.append("get() does not return the address of its local "
                         "static")
        extra = re.findall(r"(?m)^[ \t]*static\b[^\n;]*;", body)
        if len(extra) != 1:
            fails.append("get() declares %d local statics, expected 1"
                         % len(extra))
        if re.search(r"(?:->|\.)\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("get() calls a method through an instance handle")

    # The TBuilder host keeps its two trait impls and all 14 instance methods.
    for trait, methods in TRAIT_IMPLS.items():
        blocks = _impl_bodies(
            code, r"\b(?:impl|methods)\s+" + trait + r"\s+for\s+TBuilder\b")
        if len(blocks) != 1:
            fails.append("expected exactly one `impl %s for TBuilder` block, "
                         "found %d" % (trait, len(blocks)))
            continue
        names, statics = [], []
        for head in _top_members(blocks[0]):
            if re.search(r"\bstatic\b", head):
                statics.append(_member_name(head))
            else:
                names.append(_member_name(head))
        if statics:
            fails.append("impl %s for TBuilder gained static members %s"
                         % (trait, statics))
        if names != methods:
            fails.append("impl %s for TBuilder methods are %s, expected %s"
                         % (trait, names, methods))
    extra_tboot = re.findall(
        r"\b(?:impl|methods)\s+[A-Za-z_][A-Za-z0-9_]*\s+for\s+TBuilder\b", code)
    if len(extra_tboot) != len(TRAIT_IMPLS):
        fails.append("TBuilder trait impl count is %d, expected %d"
                     % (len(extra_tboot), len(TRAIT_IMPLS)))
    return fails


# --- selftest fixtures -----------------------------------------------------
def _struct_text(name):
    return ("pub struct %s {\n" % name
            + "".join("    %s;\n" % f for f in STRUCT_FIELDS[name])
            + "}\n")


POSITIVE = (
    "namespace tir;\n"
    + "".join(_struct_text(n) for n in UNIT_STRUCTS)
    + "static struct TBuilder g_tb;\n"
    "impl TirEntry {\n"
    "pub static struct TirEntry *get()\n"
    "{\n"
    "    static struct TirEntry tirentry_session;\n"
    "\n"
    "    tirentry_session.tb = &g_tb;\n"
    "    return &tirentry_session;\n"
    "}\n"
    "    pub static int ct_tir_shadow_on(void){ return 0; }\n"
    "    pub int ct_tir_build_program(){ return 0; }\n"
    "    pub int ct_tir_shadow_program(){ return 0; }\n"
    "    pub int ct_tir_build_unit(){ return 0; }\n"
    "    pub int ct_tir_shadow_unit(){ return 0; }\n"
    "}\n"
    "impl TBuilderOps for TBuilder {\n"
    + "".join("    pub int %s(){ return 0; }\n" % m
              for m in TRAIT_IMPLS["TBuilderOps"])
    + "}\n"
    "impl TBuilderDeclOps for TBuilder {\n"
    + "".join("    pub int %s(){ return 0; }\n" % m
              for m in TRAIT_IMPLS["TBuilderDeclOps"])
    + "}\n")


def selftest():
    failures = []

    def case(name, src, want_ok):
        fails = check_source(src)
        if want_ok and fails:
            failures.append("%s: expected pass, got %s" % (name, fails))
        if not want_ok and not fails:
            failures.append("%s: expected failure, got pass" % name)

    case("positive", POSITIVE, True)
    case("retired_definition", POSITIVE.replace(
        "impl TirEntry {\n",
        "static struct TirEntry g_tirentry;\nimpl TirEntry {\n", 1), False)
    case("retired_code", POSITIVE.replace(
        "return &tirentry_session;", "return &g_tirentry;"), False)
    case("retired_in_comment_ok", POSITIVE.replace(
        "impl TirEntry {\n", "/* was g_tirentry */\nimpl TirEntry {\n", 1),
        True)
    case("no_local_store", POSITIVE.replace(
        "    static struct TirEntry tirentry_session;\n", ""), False)
    case("handle_store", POSITIVE.replace(
        "static struct TirEntry tirentry_session;",
        "static struct TirEntry *tirentry_session;"), False)
    case("two_local_stores", POSITIVE.replace(
        "    static struct TirEntry tirentry_session;\n",
        "    static struct TirEntry tirentry_session;\n"
        "    static struct TirEntry other;\n"), False)
    case("wrong_session_name", POSITIVE.replace(
        "tirentry_session", "tir_entry_session"), False)
    case("wrong_return", POSITIVE.replace(
        "return &tirentry_session;", "return 0;"), False)
    case("missing_tb_seed", POSITIVE.replace(
        "    tirentry_session.tb = &g_tb;\n", ""), False)
    case("wrong_tb_target", POSITIVE.replace(
        "tirentry_session.tb = &g_tb;", "tirentry_session.tb = 0;"), False)
    case("instance_handle_call", POSITIVE.replace(
        "return &tirentry_session;",
        "tirentry_session.ct_tir_build_program();\n"
        "    return &tirentry_session;"), False)
    case("extra_static_method", POSITIVE.replace(
        "    pub static int ct_tir_shadow_on(void){ return 0; }\n",
        "    pub static int ct_tir_shadow_on(void){ return 0; }\n"
        "    pub static int extra(){ return 0; }\n"), False)
    case("get_not_static", POSITIVE.replace(
        "pub static struct TirEntry *get()",
        "pub struct TirEntry *get()"), False)
    case("get_not_pub", POSITIVE.replace(
        "pub static struct TirEntry *get()",
        "static struct TirEntry *get()"), False)
    case("instance_method_removed", POSITIVE.replace(
        "    pub int ct_tir_shadow_unit(){ return 0; }\n", ""), False)
    case("instance_method_added", POSITIVE.replace(
        "    pub int ct_tir_shadow_unit(){ return 0; }\n",
        "    pub int ct_tir_shadow_unit(){ return 0; }\n"
        "    pub int extra(){ return 0; }\n"), False)
    case("instance_method_made_static", POSITIVE.replace(
        "    pub int ct_tir_shadow_unit(){ return 0; }\n",
        "    pub static int ct_tir_shadow_unit(){ return 0; }\n"), False)
    case("field_added", POSITIVE.replace(
        "    struct TBuilder *tb;\n",
        "    struct TBuilder *tb;\n    int extra;\n", 1), False)
    case("field_dropped", POSITIVE.replace(
        "    struct TBuilder *tb;\n", "", 1), False)
    case("new_file_scope_data", POSITIVE.replace(
        "static struct TBuilder g_tb;\n",
        "static struct TBuilder g_tb;\nstatic int g_extra_count;\n", 1),
        False)
    case("g_tb_dropped", POSITIVE.replace(
        "static struct TBuilder g_tb;\n", "", 1), False)
    case("g_tb_handle_added", POSITIVE.replace(
        "static struct TBuilder g_tb;\n",
        "static struct TBuilder g_tb;\nstatic struct TBuilder *g_tb2;\n",
        1), False)
    case("new_unit_type", POSITIVE.replace(
        "static struct TBuilder g_tb;\n",
        "pub struct ExtraKind {\n    int x;\n}\n"
        "static struct TBuilder g_tb;\n", 1), False)
    case("trait_impl_added", POSITIVE.replace(
        "impl TirEntry {\n",
        "impl TirEntryOps for TirEntry {\n    pub void x(){ }\n}\n"
        "impl TirEntry {\n", 1), False)
    case("tbuilder_trait_method_removed", POSITIVE.replace(
        "    pub int add_inst(){ return 0; }\n", ""), False)
    case("tbuilder_trait_method_added", POSITIVE.replace(
        "    pub int add_inst(){ return 0; }\n",
        "    pub int add_inst(){ return 0; }\n"
        "    pub int extra(){ return 0; }\n"), False)
    case("tbuilder_trait_static_added", POSITIVE.replace(
        "    pub int add_inst(){ return 0; }\n",
        "    pub int add_inst(){ return 0; }\n"
        "    pub static int extra(){ return 0; }\n"), False)
    case("tbuilder_field_dropped", POSITIVE.replace(
        "    struct BuildContext ctx;\n", "", 1), False)
    case("no_impl", POSITIVE.replace("impl TirEntry {\n", "impl Other {\n"),
        False)

    if failures:
        for f in failures:
            print("tirentry_state_check selftest: FAIL: " + f)
        return 1
    print("tirentry_state_check selftest: ok (31 cases: positive, retired "
          "definition/code/comment, no local store, handle store, two local "
          "stores, wrong session name, wrong return, missing/wrong tb seed, "
          "instance-handle call, extra static method, get not static/pub, "
          "instance method removed/added/made static, field added/dropped, "
          "new file-scope data, g_tb dropped/handle, new unit type, trait "
          "impl added, TBuilder trait method removed/added/static, TBuilder "
          "field dropped, no impl)")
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
        print("tirentry_state_check: missing %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("tirentry_state_check: FAIL: " + f)
        return 1
    print("tirentry_state_check: ok (no g_tirentry in %s; only file-scope "
          "data is the kept g_tb; the eight struct layouts, 2 static + 4 "
          "instance impl TirEntry members and the 6 + 8 TBuilder trait "
          "methods are unchanged; get() sets its one function-local static's "
          "tb and returns it)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
