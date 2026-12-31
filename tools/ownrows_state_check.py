#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the OwnRows `StrRetain` and `OwnPlanner` hosts are
function-scope.

`semantics/OwnershipPlanner.type.ct` kept the one `StrRetain` instance in the
file-scope value definition `static struct StrRetain g_own_rows;` (D-117 (b),
register row `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:135
g_own_rows`), and the one `OwnPlanner` instance in the file-scope value
`static struct OwnPlanner g_own;` (register row
`selfhost/ct-ast/semantics/OwnershipPlanner.type.ct:269 g_own`).  Stage II
deletes both definitions and holds the same process-lifetime instances in
function-local `static`s: `static struct StrRetain own_rows_session` inside
the existing `OwnRows::own_obj()` accessor, and
`static struct OwnPlanner own_planner_session` inside the existing
`OwnPlanner::get()` accessor.  `own_obj()` now takes its instance through
`OwnPlanner::get()` and seeds `o->rows` with its own function-local
`StrRetain`.  `--class b` drops 109 -> 108 with no new file-scope data, no
new (a) value, no new type/field/method and no `char *`/goto.

The unit now has no mutable file-scope definition at all -- only the two
`const` lookup tables remain, and the checker pins that.  `OwnPlanner::get()`
keeps its name, `pub static` visibility and `struct OwnPlanner *` signature;
`own_obj()` keeps its name/signature and still returns the same planner;
`own_state()` (plus every `OwnRows` / `OwnRowsPush` / `OwnSession` ... member)
keeps its access spelling.  No `StrRetain::get()` / `OwnPlanner::get()` is
added (no new method), `impl` blocks keep exactly their members, `StrRetain`
keeps its 11 declarators and `OwnPlanner` its 4.

`g_pkg` / `g_pat` are untouched.  The earlier stage II probes pin the
absolute `b` / `rows` / `ns_stateful_types` numbers; this slice records
`b=108`, `rows=108` and `ns_stateful_types=15` (the unit never contributed a
zero-field `*Ns` type; its two (b) rows are now both function-local).

Usage:
  python3 tools/ownrows_state_check.py --check
  python3 tools/ownrows_state_check.py --selftest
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
HOLDER = "StrRetain"
SESSION = "own_rows_session"
PLANNER_SESSION = "own_planner_session"
RETIRED = "g_own_rows"
RETIRED_PLANNER = "g_own"
OWN_OBJ = "own_obj"
OWN_STATE = "own_state"

# The unit's file-scope struct types (loaded at check time from the source).
# These are the exact shapes the unit has today: type name -> declarator count
# for the sparse records, plus the explicit field lists of the two holders.
UNIT_TYPES = [
    "OwnHost", "FldSnap", "sb_live_row", "sb_block_row", "sb_field_row",
    "sb_local_row", "StrRetain", "OwnPlanner", "OwnRecHost", "OwnRows",
    "OwnRowsPush", "OwnSession", "OwnBlock", "OwnText", "OwnType", "OwnRet",
    "OwnFind", "OwnClass",
]
HOST_FIELDS = 26
FIELDS = {
    "FldSnap": ["n", "path", "owner", "defined"],
    "sb_live_row": ["name", "type", "own", "adrop"],
    "sb_block_row": ["blk", "lblk", "kind"],
    "sb_field_row": ["path", "owner", "depth", "maybe"],
    "sb_local_row": ["name", "type", "param", "is_static"],
    "StrRetain": ["live", "blocks", "fields", "locals", "pending",
                  "loop_pending", "switch_pending", "branch_hold",
                  "hitparam", "method", "recv"],
    "OwnPlanner": ["rows", "host", "decision", "ret_move"],
}
ZERO_FIELDS = ["OwnRecHost", "OwnRows", "OwnRowsPush", "OwnSession",
               "OwnBlock", "OwnText", "OwnType", "OwnRet", "OwnFind",
               "OwnClass"]

# Aggregate of every `impl` block of the unit, unchanged: `{(target, count,
# statics, instance_methods)}`.  A `static` member is never an instance member.
IMPL_BLOCKS = {
    "OwnBlock": (10, [
        "sb_block_push_kind", "sb_block_push_pending", "sb_block_leave",
        "sb_block_leave_plain", "sb_loop_pending", "sb_switch_pending",
        "sb_branch_hold_next", "sb_branch_hold", "sb_ltype_row",
        "sb_container_glue_body"], []),
    "OwnClass": (2, ["own_ret_place_decide", "sb_snap_find"], []),
    "OwnFind": (3, ["sb_lfind", "sb_find", "sb_is_place"], []),
    "OwnHost": (13, [], [
        "sb_emit_value_drop", "sb_value_drop_from", "sb_has_value_drop",
        "sb_value_drop_mentions", "sb_value_drop_place", "sb_assign",
        "sb_raw_zero_init", "sb_lpush", "sb_mark_aggregate", "sb_push",
        "sb_struct_decl_check", "sb_decl", "sb_release_from",
        "sb_push_params", "sb_retain_params", "sb_struct_assign_check",
        "sb_struct_return_check"]),
    "OwnPlanner": (2, ["get"], ["own_decide", "own_move_index"]),
    "OwnRecHost": (1, [
        "sb_expr_is_zero", "sb_expr_type_text", "sb_ret_place_unsafe",
        "sb_rhs_fresh", "sb_rhs_place", "adt_owns", "adt_own_kind"], []),
    "OwnRet": (10, [
        "sb_ret_move", "sb_field_merge", "sb_field_loop_unsafe",
        "sb_field_mark", "sb_field_state", "sb_field_if_merge",
        "sb_jump_base", "sb_jump_release", "sb_ret_mentions",
        "sb_ret_release"], []),
    "OwnRows": (12, [
        "own_obj", "own_state", "sb_live_at", "sb_block_at", "sb_field_at",
        "sb_local_at", "sb_live_len", "sb_block_len", "sb_field_len",
        "sb_local_len", "sb_rows_clear", "sb_fields_clear"], []),
    "OwnRowsPush": (11, [
        "sb_block_push_row", "sb_live_truncate", "sb_local_truncate",
        "sb_block_pop", "sb_field_truncate", "sb_field_push",
        "sb_live_push", "sb_local_push", "sb_field_find",
        "sb_field_restore", "sb_field_snap"], []),
    "OwnSession": (12, [
        "sb_begin", "sb_clear", "sb_reset", "sb_funcbody_take",
        "sb_branch_hold_take", "sb_mark_n", "sb_mark_ln", "sb_method_begin",
        "sb_live_count", "sb_own_row", "sb_own_row_set", "sb_adrop_row"], []),
    "OwnText": (12, [
        "sb_scalar_text", "emit_gsub_type_text", "sb_norm_text",
        "sb_is_tparam", "sb_raw_text", "sb_container_view",
        "sb_life_prefix_base", "sb_life_prefix_text", "sb_field_key",
        "sb_path_is", "sb_norm_own_type_text", "sb_owning_struct_type"], []),
    "OwnType": (13, [
        "base_type_text", "adt_base_type_text", "sb_payload_autodrop_type",
        "sb_value_type_owns", "sb_autodrop_clear_name",
        "sb_autodrop_mark_expr", "sb_container_autodrop_type",
        "sb_value_autodrop_type", "sb_value_drop_base",
        "sb_own_clear_name", "sb_expr_scalar_leaf",
        "sb_expr_scalar_value", "sb_autodrop_arg"], []),
    "TRAIT OwnRec for OwnPlanner": (1, [], [
        "sb_expr_is_zero", "sb_expr_type_text", "sb_ret_place_unsafe",
        "sb_rhs_fresh", "sb_rhs_place", "adt_owns", "adt_own_kind"]),
}
TRAIT_METHODS = ["sb_expr_is_zero", "sb_expr_type_text",
                 "sb_ret_place_unsafe", "sb_rhs_fresh", "sb_rhs_place",
                 "adt_owns", "adt_own_kind"]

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


# One static member definition at impl-body top level, whatever its spelling.
_STATIC_RE = (r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
              r"([A-Za-z_][A-Za-z0-9_]*)\s*\(")
# One instance member definition at impl-body top level (multi-line or one
# line, `pub` or not).  A `static` member never matches.
_INSTANCE_RE = (
    r"(?m)^[ \t]*(?:pub[ \t]+)?"
    r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]*\*[ \t]*"
    r"|void[ \t]+|int[ \t]+|unsigned[ \t]+long[ \t]+"
    r"|struct[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*\*[ \t]*)"
    r"([A-Za-z_][A-Za-z0-9_]*)[ \t]*\("
)


def check_source(src):
    """Return the list of shape failures for one OwnershipPlanner unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = [r for r in dg.scan_text(src) if not r["const"]]
    names = sorted(r["name"] for r in rows)
    if rows:
        fails.append("non-const file-scope data is %s, expected none "
                     "(g_own_rows and g_own are both function-local now)"
                     % names)
    for table in ("g_scalar_types", "g_life_prefixes"):
        consts = [r for r in dg.scan_text(src)
                  if r["name"] == table and r["const"]]
        if len(consts) != 1:
            fails.append("the const lookup table %s is gone" % table)
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)
    if re.search(r"\b" + RETIRED_PLANNER + r"\b", code):
        fails.append("the retired %s name is still in the code"
                     % RETIRED_PLANNER)

    structs = dg._structs(src)
    if sorted(structs) != sorted(UNIT_TYPES):
        fails.append("the unit file-scope types are %s, expected %s"
                     % (sorted(structs), sorted(UNIT_TYPES)))
    for name, want in FIELDS.items():
        if name not in structs:
            continue
        heads = structs[name][1]
        got = [_declarator_name(h) for h in heads]
        if got != want:
            fails.append("%s fields are %s, expected %s"
                         % (name, got, want))
    if "OwnHost" in structs and len(structs["OwnHost"][1]) != HOST_FIELDS:
        fails.append("OwnHost field count is %d, expected %d"
                     % (len(structs["OwnHost"][1]), HOST_FIELDS))
    for name in ZERO_FIELDS:
        if name in structs and structs[name][1]:
            fails.append("%s gained fields: %s"
                         % (name, structs[name][1]))

    # Every impl block, its static members and its instance members.
    bodies = {}
    for m in re.finditer(r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\b", src):
        brace = code.find("{", m.end())
        if brace < 0:
            continue
        head = " ".join(src[m.end():brace].split())
        target = "TRAIT " + head if " for " in head else head
        body = _brace_body(code, brace)
        st = re.findall(_STATIC_RE, body)
        inst = re.findall(_INSTANCE_RE, body)
        key = (len(st), len(inst))
        bodies.setdefault(target, {"blocks": 0, "statics": [], "inst": [],
                                   "sigs": set()})
        b = bodies[target]
        b["blocks"] += 1
        b["statics"].append(st)
        b["inst"].append(inst)
        b["sigs"].add(key)
    if sorted(bodies) != sorted(IMPL_BLOCKS):
        fails.append("impl targets are %s, expected %s"
                     % (sorted(bodies), sorted(IMPL_BLOCKS)))
    for target, (want_blocks, want_statics, want_inst) in sorted(
            IMPL_BLOCKS.items()):
        if target not in bodies:
            continue
        # Aggregate: every static outside OwnRows' own_obj / own_state, and
        # every instance member, must match the pinned surface.
        got_statics = [n for block in bodies[target]["statics"]
                       for n in block]
        got_inst = [n for block in bodies[target]["inst"] for n in block]
        if want_statics and got_statics != want_statics:
            fails.append("impl %s static members are %s, expected %s"
                         % (target, got_statics, want_statics))
        if not want_statics and got_statics:
            fails.append("impl %s gained static members: %s"
                         % (target, got_statics))
        if want_inst and got_inst != want_inst:
            fails.append("impl %s instance members are %s, expected %s"
                         % (target, got_inst, want_inst))
        if not want_inst and got_inst:
            fails.append("impl %s gained instance members: %s"
                         % (target, got_inst))
        if target != "TRAIT OwnRec for OwnPlanner":
            if bodies[target]["blocks"] != want_blocks:
                fails.append("impl %s has %d blocks, expected %d"
                             % (target, bodies[target]["blocks"],
                                want_blocks))
    if "OwnRows" in bodies:
        # Keep the accessor blocks separate: own_obj is its own impl block and
        # own_state is its own block, each with exactly one static.
        if len([b for b in bodies["OwnRows"]["statics"] if b == [OWN_OBJ]]) != 1:
            fails.append("own_obj() is not a lone static in its impl block")
        if len([b for b in bodies["OwnRows"]["statics"]
                if b == [OWN_STATE]]) != 1:
            fails.append("own_state() is not a lone static in its impl block")

    # The OwnRec trait itself keeps its seven methods.
    tb = re.search(r"\btrait\s+OwnRec\s*\{", code)
    if not tb:
        fails.append("the OwnRec trait is gone")
    else:
        tbody = _brace_body(code, tb.end() - 1)
        found = re.findall(r"(?m)^[ \t]*(?:const[ \t]+)?char[ \t]*\*[ \t]*"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", tbody)
        found += re.findall(r"(?m)^[ \t]*int[ \t]+"
                            r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", tbody)
        if sorted(found) != sorted(TRAIT_METHODS):
            fails.append("trait OwnRec methods are %s, expected %s"
                         % (found, TRAIT_METHODS))

    # No `impl StrRetain` (no get() / method added to the moved record).
    if re.search(r"\b(?:impl|methods)\s+" + HOLDER + r"\b", code):
        fails.append("StrRetain gained an impl (no new get()/method allowed)")
    if re.search(r"\b" + HOLDER + r"\s*::\s*get\s*\(", code):
        fails.append("StrRetain::get() was added")

    get_defs = list(re.finditer(
        r"\bpub\s+static\s+struct\s+OwnPlanner\s*\*\s*get\s*"
        r"\(\s*(?:void)?\s*\)\s*\{", code))
    if len(get_defs) != 1:
        fails.append("expected exactly one OwnPlanner::get() accessor, "
                     "found %d" % len(get_defs))
    else:
        body = _brace_body(code, get_defs[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+OwnPlanner\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if stores != [PLANNER_SESSION]:
            fails.append("OwnPlanner::get() has function-local static "
                         "OwnPlanner stores %s, expected exactly [%s]"
                         % (stores, PLANNER_SESSION))
        if not re.search(r"\breturn\s*&\s*" + re.escape(PLANNER_SESSION)
                         + r"\s*;", body):
            fails.append("OwnPlanner::get() does not return the address of "
                         "its local static")
        extra = re.findall(r"(?m)^[ \t]*static\b[^\n;]*;", body)
        if len(extra) != 1:
            fails.append("OwnPlanner::get() declares %d local statics, "
                         "expected 1" % len(extra))

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+OwnPlanner\s*\*\s*"
        + OWN_OBJ + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one OwnRows::own_obj() accessor, "
                     "found %d" % len(definitions))
    else:
        body = _brace_body(code, definitions[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+" + HOLDER + r"\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if stores != [SESSION]:
            fails.append("own_obj() has function-local static %s stores %s, "
                         "expected exactly [%s]"
                         % (HOLDER, stores, SESSION))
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
                         + re.escape(SESSION) + r"\s*;", body):
            fails.append("own_obj() no longer seeds its planner's rows with "
                         "its local static")
        if not re.search(r"\breturn\s+" + re.escape(handle) + r"\s*;",
                         body):
            fails.append("own_obj() does not return its planner")
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("own_obj() calls a method through an instance handle")
        extra = re.findall(r"(?m)^[ \t]*static\b[^\n;]*;", body)
        if len(extra) != 1:
            fails.append("own_obj() declares %d local statics, expected 1"
                         % len(extra))

    state_def = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + OWN_STATE + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(state_def) != 1:
        fails.append("expected exactly one OwnRows::own_state() accessor, "
                     "found %d" % len(state_def))
    else:
        body = _brace_body(code, state_def[0].end() - 1)
        if not re.search(r"return\s*\(\s*struct\s+" + HOLDER
                         + r"\s*\*\s*\)\s*OwnRows::own_obj\(\)->rows"
                         r"\s*;", body):
            fails.append("own_state() no longer returns "
                         "OwnRows::own_obj()->rows")
    return fails


def _positive():
    """A compact source that carries exactly the pinned surface."""
    out = ["namespace semantics;", "",
           "static const char *g_scalar_types[] = { 0 };",
           "static const char *g_life_prefixes[] = { 0 };", "",
           "pub trait OwnRec {"]
    for n in TRAIT_METHODS:
        ret = "const char *" if n == "sb_expr_type_text" else "int"
        out.append("    %s %s(struct OwnHost *h, int e, int d);"
                   % (ret, n))
    out.append("}")
    for t in UNIT_TYPES:
        if t == "OwnHost":
            out.append("pub struct OwnHost {")
            out.extend("    int f%d;" % i for i in range(HOST_FIELDS))
            out.append("}")
        elif t in FIELDS:
            out.append("pub struct %s {" % t)
            for f in FIELDS[t]:
                out.append("    int %s;" % f)
            out.append("}")
        else:
            out.append("pub struct %s {" % t)
            out.append("}")
    out.append("")
    for target in sorted(IMPL_BLOCKS):
        blocks, statics, inst = IMPL_BLOCKS[target]
        if target.startswith("TRAIT "):
            out.append("impl %s {" % target[len("TRAIT "):])
            for n in inst:
                out.append("    int %s(struct OwnHost *h, int e)" % n)
                out.append("    {")
                out.append("        return 0;")
                out.append("    }")
            out.append("}")
            continue
        per = max(1, (len(statics) + blocks - 1) // blocks)
        for gi in range(blocks):
            out.append("impl %s {" % target)
            if target == "OwnRows" and gi == 0:
                out.append("    pub static struct OwnPlanner * own_obj(void)")
                out.append("{")
                out.append("    static struct StrRetain own_rows_session;")
                out.append("    struct OwnPlanner *o = OwnPlanner::get();")
                out.append("    if (!o->rows) "
                           "o->rows = &own_rows_session;")
                out.append("    return o;")
                out.append("}")
                out.append("}")
                continue
            if target == "OwnRows" and gi == 1:
                out.append("    pub static struct StrRetain * "
                           "own_state(void)")
                out.append("{")
                out.append("    return (struct StrRetain *)"
                           "OwnRows::own_obj()->rows;")
                out.append("}")
                out.append("}")
                continue
            for n in statics[gi * per:(gi + 1) * per]:
                if target == "OwnPlanner" and n == "get":
                    out.append("    pub static struct OwnPlanner * get()")
                    out.append("    {")
                    out.append("        static struct OwnPlanner "
                               "own_planner_session;")
                    out.append("        return &own_planner_session;")
                    out.append("    }")
                    continue
                out.append("    pub static int %s(void)" % n)
                out.append("    {")
                out.append("        return 0;")
                out.append("    }")
            if gi == 0:
                for n in inst:
                    if n == "own_decide":
                        out.append("    pub int %s(int n)" % n)
                    else:
                        out.append("    int %s(int n)" % n)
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

    STORE = "    static struct StrRetain own_rows_session;\n"
    GET_STORE = "        static struct OwnPlanner own_planner_session;\n"
    SEED = "    if (!o->rows) o->rows = &own_rows_session;\n"
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace("impl OwnPlanner {",
                          "static struct StrRetain g_own_rows;\n\n"
                          "impl OwnPlanner {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("&own_rows_session;", "&g_own_rows;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("impl OwnPlanner {",
                          "/* retired g_own_rows / g_own: */\n"
                          "impl OwnPlanner {", 1),
         True)
    case("no_local_store", POSITIVE.replace(STORE, ""), False)
    case("handle_store",
         POSITIVE.replace("static struct StrRetain own_rows_session;",
                          "static struct StrRetain *own_rows_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(STORE, STORE
                          + "    static struct StrRetain other;\n"),
         False)
    case("wrong_local_name",
         POSITIVE.replace(SESSION, "other_rows"), False)
    case("wrong_seed",
         POSITIVE.replace(SEED, "    if (!o->rows) o->rows = 0;\n"),
         False)
    case("no_guard",
         POSITIVE.replace(SEED, "    o->rows = &own_rows_session;\n"),
         False)
    case("wrong_return",
         POSITIVE.replace("    return o;\n", "    return 0;\n"), False)
    case("own_state_changed",
         POSITIVE.replace("return (struct StrRetain *)"
                          "OwnRows::own_obj()->rows;",
                          "return 0;"),
         False)
    case("extra_ownrows_static",
         POSITIVE.replace("impl OwnRows {\n"
                          "    pub static struct OwnPlanner * own_obj(void)",
                          "impl OwnRows {\n"
                          "    pub static int extra(void)\n"
                          "    {\n        return 0;\n    }\n\n"
                          "    pub static struct OwnPlanner * own_obj(void)"),
         False)
    case("extra_ownrows_instance",
         POSITIVE.replace("impl OwnRows {\n"
                          "    pub static struct OwnPlanner * own_obj(void)",
                          "impl OwnRows {\n"
                          "    int extra(void)\n"
                          "    {\n        return 0;\n    }\n\n"
                          "    pub static struct OwnPlanner * own_obj(void)"),
         False)
    case("strretain_impl_added",
         POSITIVE.replace("impl OwnRows {",
                          "impl StrRetain {\n"
                          "    pub static struct StrRetain * get()\n"
                          "    {\n        return 0;\n    }\n}\n\n"
                          "impl OwnRows {", 1),
         False)
    case("strretain_field_dropped",
         POSITIVE.replace("    int recv;\n", ""), False)
    case("strretain_field_added",
         POSITIVE.replace("    int recv;\n", "    int recv;\n    int extra;\n"),
         False)
    case("ownplanner_field_added",
         POSITIVE.replace("    int ret_move;\n",
                          "    int ret_move;\n    int extra;\n"), False)
    case("g_own_file_scope",
         POSITIVE.replace("impl OwnPlanner {",
                          "static struct OwnPlanner g_own;\n\n"
                          "impl OwnPlanner {", 1), False)
    case("g_own_local_holder_missing",
         POSITIVE.replace(GET_STORE, ""), False)
    case("g_own_local_handle_store",
         POSITIVE.replace("static struct OwnPlanner own_planner_session;",
                          "static struct OwnPlanner *"
                          "own_planner_session;"), False)
    case("g_own_local_two_stores",
         POSITIVE.replace(GET_STORE, GET_STORE
                          + "        static struct OwnPlanner other;\n"),
         False)
    case("g_own_local_wrong_name",
         POSITIVE.replace(PLANNER_SESSION, "planner"), False)
    case("g_own_get_returns_file_scope",
         POSITIVE.replace("return &own_planner_session;",
                          "return &g_own;"), False)
    case("g_own_get_returns_wrong",
         POSITIVE.replace("return &own_planner_session;",
                          "return 0;"), False)
    case("own_obj_bypasses_get",
         POSITIVE.replace("struct OwnPlanner *o = OwnPlanner::get();",
                          "struct OwnPlanner *o = 0;"), False)
    case("second_unit_type",
         POSITIVE.replace("pub struct OwnHost {",
                          "pub struct ExtraKind {\n}\n"
                          "pub struct OwnHost {", 1), False)
    case("trait_method_removed",
         POSITIVE.replace("int adt_own_kind(struct OwnHost *h, int e, int d);",
                          ""), False)
    case("trait_impl_gone",
         POSITIVE.replace("impl OwnRec for OwnPlanner {", ""), False)
    case("own_obj_void_optional",
         POSITIVE.replace("own_obj(void)", "own_obj()"), True)

    if failures:
        for f in failures:
            print("ownrows_state_check selftest: FAIL: " + f)
        return 1
    print("ownrows_state_check selftest: ok (30 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong local name, "
          "wrong seed, no guard, wrong return, own_state changed, extra "
          "OwnRows static, extra OwnRows instance, StrRetain impl added, "
          "StrRetain field dropped, StrRetain field added, OwnPlanner field "
          "added, g_own back at file scope, g_own local holder missing, "
          "g_own local handle store, g_own local two stores, g_own local "
          "wrong name, g_own get returns file scope, g_own get returns "
          "wrong, own_obj bypasses get(), second unit type, trait method "
          "removed, trait impl gone, own_obj() without void)")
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
        print("ownrows_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("ownrows_state_check: FAIL: " + f)
        return 1
    print("ownrows_state_check: ok (no g_own_rows or g_own at file scope in "
          "%s; OwnRows::own_obj() takes the planner through OwnPlanner::get(), "
          "seeds its rows with its one function-local static StrRetain; "
          "OwnPlanner::get() holds its own function-local static; "
          "own_state() and every impl surface stay)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
