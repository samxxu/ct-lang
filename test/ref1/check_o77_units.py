#!/usr/bin/env python3
"""check_o77_units.py - REF-3c O7.7 grammar closeout (shapes).

O7.7 closes the remaining grammar units.  The shape follows the batch rulings:

  * helpers that belong to a stateless unit land on an explicit static
    namespace (`ct_<Unit>Ns`) with a `no-state` reason; the singleton host
    accessors (`*_host`) become `host()` statics on the same namespace;
  * `parse_*`/trait helpers do not grow `Parser` (its real face is already
    pinned), so the trait body helpers move to `ct_ParserNs` / `ct_ParserTrNs`
    and the driver wrappers to `ct_ParserApiNs`;
  * `StmtMatch` pattern buffers land on the `ct_MatchPat` child object;
  * C dispatch hooks (`ct_ChkHost` function pointers, the statement-layer
    `st_hook`) stay free `callback`s; the cross-unit `ct_*_bind` entries stay
    free `ffi`;
  * Arena/Pos helpers land on static namespaces.

`LANDED` names the units already converted; every landed unit must have no
untagged free function, each old free function must be gone, and each new
owner must carry the expected method/static.  When the last unit lands the
global baseline is checked too (474 -> 277).

Exit: 0 green, 1 a shape mismatch.
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "gates"))
import p85_inventory as inv  # noqa: E402
from free_fn_check import labels_for  # noqa: E402

# Units already converted, one per red/green pair.
LANDED = ["StmtControl", "StmtDefer", "StmtLoop", "StmtSwitch", "StmtUninit", "ExprClosure", "ExprInstantiate", "ExprOptional", "ExprCore", "StmtScope", "StmtRangeScan", "ExprStaticType", "ExprTypeParse", "MapBuild", "Expr", "StmtRangeText", "ExprPure", "Mem2Writes", "TypeChk", "ExprAdtCtor", "Stmt", "ExprCallCheck", "ExprSubscript", "ExprTypeText", "StmtMatch", "Parser", "ExprTypes"]

UNIT_PATH = {
    "StmtControl": "grammar/StmtControl.type.ct",
    "StmtDefer": "grammar/StmtDefer.type.ct",
    "StmtLoop": "grammar/StmtLoop.type.ct",
    "StmtSwitch": "grammar/StmtSwitch.type.ct",
    "StmtUninit": "grammar/StmtUninit.type.ct",
    "ExprClosure": "grammar/ExprClosure.type.ct",
    "ExprInstantiate": "grammar/ExprInstantiate.type.ct",
    "ExprOptional": "grammar/ExprOptional.type.ct",
    "ExprCore": "grammar/ExprCore.type.ct",
    "StmtScope": "grammar/StmtScope.type.ct",
    "StmtRangeScan": "grammar/StmtRangeScan.type.ct",
    "ExprStaticType": "grammar/ExprStaticType.type.ct",
    "ExprTypeParse": "grammar/ExprTypeParse.type.ct",
    "MapBuild": "grammar/MapBuild.h.ct",
    "StmtRangeText": "grammar/StmtRangeText.type.ct",
    "ExprPure": "grammar/ExprPure.type.ct",
    "Mem2Writes": "grammar/Mem2Writes.type.ct",
    "TypeChk": "grammar/TypeChk.type.ct",
    "ExprTypes": "grammar/ExprTypes.h.ct",
    "ExprSubscript": "grammar/ExprSubscript.type.ct",
    "ExprTypeText": "grammar/ExprTypeText.type.ct",
    "ExprCallCheck": "grammar/ExprCallCheck.type.ct",
    "ExprAdtCtor": "grammar/ExprAdtCtor.h.ct",
    "Expr": "grammar/Expr.h.ct",
    "Stmt": "grammar/Stmt.h.ct",
    "StmtMatch": "grammar/StmtMatch.type.ct",
    "Parser": "grammar/Parser.h.ct",
}

# unit -> {old free function: (new method, owner, static) | None}
# None means the helper is inlined away and must not survive as a function.
UNITS = {
    "ExprTypes": {
        "expr_types_host": ("host", "ct_ExprTypesNs", True),
        "ck_callptr_args": ("ck_callptr_args", "ct_ExprTypesNs", False),
        "ck_brace_init": ("ck_brace_init", "ct_ExprTypesNs", False),
        "ck_type_text": ("ck_type_text", "ct_ExprTypesNs", False),
        "ck_type": ("ck_type", "ct_ExprTypesNs", False),
        "ck_assignable": ("ck_assignable", "ct_ExprTypesNs", False),
        "ck_mcall_args": ("ck_mcall_args", "ct_ExprTypesNs", False),
    },
    "Parser": {
        "ct_parse_set_path": ("ct_parse_set_path", "ct_ParserApiNs", True),
        "ct_parse_program": ("ct_parse_program", "ct_ParserApiNs", True),
        "ct_parse_skip_import": ("ct_parse_skip_import", "ct_ParserApiNs", True),
        "ct_parse_fail": ("ct_parse_fail", "ct_ParserApiNs", True),
        "ct_parse_fail_at": ("ct_parse_fail_at", "ct_ParserApiNs", True),
        "ct_parse_fail_at_col": ("ct_parse_fail_at_col", "ct_ParserApiNs", True),
        "ct_parse_fail_driver": ("ct_parse_fail_driver", "ct_ParserApiNs", True),
        "ct_parse_report": ("ct_parse_report", "ct_ParserApiNs", True),
        "ct_parse_set_json": ("ct_parse_set_json", "ct_ParserApiNs", True),
        "ct_parse_lex_next": ("ct_parse_lex_next", "ct_ParserApiNs", True),
        "ct_parse_last_error": ("ct_parse_last_error", "ct_ParserApiNs", True),
        "ct_parse_clear_error": ("ct_parse_clear_error", "ct_ParserApiNs", True),
        "ct_parse_io_call_count": ("ct_parse_io_call_count", "ct_ParserCallNs", True),
        "ct_parse_io_call_name": ("ct_parse_io_call_name", "ct_ParserCallNs", True),
        "ct_parse_io_call_unit": ("ct_parse_io_call_unit", "ct_ParserCallNs", True),
        "ct_parse_io_call_known": ("ct_parse_io_call_known", "ct_ParserCallNs", True),
        "struct_name_text": ("struct_name_text", "ct_ParserCallNs", True),
        "pp_is": ("pp_is", "ct_ParserCallNs", True),
        "tmpl_raw_receiver": ("tmpl_raw_receiver", "ct_ParserCallNs", True),
        "private_type_by_value": ("private_type_by_value", "ct_ParserCallNs", True),
        "trait_default_edges": ("trait_default_edges", "ct_ParserCallNs", True),
        "trait_sig_text": ("trait_sig_text", "ct_ParseTrait", False),
        "trait_method_params_match": ("trait_method_params_match", "ct_ParseTrait", False),
        "trait_method_dup": ("trait_method_dup", "ct_ParseTrait", False),
        "trait_index_marker": ("trait_index_marker", "ct_ParseTrait", False),
        "parse_trait_body": ("parse_trait_body", "ct_ParseTrait", False),
        "ptr_method": ("ptr_method", "ct_ParseTrait", False),
        "parser_st_hook": None,
        "ct_parse_bind": None,
    },
    "StmtMatch": {
        "pat_buf_put": ("pat_buf_put", "ct_MatchGroupNs", True),
        "pat_group_clear": ("pat_group_clear", "ct_MatchGroupNs", True),
        "pat_groups_clear": ("pat_groups_clear", "ct_MatchGroupNs", True),
        "pat_group_init": ("pat_group_init", "ct_MatchGroupNs", True),
        "pat_groups_alloc": ("pat_groups_alloc", "ct_MatchGroupNs", True),
        "pat_group_copy": ("pat_group_copy", "ct_MatchGroupNs", True),
        "pat_groups_copy": ("pat_groups_copy", "ct_MatchGroupNs", True),
        "pat_groups_append": ("pat_groups_append", "ct_MatchGroupNs", True),
        "pat_cond_add": ("pat_cond_add", "ct_MatchGroupNs", True),
        "pat_sig_add": ("pat_sig_add", "ct_MatchGroupNs", True),
        "pat_group_bind_add": ("pat_group_bind_add", "ct_MatchGroupNs", True),
        "pat_root_set": ("pat_root_set", "ct_MatchGroupNs", True),
        "pat_int_base": ("pat_int_base", "ct_MatchArmNs", True),
        "pat_char_value": ("pat_char_value", "ct_MatchArmNs", True),
        "pat_group_variant": ("pat_group_variant", "ct_MatchArmNs", True),
        "pat_group_mention": ("pat_group_mention", "ct_MatchArmNs", True),
        "pat_group_catch": ("pat_group_catch", "ct_MatchArmNs", True),
        "pat_arm_finish": ("pat_arm_finish", "ct_MatchArmNs", True),
        "pat_cond_bind_ok": ("pat_cond_bind_ok", "ct_MatchArmNs", True),
        "stmt_match_host": ("host", "ct_StmtMatchNs", True),
        "match_expr_type_key_text": ("match_expr_type_key_text", "ct_StmtMatchNs", True),
        "ppa_variant": ("ppa_variant", "ct_StmtMatchNs", True),
        "ppa_struct_pattern": ("ppa_struct_pattern", "ct_StmtMatchNs", True),
    },
    "ExprTypeText": {
        "id_char": ("id_char", "ct_ExprTypeTextNs", True),
        "qual_at": ("qual_at", "ct_ExprTypeTextNs", True),
        "tnorm_text": ("tnorm_text", "ct_ExprTypeTextNs", True),
        "tbase_text": ("tbase_text", "ct_ExprTypeTextNs", True),
        "tscalar": ("tscalar", "ct_ExprTypeTextNs", True),
        "tnumeric": ("tnumeric", "ct_ExprTypeTextNs", True),
        "tclass": ("tclass", "ct_ExprTypeTextNs", True),
        "tstars": ("tstars", "ct_ExprTypeTextNs", True),
        "arg_class_text": ("arg_class_text", "ct_ExprTypeTextNs", True),
        "arg_class": ("arg_class", "ct_ExprTypeTextNs", True),
        "plist_next": ("plist_next", "ct_ExprTypeTextSubstNs", True),
        "plist_next_text": ("plist_next_text", "ct_ExprTypeTextSubstNs", True),
        "subst_tparam": ("subst_tparam", "ct_ExprTypeTextSubstNs", True),
        "subst_tparam_text": ("subst_tparam_text", "ct_ExprTypeTextSubstNs", True),
        "ref_type_is_const_value": ("ref_type_is_const_value", "ct_ExprTypeTextSubstNs", True),
        "slice_array_len": ("slice_array_len", "ct_ExprTypeTextSubstNs", True),
        "inst_impl_score": ("inst_impl_score", "ct_ExprTypeTextSubstNs", True),
    },
    "ExprSubscript": {
        "expr_subscript_host": ("host", "ct_ExprSubscriptNs", True),
        "ci_param_count": ("ci_param_count", "ct_ExprSubscriptNs", True),
        "ci_subst_type": ("ci_subst_type", "ct_ExprSubscriptNs", True),
        "ci_param_type": ("ci_param_type", "ct_ExprSubscriptNs", True),
        "ci_is_private": ("ci_is_private", "ct_ExprSubscriptNs", True),
        "ci_collect": ("ci_collect", "ct_ExprSubscriptNs", True),
        "ci_probe": ("ci_probe", "ct_ExprSubscriptNs", True),
        "ci_signature_text": ("ci_signature_text", "ct_ExprSubscriptNs", True),
        "ci_candidates_text": ("ci_candidates_text", "ct_ExprSubscriptNs", True),
        "ci_emit_failure": ("ci_emit_failure", "ct_ExprSubscriptNs", True),
        "ckf_is_adt": ("ckf_is_adt", "ct_ExprSubscriptLookupNs", True),
        "ckf_receiver_ok": ("ckf_receiver_ok", "ct_ExprSubscriptLookupNs", True),
        "ckf_candidates_text": ("ckf_candidates_text", "ct_ExprSubscriptLookupNs", True),
        "ckf_builtin_base": ("ckf_builtin_base", "ct_ExprSubscriptLookupNs", True),
    },
    "ExprCallCheck": {
        "expr_call_check_host": ("host", "ct_ExprCallCheckNs", True),
        "arity_check": ("arity_check", "ct_ExprCallCheckNs", True),
        "map_arity": ("map_arity", "ct_ExprCallCheckNs", True),
        "argtype_mismatch": ("argtype_mismatch", "ct_ExprCallCheckNs", True),
        "argtype_check": ("argtype_check", "ct_ExprCallCheckNs", True),
        "argtype_check_static": ("argtype_check_static", "ct_ExprCallCheckNs", True),
        "record_call": ("record_call", "ct_ExprCallCheckNs", True),
        "recv_mut_check": ("recv_mut_check", "ct_ExprCallCheckNs", True),
    },
    "Stmt": {
        "agg_span_end": ("agg_span_end", "ct_StmtAggNs", True),
        "agg_lookahead_has_method": ("agg_lookahead_has_method", "ct_StmtAgg", False),
        "agg_struct_index": ("agg_struct_index", "ct_StmtAgg", False),
        "parse_struct_agg_init": ("parse_struct_agg_init", "ct_StmtAgg", False),
        "ct_stmt_bind": None,
    },
    "ExprAdtCtor": {
        "expr_adt_ctor_host": ("host", "ct_ExprAdtCtorNs", True),
        "adt_ctor_ahead": ("adt_ctor_ahead", "ct_ExprAdtCtorNs", True),
        "parse_adt_ctor": ("parse_adt_ctor", "ct_ExprAdtCtorNs", True),
    },
    "TypeChk": {
        "chk_bind": ("chk_bind", "ct_TypeChkNs", True),
        "chk_pos_set": ("chk_pos_set", "ct_TypeChkNs", True),
        "chk_set_arg": ("chk_set_arg", "ct_TypeChkNs", True),
        "chk_pos_line": ("chk_pos_line", "ct_TypeChkNs", True),
        "chk_pos_col": ("chk_pos_col", "ct_TypeChkNs", True),
        "chk_pos_arg": ("chk_pos_arg", "ct_TypeChkNs", True),
        "chk_type": ("chk_type", "ct_TypeChkNs", True),
        "chk_type_text": ("chk_type_text", "ct_TypeChkNs", True),
        "chk_assignable": ("chk_assignable", "ct_TypeChkNs", True),
        "chk_mcall_args": ("chk_mcall_args", "ct_TypeChkNs", True),
        "chk_callptr_args": ("chk_callptr_args", "ct_TypeChkNs", True),
        "chk_brace_init": ("chk_brace_init", "ct_TypeChkNs", True),
    },
    "Mem2Writes": {
        "mem2_add_arg": ("mem2_add_arg", "ct_Mem2WritesNs", True),
        "mem2_add_call": ("mem2_add_call", "ct_Mem2WritesNs", True),
        "mem2_param_node": ("mem2_param_node", "ct_Mem2WritesNs", True),
        "mem2_fn_params": ("mem2_fn_params", "ct_Mem2WritesNs", True),
        "mem2_param_index": ("mem2_param_index", "ct_Mem2WritesNs", True),
        "mem2_lhs_escapes": ("mem2_lhs_escapes", "ct_Mem2WritesNs", True),
        "mem2_container_method": ("mem2_container_method", "ct_Mem2WritesNs", True),
        "mem2_receiver_is_container": ("mem2_receiver_is_container", "ct_Mem2WritesNs", True),
        "mem2_mark_direct": ("mem2_mark_direct", "ct_Mem2WritesNs", True),
        "mem2_scan_function": ("mem2_scan_function", "ct_Mem2WritesNs", True),
        "mem2_finish_unit": ("mem2_finish_unit", "ct_Mem2WritesNs", True),
    },
    "ExprPure": {
        "arg_count": ("arg_count", "ct_ExprPureNs", True),
        "slice_range_ahead": ("slice_range_ahead", "ct_ExprPureNs", True),
        "is_range_index": ("is_range_index", "ct_ExprPureNs", True),
        "closure_capture_index": ("closure_capture_index", "ct_ExprPureNs", True),
        "bind_conv_key": ("bind_conv_key", "ct_ExprPureNs", True),
        "bind_conv_key_text": ("bind_conv_key_text", "ct_ExprPureNs", True),
        "bind_conv_on": ("bind_conv_on", "ct_ExprPureNs", True),
        "expr_is_builtin_Box_type": ("expr_is_builtin_Box_type", "ct_ExprPureNs", True),
        "bplus_space": ("bplus_space", "ct_ExprPureNs", True),
        "bplus_id": ("bplus_id", "ct_ExprPureNs", True),
        "bplus_lit_type_text": ("bplus_lit_type_text", "ct_ExprPureNs", True),
    },
    "StmtRangeText": {
        "range_word_is": ("range_word_is", "ct_StmtRangeTextNs", True),
        "loop_count_class": ("loop_count_class", "ct_StmtRangeTextNs", True),
        "map_brace_target_text": ("map_brace_target_text", "ct_StmtRangeTextNs", True),
        "map_brace_target": ("map_brace_target", "ct_StmtRangeTextNs", True),
        "range_digit": ("range_digit", "ct_StmtRangeTextNs", True),
        "range_dim_value": ("range_dim_value", "ct_StmtRangeTextNs", True),
        "range_element_spelling": ("range_element_spelling", "ct_StmtRangeTextNs", True),
        "range_element_spelling_text": ("range_element_spelling_text", "ct_StmtRangeTextNs", True),
        "range_vec_target_text": ("range_vec_target_text", "ct_StmtRangeTextNs", True),
        "range_vec_target": ("range_vec_target", "ct_StmtRangeTextNs", True),
        "vbrace_type_same": ("vbrace_type_same", "ct_StmtRangeTextNs", True),
    },
    "Expr": {
        "tmpl_path_dot": ("tmpl_path_dot", "ct_ExprNs", True),
        "tmpl_type_key": ("tmpl_type_key", "ct_ExprNs", True),
        "strview_type_is": ("strview_type_is", "ct_ExprNs", True),
        "cast_qualifier_word": ("cast_qualifier_word", "ct_ExprNs", True),
        "cast_word_is": ("cast_word_is", "ct_ExprNs", True),
        "cast_scalar_word": ("cast_scalar_word", "ct_ExprNs", True),
        "cast_trim_lead": ("cast_trim_lead", "ct_ExprNs", True),
        "cast_trim_tail": ("cast_trim_tail", "ct_ExprNs", True),
        "cast_scalar_spelling": ("cast_scalar_spelling", "ct_ExprNs", True),
        "cast_std_opaque": ("cast_std_opaque", "ct_ExprNs", True),
        "ct_expr_bind": None,
    },
    "MapBuild": {
        "mapb_ident": ("mapb_ident", "ct_MapBuildNs", True),
        "mapb_type_word": ("mapb_type_word", "ct_MapBuildNs", True),
        "mapb_all_caps": ("mapb_all_caps", "ct_MapBuildNs", True),
        "mapb_param_index": ("mapb_param_index", "ct_MapBuildNs", True),
        "ct_mapbuild_bind": None,
    },
    "ExprTypeParse": {
        "inst_spell": ("inst_spell", "ct_ExprTypeParseNs", True),
        "type_only_qualifiers": ("type_only_qualifiers", "ct_ExprTypeParseNs", True),
        "expr_type_parse_host": ("host", "ct_ExprTypeParseNs", True),
    },
    "ExprStaticType": {
        "fnptr_sig_parts": ("fnptr_sig_parts", "ct_ExprStaticTypeNs", True),
        "fnptr_param_count": ("fnptr_param_count", "ct_ExprStaticTypeNs", True),
        "expr_static_type_host": ("host", "ct_ExprStaticTypeNs", True),
    },
    "StmtRangeScan": {
        "range_spelling": ("range_spelling", "ct_StmtRangeScanNs", True),
        "range_spelling_text": ("range_spelling_text", "ct_StmtRangeScanNs", True),
        "range_bound_value_text": ("range_bound_value_text", "ct_StmtRangeScanNs", True),
        "range_bound_value": ("range_bound_value", "ct_StmtRangeScanNs", True),
    },
    "StmtScope": {
        "var_scope": ("var_scope", "ct_StmtScopeNs", True),
        "outlives": ("outlives", "ct_StmtScopeNs", True),
    },
    "ExprCore": {
        "expr_type_spelling": ("expr_type_spelling", "ct_ExprCoreNs", True),
        "expr_call_site": ("expr_call_site", "ct_ExprCoreNs", True),
    },
    "ExprOptional": {
        "expr_optional_host": ("host", "ct_ExprOptionalNs", True),
        "trait_inst_spell": ("trait_inst_spell", "ct_ExprOptionalNs", True),
    },
    "ExprInstantiate": {
        "expr_instantiate_host": ("host", "ct_ExprInstantiateNs", True),
    },
    "ExprClosure": {
        "expr_closure_host": ("host", "ct_ExprClosureNs", True),
    },
    "StmtUninit": {
        "stmt_uninit_host": ("host", "ct_StmtUninitNs", True),
    },
    "StmtSwitch": {
        "stmt_switch_host": ("host", "ct_StmtSwitchNs", True),
    },
    "StmtControl": {
        "stmt_control_host": ("host", "ct_StmtControlNs", True),
    },
    "StmtDefer": {
        "stmt_defer_host": ("host", "ct_StmtDeferNs", True),
    },
    "StmtLoop": {
        "stmt_loop_host": ("host", "ct_StmtLoopNs", True),
    },
}

# Free functions that legitimately stay free, with their required category.
ALLOWED_FREE = {
    "StmtControl": {},
    "StmtDefer": {},
    "StmtLoop": {},
    "StmtSwitch": {},
    "StmtUninit": {},
    "ExprClosure": {},
    "ExprInstantiate": {},
    "ExprOptional": {},
    "ExprCore": {},
    "StmtScope": {},
    "StmtRangeScan": {},
    "ExprStaticType": {},
    "ExprTypeParse": {},
    "MapBuild": {"ct_mapbuild_bind": "ffi"},
    "StmtRangeText": {},
    "ExprPure": {},
    "Mem2Writes": {},
    "TypeChk": {},
    "ExprTypes": {
        "chk_h_type": "callback",
        "chk_h_type_text": "callback",
        "chk_h_assignable": "callback",
        "chk_h_mcall_args": "callback",
        "chk_h_callptr_args": "callback",
        "chk_h_brace_init": "callback",
    },
    "ExprSubscript": {},
    "ExprTypeText": {},
    "ExprCallCheck": {},
    "ExprAdtCtor": {},
    "Expr": {"ct_expr_bind": "ffi"},
    "Stmt": {"ct_stmt_bind": "ffi"},
    "StmtMatch": {},
    "Parser": {
        "parser_st_hook": "callback",
        "ct_parse_bind": "ffi",
        "ct_parse_io_call_line": "entry",
    },
}

# Owners that predate the batch and are allowed to keep their methods.
PREEXISTING = {
    "StmtControl": {"ct_StmtControl"},
    "StmtDefer": {"Stmt", "ct_StmtDefer"},
    "StmtLoop": {"Stmt", "ct_StmtLoop"},
    "StmtSwitch": {"Stmt", "ct_StmtSwitch"},
    "StmtUninit": {"ct_StmtUninit"},
    "ExprClosure": {"Expr", "ct_ExprClosure"},
    "ExprInstantiate": {"Expr", "ct_ExprInstantiate"},
    "ExprOptional": {"ct_ExprOptional"},
    "ExprCore": {"Expr"},
    "StmtScope": set(),
    "StmtRangeScan": set(),
    "ExprStaticType": {"Expr", "ct_ExprStaticType"},
    "ExprTypeParse": {"Expr", "ct_ExprTypeParse"},
    "MapBuild": {"MapBuild"},
    "StmtRangeText": set(),
    "ExprPure": set(),
    "Mem2Writes": set(),
    "TypeChk": set(),
    "ExprTypes": {"Expr", "ct_ExprTypes"},
    "ExprSubscript": {"ct_ExprSubscript"},
    "ExprTypeText": set(),
    "ExprCallCheck": {"Expr", "ct_ExprCallCheck"},
    "ExprAdtCtor": {"ct_ExprAdtCtor"},
    "Expr": {"Expr", "ct_ExprAtom", "ct_ExprChain", "ct_ExprConvert",
             "ct_ExprPostfix", "ct_ExprScan", "ct_ExprTemplate"},
    "Stmt": {"Stmt", "ct_StmtAssign", "ct_StmtBrace", "ct_StmtOwn",
             "ct_StmtSpecial"},
    "StmtMatch": {"Stmt", "ct_StmtMatch"},
    "Parser": {"Parser", "ct_ParseBody", "ct_ParseDecl", "ct_ParseEnum",
               "ct_ParseGeneric", "ct_ParseImpl"},
}

ALL = ["StmtControl", "StmtDefer", "StmtLoop", "StmtSwitch", "StmtUninit",
       "ExprClosure", "ExprInstantiate", "ExprOptional", "ExprCore",
       "StmtScope", "StmtRangeScan", "ExprStaticType", "ExprTypeParse",
       "MapBuild", "StmtRangeText", "ExprPure", "Mem2Writes", "TypeChk",
       "ExprTypes", "ExprSubscript", "ExprTypeText", "ExprCallCheck",
       "ExprAdtCtor", "Expr", "Stmt", "StmtMatch", "Parser"]


def header_of(src, fn):
    lines = src.splitlines()
    return " ".join(lines[fn["hdr_line"] - 1:fn["line"] - 1]).strip()


def main():
    errors = []
    scanned = {u["path"]: u for u in inv.scan(ROOT)}
    tsv = open(os.path.join(ROOT, "selfhost", "types.tsv"),
               encoding="utf-8").read()
    baseline = open(os.path.join(ROOT, "tools", "gates",
                                 "ct-free-baseline.tsv"),
                    encoding="utf-8").read()
    for unit in LANDED:
        rel = "selfhost/ct-ast/" + UNIT_PATH[unit]
        u = scanned.get(rel)
        if u is None:
            errors.append("%s: unit is missing" % rel)
            continue
        src = open(os.path.join(ROOT, rel), encoding="utf-8").read()
        fns = u["functions"]
        allowed_free = ALLOWED_FREE.get(unit, {})
        for f in fns:
            if f["kind"] != "free":
                continue
            labels = labels_for(src.splitlines(),
                                max(0, f["hdr_line"] - 1))
            want_label = allowed_free.get(f["name"])
            if want_label is None or not labels or labels[0][0] != want_label:
                errors.append("%s:%d: '%s' is still an untagged free function"
                              % (rel, f["line"], f["name"]))
        if "ct-free:" in src and unit not in ALLOWED_FREE:
            errors.append("%s: a ct-free tag is still present" % rel)
        want = UNITS.get(unit, {})
        owners = {v[1] for v in want.values() if v is not None and v[1] is not None}
        pre = PREEXISTING.get(unit, set())
        if (rel + "\t") in baseline:
            errors.append("%s: ct-free-baseline still pins the unit" % rel)
        for old, spec in sorted(want.items()):
            if any(f["kind"] == "free" and f["name"] == old for f in fns):
                if old not in allowed_free:
                    errors.append("%s: old free function '%s' survives"
                                  % (rel, old))
            if (spec is None or spec[0] != old) and old not in allowed_free:
                if any(f["name"] == old for f in fns):
                    errors.append("%s: old name '%s' still exists" % (rel, old))
            if spec is None:
                continue
            method, owner, is_static = spec
            cand = [f for f in fns
                    if f["name"] == method and f["kind"] == "method"
                    and (f.get("owner") or "") == owner]
            if not cand:
                errors.append("%s: method '%s' on %r (from '%s') is missing"
                              % (rel, method, owner, old))
                continue
            f = cand[0]
            static_seen = bool(re.search(r"\bstatic\b", header_of(src, f)))
            if static_seen != is_static:
                errors.append("%s: '%s' static is %r, expected %r"
                              % (rel, method, static_seen, is_static))
        for f in fns:
            if f["kind"] != "method":
                continue
            owner = f.get("owner") or ""
            if owner in pre or owner in owners:
                continue
            errors.append("%s:%d: '%s' has an unexpected owner %r"
                          % (rel, f["line"], f["name"], owner))
        counts = {}
        for f in fns:
            if f["kind"] == "method" and (f.get("owner") or "").startswith("ct_"):
                counts[f["owner"]] = counts.get(f["owner"], 0) + 1
        for owner in sorted({v[1] for v in want.values()
                             if v is not None and v[1] is not None
                             and v[1].startswith("ct_")}):
            n = counts.get(owner, 0)
            if n > 12:
                errors.append("%s: companion %s has %d methods (>12)"
                              % (rel, owner, n))
            if n == 0:
                errors.append("%s: companion %s carries no method"
                              % (rel, owner))
            if ("\t%s\t" % owner) not in tsv:
                errors.append("%s: companion %s is not declared in types.tsv"
                              % (UNIT_PATH[unit], owner))
    if sorted(LANDED) == sorted(ALL):
        free = 0
        tagged = 0
        for rel, u in scanned.items():
            lines = open(os.path.join(ROOT, rel),
                         encoding="utf-8").read().splitlines()
            for f in u["functions"]:
                if f["kind"] != "free":
                    continue
                free += 1
                if labels_for(lines, max(0, f["hdr_line"] - 1)):
                    tagged += 1
        legacy = free - tagged
        if legacy > 277:
            errors.append("legacy free functions is %d, above the O7.7 "
                          "exit 277" % legacy)
    for e in errors:
        print("check_o77_units: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o77_units: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o77_units: ok (%d landed unit(s); O7.7 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
