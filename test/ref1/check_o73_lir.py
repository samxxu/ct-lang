#!/usr/bin/env python3
"""check_o73_lir.py - REF-3c O7.3 LIR free-function closeout (unit shapes).

O7.3 converts the eight `lir/` units' untagged free functions into methods:
session-first helpers become `LowerSession` methods (recursive clusters sit in
`impl <Trait> for LowerSession`), statics move to `ct_` companion namespaces,
and the three `LowerHooks` function pointers stay free with a `callback` tag.

This fixture is the red-first shape check for the batch.  `LANDED` names the
units already converted; every landed unit must have 0 untagged free
functions, no `pure` tag, and each expected function as a method on the
documented owner.  When the last unit lands the global baseline is checked
too (1,110 -> 874).

Exit: 0 green, 1 a shape mismatch.
"""

import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "gates"))
import p85_inventory as inv  # noqa: E402
from free_fn_check import labels_for  # noqa: E402

LANDED = ['LowerSession', 'LowerTypes', 'CleanupPlanner', 'LowerExpr', 'LowerStmt', 'LowerEntry', 'LirExpect', 'Lower']

TRAITS = {
    "LowerTypes": "LwTypesRec",
    "LowerExpr": "LwExprRec",
    "LowerStmt": "LwStmtRec",
    "CleanupPlanner": "LwCleanupRec",
}
SESSION_STATICS_ON_MAIN = {
    "href_table_new", "slot_table_new", "into_table_new", "own_table_new",
    "param_table_new", "closure_table_new",
}
UNITS = {'LowerTypes': {'sess': ['lw_abort', 'lw_actual_ref', 'lw_adt_owns', 'lw_adt_row', 'lw_assign_brace', 'lw_container_body', 'lw_decl_is_template', 'lw_decl_param_ref', 'lw_method_param_ref', 'lw_name_is_ref', 'lw_own_kind', 'lw_own_prefix', 'lw_owning_struct_place', 'lw_result_tag', 'lw_ret_is_fresh', 'lw_ret_unsafe_place', 'lw_rewrite_struct_init', 'lw_scope_kind', 'lw_scope_parent', 'lw_spelling_glue', 'lw_spelling_is_trait', 'lw_spelling_struct_row', 'lw_struct_field_type', 'lw_struct_has_any_owning_field', 'lw_struct_has_owning_field', 'lw_struct_has_vptr_array_field', 'lw_struct_needs_init', 'lw_struct_row', 'lw_tir_rhs_place', 'lw_type', 'lw_type_needs_init', 'lw_type_text', 'lw_vptr_items', 'lw_vptr_stmts'], 'static': ['lw_container_prefix', 'lw_internal_name', 'lw_is_name_kind', 'lw_is_string_value', 'lw_low_text', 'lw_own_type_index', 'lw_raw_adt_place_p', 'lw_raw_has_place_item', 'lw_spelling_by_value', 'lw_spelling_container', 'lw_spelling_tag', 'lw_spelling_view', 'lw_text_long', 'lw_text_place', 'lw_tir_is_place', 'lw_value_autodrop_local'], 'callback': [], 'rec': ['lw_adt_owns', 'lw_ret_is_fresh', 'lw_ret_unsafe_place', 'lw_spelling_glue', 'lw_struct_needs_init', 'lw_tir_rhs_place', 'lw_vptr_items', 'lw_vptr_stmts']}, 'LowerExpr': {'sess': ['lw_call_name', 'lw_chain_value_receiver', 'lw_closure_arg', 'lw_eb_adt_ctor', 'lw_eb_binary', 'lw_eb_box', 'lw_eb_call', 'lw_eb_call_closure', 'lw_eb_call_generic', 'lw_eb_call_indirect', 'lw_eb_call_virtual', 'lw_eb_closure', 'lw_eb_compound', 'lw_eb_emit_mcall', 'lw_eb_field', 'lw_eb_init', 'lw_eb_into_self', 'lw_eb_into_target', 'lw_eb_literal', 'lw_eb_match_arm', 'lw_eb_name', 'lw_eb_newobj', 'lw_eb_opt', 'lw_eb_other', 'lw_eb_postfix', 'lw_eb_raw', 'lw_eb_sizeof', 'lw_eb_slice', 'lw_eb_strlit', 'lw_eb_try', 'lw_eb_unary', 'lw_eb_unsupported', 'lw_explicit_release', 'lw_expr', 'lw_expr_actual', 'lw_expr_body', 'lw_expr_kid', 'lw_hoist_scan', 'lw_hoist_scan_body', 'lw_hoist_type', 'lw_rewrite_raw'], 'static': ['lw_conds_append', 'lw_conds_free', 'lw_conds_init', 'lw_conds_take', 'lw_export_c_name'], 'callback': [], 'rec': ['lw_eb_adt_ctor', 'lw_eb_binary', 'lw_eb_box', 'lw_eb_call', 'lw_eb_call_closure', 'lw_eb_call_generic', 'lw_eb_call_indirect', 'lw_eb_call_virtual', 'lw_eb_compound', 'lw_eb_emit_mcall', 'lw_eb_field', 'lw_eb_init', 'lw_eb_match_arm', 'lw_eb_newobj', 'lw_eb_opt', 'lw_eb_postfix', 'lw_eb_sizeof', 'lw_eb_slice', 'lw_eb_try', 'lw_eb_unary', 'lw_expr', 'lw_expr_actual', 'lw_expr_body', 'lw_expr_kid', 'lw_hoist_scan', 'lw_hoist_scan_body']}, 'LowerSession': {'sess': ['lw_closure_register', 'lw_closure_var', 'lw_hoist_add', 'lw_hoist_at', 'lw_hoist_clear', 'lw_hoist_count', 'lw_hoist_entry', 'lw_hoist_into_add', 'lw_hoist_into_cat', 'lw_hoist_into_lookup', 'lw_hoist_lookup', 'lw_own_at', 'lw_own_count', 'lw_own_set_borrow', 'lw_own_set_param', 'lw_param_add', 'lw_param_at', 'lw_param_count', 'lw_rows_clear', 'lw_sb_add', 'lw_sb_add2', 'lw_sb_find', 'lw_session_free'], 'static': ['closure_table_new', 'href_table_new', 'into_table_new', 'lw_session_new', 'own_table_new', 'param_table_new', 'slot_table_new'], 'callback': [], 'rec': []}, 'LowerStmt': {'sess': ['lw_block_finish', 'lw_block_new', 'lw_block_stmt', 'lw_decl_array_vptr', 'lw_decl_ptr_vptr', 'lw_emit_hoists', 'lw_fill_block', 'lw_hoist_for', 'lw_is_match_yield', 'lw_match_arm_block', 'lw_match_bind_stmt', 'lw_one_stmt', 'lw_stmt_case', 'lw_stmt_decl', 'lw_stmt_decls', 'lw_stmt_delete', 'lw_stmt_do', 'lw_stmt_expr', 'lw_stmt_for', 'lw_stmt_foreach', 'lw_stmt_goto', 'lw_stmt_if', 'lw_stmt_jump', 'lw_stmt_label', 'lw_stmt_loop', 'lw_stmt_match', 'lw_stmt_ret', 'lw_stmt_switch', 'lw_stmt_while'], 'static': [], 'callback': [], 'rec': ['lw_block_finish', 'lw_block_stmt', 'lw_emit_hoists', 'lw_fill_block', 'lw_hoist_for', 'lw_one_stmt', 'lw_stmt_case', 'lw_stmt_decl', 'lw_stmt_decls', 'lw_stmt_do', 'lw_stmt_expr', 'lw_stmt_for', 'lw_stmt_foreach', 'lw_stmt_if', 'lw_stmt_label', 'lw_stmt_loop', 'lw_stmt_ret', 'lw_stmt_switch', 'lw_stmt_while']}, 'Lower': {'sess': ['lw_copy_scopes', 'lw_lower_func', 'lw_lower_slice', 'lw_tables_have_into', 'lw_tables_have_long_text'], 'static': ['ct_lir_build_program', 'ct_lir_build_unit', 'ct_lir_default_build', 'ct_lir_default_compile', 'ct_lir_disable_bodies', 'ct_lir_emit_on', 'ct_lir_forced', 'ct_lir_free', 'ct_lir_mode', 'ct_lir_on', 'ct_lir_quiet_fallback', 'ct_lir_ready', 'ct_lir_report_printed', 'ct_lir_set_switch', 'lw_env_switch', 'lw_session_take'], 'callback': ['lw_cb_block_stmt', 'lw_cb_expr', 'lw_cb_match_arm'], 'rec': []}, 'LirExpect': {'sess': [], 'static': ['ct_lir_verify', 'ct_lir_verify_set_quiet', 'lfail', 'lver_active', 'lver_argtemp', 'lver_block', 'lver_chain', 'lver_cmp', 'lver_declared', 'lver_drop_object', 'lver_expect', 'lver_fault', 'lver_loop_kind', 'lver_scope_kind', 'lver_scope_parent', 'lver_temp_func', 'lver_tmp_prefix_ok', 'lver_v10', 'lver_v5', 'lver_v7_set', 'lver_v8_set', 'lver_v9'], 'callback': [], 'rec': []}, 'CleanupPlanner': {'sess': ['lw_active', 'lw_active_for_return', 'lw_add_cleanups_to_block', 'lw_add_cleanups_to_stmt', 'lw_add_tail_to_block', 'lw_block_within', 'lw_break_id', 'lw_chain', 'lw_drop_base', 'lw_func_has_cleanup', 'lw_jump_cleanups', 'lw_lir_mentions', 'lw_lir_returns', 'lw_loop_id', 'lw_materialise', 'lw_push_break', 'lw_push_loop', 'lw_return_cleanups', 'lw_sb_release_stmt', 'lw_sb_tail', 'lw_tail_cleanups'], 'static': [], 'callback': [], 'rec': ['lw_lir_mentions', 'lw_lir_returns']}, 'LowerEntry': {'sess': [], 'static': ['ct_lower_entry_build_unit', 'ct_lower_entry_default_build', 'ct_lower_entry_disable_bodies', 'ct_lower_entry_emit_on', 'ct_lower_entry_on', 'ct_lower_entry_plan_reset', 'ct_lower_entry_plan_set_abi', 'ct_lower_entry_plan_set_builtin_headers', 'ct_lower_entry_plan_set_live', 'ct_lower_entry_report_printed', 'ct_lower_entry_set_switch', 'ct_lower_entry_tgraph_builtin_live', 'ct_lower_entry_tir_shadow_on', 'ct_lower_entry_tir_shadow_unit', 'ct_lower_entry_verifier_errors'], 'callback': [], 'rec': []}}
ALL = ["CleanupPlanner", "LirExpect", "Lower", "LowerEntry", "LowerExpr",
       "LowerSession", "LowerStmt", "LowerTypes"]
NEW_COMPANIONS = ['ct_LwSessionFactory', 'ct_LwTypesNs1', 'ct_LwTypesNs2', 'ct_LwExprNs', 'ct_LwHostNs1', 'ct_LwHostNs2', 'ct_LverNs1', 'ct_LverNs2', 'ct_LwEntryNs1', 'ct_LwEntryNs2']


def main():
    errors = []
    scanned = {u["path"]: u for u in inv.scan(ROOT)}
    for unit in LANDED:
        rel = "selfhost/ct-ast/lir/%s.h.ct" % unit
        u = scanned.get(rel)
        if u is None:
            errors.append("%s: unit is missing" % rel)
            continue
        src = open(os.path.join(ROOT, rel), encoding="utf-8").read()
        lines = src.splitlines()
        fns = u["functions"]
        by_name = {f["name"]: f for f in fns}
        defs = UNITS[unit]
        for f in fns:
            if f["kind"] != "free":
                continue
            labels = labels_for(lines, max(0, f["hdr_line"] - 1))
            if not labels:
                errors.append("%s:%d: '%s' is still an untagged free "
                              "function" % (rel, f["line"], f["name"]))
            elif f["name"] not in defs["callback"]:
                errors.append("%s:%d: '%s' keeps a free-function tag"
                              % (rel, f["line"], f["name"]))
        if "ct-free: pure" in src:
            errors.append("%s: a `pure` tag is still present" % rel)
        for name in defs["sess"]:
            f = by_name.get(name)
            if f is None:
                errors.append("%s: '%s' is missing" % (rel, name))
                continue
            if f["kind"] != "method" or f.get("owner") != "LowerSession":
                errors.append("%s: '%s' is not a LowerSession method"
                              % (rel, name))
                continue
            want = TRAITS.get(unit, "") if name in defs["rec"] else ""
            if (f.get("trait") or "") != want:
                errors.append("%s: '%s' trait is %r, expected %r"
                              % (rel, name, f.get("trait"), want))
        for name in defs["static"]:
            if unit == "LowerSession" and name == "lw_session_new":
                continue  # owned by the ct_LwSessionFactory in Lower.h.ct
            f = by_name.get(name)
            if f is None:
                errors.append("%s: '%s' is missing" % (rel, name))
                continue
            if f["kind"] != "method":
                errors.append("%s: '%s' is not a method/static"
                              % (rel, name))
                continue
            owner = f.get("owner") or ""
            if name in SESSION_STATICS_ON_MAIN:
                if owner != "LowerSession":
                    errors.append("%s: '%s' must stay on LowerSession"
                                  % (rel, name))
            elif not owner.startswith("ct_"):
                errors.append("%s: '%s' must move to a ct_ companion, "
                              "owner is %r" % (rel, name, owner))
        for name in defs["callback"]:
            f = by_name.get(name)
            if f is None or f["kind"] != "free":
                errors.append("%s: callback '%s' must stay a free function"
                              % (rel, name))
    # companion caps and declaration
    owners = {}
    for unit in LANDED:
        rel = "selfhost/ct-ast/lir/%s.h.ct" % unit
        u = scanned.get(rel)
        if not u:
            continue
        for f in u["functions"]:
            if f["kind"] == "method" and (f.get("owner") or "").startswith("ct_"):
                owners.setdefault(f["owner"], []).append(f["name"])
    for owner, names in owners.items():
        if len(names) > 12:
            errors.append("companion %s carries %d methods (>12)"
                          % (owner, len(names)))
        if owner not in NEW_COMPANIONS:
            errors.append("companion %s is not registered in the fixture"
                          % owner)
    tsv = open(os.path.join(ROOT, "selfhost", "types.tsv"), encoding="utf-8").read()
    for owner in owners:
        if ("lir\t%s\t" % owner) not in tsv:
            errors.append("companion %s is not declared in types.tsv" % owner)
    if "LowerSession" in LANDED:
        factory = None
        lower = scanned.get("selfhost/ct-ast/lir/Lower.h.ct")
        if lower:
            for f in lower["functions"]:
                if f["name"] == "lw_session_new" and f["kind"] == "method":
                    factory = f
        if factory is None or factory.get("owner") != "ct_LwSessionFactory":
            errors.append("lw_session_new must be a ct_LwSessionFactory "
                          "static factory in Lower.h.ct")
        if "lir\tct_LwSessionFactory\t" not in tsv:
            errors.append("ct_LwSessionFactory is not declared in types.tsv")
    if sorted(LANDED) == sorted(ALL):
        legacy = sum(1 for u in scanned.values() for f in u["functions"]
                     if f["kind"] == "free")
        tagged = 0
        for rel, u in scanned.items():
            lines = open(os.path.join(ROOT, rel), encoding="utf-8").read().splitlines()
            for f in u["functions"]:
                if f["kind"] == "free" and labels_for(
                        lines, max(0, f["hdr_line"] - 1)):
                    tagged += 1
        # O7.3's exit is 874; later batches may only shrink the tree, so the
        # check is "at most the batch exit" and free_fn_check's ratchet owns
        # exact growth.
        if legacy - tagged > 874:
            errors.append("legacy free functions is %d, above the O7.3 exit 874"
                          % (legacy - tagged))
    for e in errors:
        print("check_o73_lir: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o73_lir: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o73_lir: ok (%d landed unit(s); O7.3 shape)"
          % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
