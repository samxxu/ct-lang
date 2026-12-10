#!/usr/bin/env python3
"""check_o75_emit.py - REF-3c O7.5 emit/build free-function closeout (shapes).

O7.5 converts the ten `emit/` + `build/EmitBoundary.h.ct` units' free
functions: the big objects follow D-067 B4 (`ct_EmitBind`/`ct_EmitCfg`/
`ct_EmitRun`, `ct_EntryText`/`ct_EntryMap`, the three EmitBoundary
companions), the small stateless helpers land on a static-only namespace, and
`LirPrint` grows the `LirPrinter` object (the printing helpers become its
methods, the recursive statement/expression walk sits in a `use` trait).

This fixture is the red-first shape check for the batch.  `LANDED` names the
units already converted; every landed unit must have 0 free functions and no
`ct-free:` tag, each expected function must be a method on the documented
owner, and every companion must stay at or below the 12-method cap.  When the
last unit lands the global baseline is checked too (758 -> 608).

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

LANDED = ["EmitterCore", "Init", "EmitterMapText", "EmitHeader", "EmitterText", "EmitterQuery", "EntryWriter", "EmitBoundary", "Emitter"]

# unit -> {old free function: (method, owner, static?)}
UNITS = {
    "EmitterCore": {
        "ct_export_name": ("export_name", "ct_EmitName", True),
        "ct_export_join": ("export_join", "ct_EmitName", True),
        "ct_export_join3": ("export_join3", "ct_EmitName", True),
    },
    "EntryWriter": {
        "ee_iface_type_text": ("iface_type_text", "ct_EntryText", True),
        "ee_type_has_array_init": ("type_has_array_init", "ct_EntryText", True),
        "ct_base_type_text": ("base_type_text", "ct_EntryText", True),
        "ct_norm_type_text": ("norm_type_text", "ct_EntryText", True),
        "ct_layout_base": ("layout_base", "ct_EntryText", True),
        "ct_spell_container_release": ("spell_container_release", "ct_EntryText", True),
        "ee_map_count": ("map_count", "ct_EntryMap", True),
        "ee_map_at": ("map_at", "ct_EntryMap", True),
        "ee_call_count": ("call_count", "ct_EntryMap", True),
        "ee_call_at": ("call_at", "ct_EntryMap", True),
        "ee_elem_foreign": ("elem_foreign", "ct_EntryMap", True),
        "ee_io_header_for": ("io_header_for", "ct_EntryMap", True),
        "ee_map_row_live": ("map_row_live", "ct_EntryMap", True),
        "ct_shell_inc": ("shell_inc", "ct_EntryMap", True),
        "ct_map_plan_add": ("map_plan_add", "ct_EntryMap", True),
    },
    "EmitBoundary": {
        "emit_boundary_bind": ("bind", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_units": ("bind_units", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_io_mask": ("bind_io_mask", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_path": ("set_path", "ct_EmitBoundaryCfg", True),
        "emit_boundary_clear_builtins": ("clear_builtins", "ct_EmitBoundaryCfg", True),
        "emit_boundary_add_builtin": ("add_builtin", "ct_EmitBoundaryCfg", True),
        "emit_boundary_no_write": ("no_write", "ct_EmitBoundaryCfg", True),
        "emit_boundary_ntmp": ("ntmp", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_user_trim": ("set_user_trim", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_lir_body_hook": ("set_lir_body_hook", "ct_EmitBoundaryCfg", True),
        "emit_boundary_plan_reset": ("plan_reset", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_program": ("plan_program", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_abi": ("plan_abi", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_map": ("plan_map", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_model": ("plan_model", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_needs_layer": ("unit_needs_layer", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_dead_builtin": ("unit_dead_builtin", "ct_EmitBoundaryPlan", True),
        "emit_boundary_inst_layout_owner": ("inst_layout_owner", "ct_EmitBoundaryPlan", True),
        "emit_boundary_abi_source": ("abi_source", "ct_EmitBoundaryPlan", True),
        "emit_boundary_program": ("program", "ct_EmitBoundaryRun", True),
        "emit_boundary_header": ("header", "ct_EmitBoundaryRun", True),
        "emit_boundary_map": ("map", "ct_EmitBoundaryRun", True),
        "emit_boundary_model": ("model", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit": ("unit", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit_header": ("unit_header", "ct_EmitBoundaryRun", True),
        "emit_boundary_last_error": ("last_error", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_line": ("error_line", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_col": ("error_col", "ct_EmitBoundaryRun", True),
    },
    "Emitter": {
        "ct_emit_bind": ("bind", "ct_EmitBind", True),
        "ct_emit_bind_tables": ("bind_tables", "ct_EmitBind", True),
        "ct_emit_bind_units": ("bind_units", "ct_EmitBind", True),
        "ct_emit_bind_flags": ("bind_flags", "ct_EmitBind", True),
        "ct_emit_bind_layout": ("bind_layout", "ct_EmitBind", True),
        "ct_emit_bind_parse": ("bind_parse", "ct_EmitBind", True),
        "ct_emit_bind_io_mask": ("bind_io_mask", "ct_EmitBind", True),
        "ct_emit_ntmp": ("ntmp", "ct_EmitCfg", True),
        "ct_emit_set_out": ("set_out", "ct_EmitCfg", True),
        "ct_emit_body_hook": ("body_hook", "ct_EmitCfg", True),
        "ct_emit_clear_builtins": ("clear_builtins", "ct_EmitCfg", True),
        "ct_emit_add_builtin": ("add_builtin", "ct_EmitCfg", True),
        "ct_emit_set_path": ("set_path", "ct_EmitCfg", True),
        "ct_emit_set_user_node_start": ("set_user_node_start", "ct_EmitCfg", True),
        "ct_emit_set_self_trim": ("set_self_trim", "ct_EmitCfg", True),
        "ct_emit_set_user_trim": ("set_user_trim", "ct_EmitCfg", True),
        "ct_emit_set_no_write": ("set_no_write", "ct_EmitCfg", True),
        "ct_emit_no_write": ("no_write", "ct_EmitCfg", True),
        "shell_ctx_init": ("shell_ctx_init", "ct_EmitCfg", True),
        "ct_emit_abi_source": ("abi_source", "ct_EmitRun", True),
        "ct_emit_program": ("program", "ct_EmitRun", True),
        "ct_emit_unit": ("unit", "ct_EmitRun", True),
        "ct_emit_unit_header": ("unit_header", "ct_EmitRun", True),
        "ct_emit_header": ("header", "ct_EmitRun", True),
        "ct_emit_map": ("map", "ct_EmitRun", True),
        "ct_emit_model": ("model", "ct_EmitRun", True),
        "ct_emit_last_error": ("last_error", "ct_EmitRun", True),
        "ct_emit_error_line": ("error_line", "ct_EmitRun", True),
        "ct_emit_error_col": ("error_col", "ct_EmitRun", True),
    },
    "EmitterQuery": {
        "sb_life_needs_handle_guard": ("needs_handle_guard", "ct_EmitQueryNs", True),
        "impl_writes": ("writes", "ct_EmitQueryNs", True),
        "impl_exists_anywhere": ("exists_anywhere", "ct_EmitQueryNs", True),
        "default_missing_field_text": ("missing_field_text", "ct_EmitQueryNs", True),
        "map_param_index": ("param_index", "ct_EmitQueryNs", True),
        "trait_qual_name": ("qual_name", "ct_EmitQueryNs", True),
        "inst_is_builtin_Box": ("is_builtin_Box", "ct_EmitQueryNs", True),
        "emit_impl_score": ("impl_score", "ct_EmitQueryNs", True),
        "type_needs_layout": ("needs_layout", "ct_EmitQueryNs", True),
        "type_inst_index": ("inst_index", "ct_EmitQueryNs", True),
        "materializable_ctype": ("materializable", "ct_EmitQueryNs", True),
    },
    "EmitterText": {
        "dims_depth": ("dims", "ct_EmitTextNs", True),
        "hoist_ctype": ("hoist", "ct_EmitTextNs", True),
        "sb_prefix": ("prefix", "ct_EmitTextNs", True),
        "sb_text_has_word": ("has_word", "ct_EmitTextNs", True),
        "sb_text_place_p": ("is_place", "ct_EmitTextNs", True),
        "sb_view_ret": ("view_ret", "ct_EmitTextNs", True),
        "unit_has_adt": ("has_adt", "ct_EmitTextNs", True),
        "init_has_elem_groups": ("has_elem_groups", "ct_EmitTextNs", True),
        "elem_ret_ctype": ("ret_ctype", "ct_EmitTextNs", True),
    },
    "EmitHeader": {
        "abi_param_row": ("param_row", "ct_EmitHeaderNs", True),
        "abi_write_param": ("write_param", "ct_EmitHeaderNs", True),
        "abi_write_sig": ("write_sig", "ct_EmitHeaderNs", True),
        "abi_fwd_add": ("fwd_add", "ct_EmitHeaderNs", True),
        "abi_obj_name": ("obj_name", "ct_EmitHeaderNs", True),
        "abi_sig_same": ("sig_same", "ct_EmitHeaderNs", True),
        "abi_build_groups": ("build_groups", "ct_EmitHeaderNs", True),
    },
    "EmitterMapText": {
        "map_path_base": ("path_base", "ct_EmitMapTextNs", True),
        "map_bind_key_text": ("bind_key_text", "ct_EmitMapTextNs", True),
        "map_clean_type_text": ("clean_type_text", "ct_EmitMapTextNs", True),
        "map_recipe_callee_text": ("recipe_callee_text", "ct_EmitMapTextNs", True),
        "map_is_ident": ("is_ident", "ct_EmitMapTextNs", True),
        "map_repeatable": ("repeatable", "ct_EmitMapTextNs", True),
    },
    "Init": {
        "put_indent": ("indent", "ct_InitNs", True),
        "unqual": ("unqualify", "ct_InitNs", True),
        "base_type_key": ("type_key", "ct_InitNs", True),
        "ct_init_bind": ("bind", "ct_InitNs", True),
    },
}
# Free functions that legitimately stay free (a C function pointer / entry).
ALLOWED_FREE = {
    "EntryWriter": {"ee_lir_body": "callback"},
}

UNIT_PATH = {
    "EmitterCore": "emit/EmitterCore.h.ct",
    "Init": "emit/Init.h.ct",
    "EmitterMapText": "emit/EmitterMapText.h.ct",
    "EmitHeader": "emit/EmitHeader.h.ct",
    "EmitterText": "emit/EmitterText.h.ct",
    "EmitterQuery": "emit/EmitterQuery.h.ct",
    "EntryWriter": "emit/EntryWriter.h.ct",
    "EmitBoundary": "build/EmitBoundary.h.ct",
    "Emitter": "emit/Emitter.h.ct",
    "LirPrint": "emit/LirPrint.h.ct",
}
ALL = ["EmitterCore", "Init", "EmitterMapText", "EmitHeader", "EmitterText",
       "EmitterQuery", "EntryWriter", "EmitBoundary", "Emitter", "LirPrint"]
# Owners that predate this batch and are allowed to keep methods in the unit.
PREEXISTING = {
    "EmitterCore": {"Emitter", "WriterContext", "EmitEnv", "EmitUnitView",
                    "EmitModes", "EmitAlloc", "EmitAbi", "EmitParseScratch",
                    "EmitHoistScratch", "EmitIntoScratch", "EmitFail",
                    "EmitGeneric", "EmitClosure", "EmitMapScratch"},
    "EntryWriter": {
        "ee_iface_type_text": ("iface_type_text", "ct_EntryText", True),
        "ee_type_has_array_init": ("type_has_array_init", "ct_EntryText", True),
        "ct_base_type_text": ("base_type_text", "ct_EntryText", True),
        "ct_norm_type_text": ("norm_type_text", "ct_EntryText", True),
        "ct_layout_base": ("layout_base", "ct_EntryText", True),
        "ct_spell_container_release": ("spell_container_release", "ct_EntryText", True),
        "ee_map_count": ("map_count", "ct_EntryMap", True),
        "ee_map_at": ("map_at", "ct_EntryMap", True),
        "ee_call_count": ("call_count", "ct_EntryMap", True),
        "ee_call_at": ("call_at", "ct_EntryMap", True),
        "ee_elem_foreign": ("elem_foreign", "ct_EntryMap", True),
        "ee_io_header_for": ("io_header_for", "ct_EntryMap", True),
        "ee_map_row_live": ("map_row_live", "ct_EntryMap", True),
        "ct_shell_inc": ("shell_inc", "ct_EntryMap", True),
        "ct_map_plan_add": ("map_plan_add", "ct_EntryMap", True),
    },
    "EmitBoundary": {
        "emit_boundary_bind": ("bind", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_units": ("bind_units", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_io_mask": ("bind_io_mask", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_path": ("set_path", "ct_EmitBoundaryCfg", True),
        "emit_boundary_clear_builtins": ("clear_builtins", "ct_EmitBoundaryCfg", True),
        "emit_boundary_add_builtin": ("add_builtin", "ct_EmitBoundaryCfg", True),
        "emit_boundary_no_write": ("no_write", "ct_EmitBoundaryCfg", True),
        "emit_boundary_ntmp": ("ntmp", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_user_trim": ("set_user_trim", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_lir_body_hook": ("set_lir_body_hook", "ct_EmitBoundaryCfg", True),
        "emit_boundary_plan_reset": ("plan_reset", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_program": ("plan_program", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_abi": ("plan_abi", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_map": ("plan_map", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_model": ("plan_model", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_needs_layer": ("unit_needs_layer", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_dead_builtin": ("unit_dead_builtin", "ct_EmitBoundaryPlan", True),
        "emit_boundary_inst_layout_owner": ("inst_layout_owner", "ct_EmitBoundaryPlan", True),
        "emit_boundary_abi_source": ("abi_source", "ct_EmitBoundaryPlan", True),
        "emit_boundary_program": ("program", "ct_EmitBoundaryRun", True),
        "emit_boundary_header": ("header", "ct_EmitBoundaryRun", True),
        "emit_boundary_map": ("map", "ct_EmitBoundaryRun", True),
        "emit_boundary_model": ("model", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit": ("unit", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit_header": ("unit_header", "ct_EmitBoundaryRun", True),
        "emit_boundary_last_error": ("last_error", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_line": ("error_line", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_col": ("error_col", "ct_EmitBoundaryRun", True),
    },
    "Emitter": {
        "ct_emit_bind": ("bind", "ct_EmitBind", True),
        "ct_emit_bind_tables": ("bind_tables", "ct_EmitBind", True),
        "ct_emit_bind_units": ("bind_units", "ct_EmitBind", True),
        "ct_emit_bind_flags": ("bind_flags", "ct_EmitBind", True),
        "ct_emit_bind_layout": ("bind_layout", "ct_EmitBind", True),
        "ct_emit_bind_parse": ("bind_parse", "ct_EmitBind", True),
        "ct_emit_bind_io_mask": ("bind_io_mask", "ct_EmitBind", True),
        "ct_emit_ntmp": ("ntmp", "ct_EmitCfg", True),
        "ct_emit_set_out": ("set_out", "ct_EmitCfg", True),
        "ct_emit_body_hook": ("body_hook", "ct_EmitCfg", True),
        "ct_emit_clear_builtins": ("clear_builtins", "ct_EmitCfg", True),
        "ct_emit_add_builtin": ("add_builtin", "ct_EmitCfg", True),
        "ct_emit_set_path": ("set_path", "ct_EmitCfg", True),
        "ct_emit_set_user_node_start": ("set_user_node_start", "ct_EmitCfg", True),
        "ct_emit_set_self_trim": ("set_self_trim", "ct_EmitCfg", True),
        "ct_emit_set_user_trim": ("set_user_trim", "ct_EmitCfg", True),
        "ct_emit_set_no_write": ("set_no_write", "ct_EmitCfg", True),
        "ct_emit_no_write": ("no_write", "ct_EmitCfg", True),
        "shell_ctx_init": ("shell_ctx_init", "ct_EmitCfg", True),
        "ct_emit_abi_source": ("abi_source", "ct_EmitRun", True),
        "ct_emit_program": ("program", "ct_EmitRun", True),
        "ct_emit_unit": ("unit", "ct_EmitRun", True),
        "ct_emit_unit_header": ("unit_header", "ct_EmitRun", True),
        "ct_emit_header": ("header", "ct_EmitRun", True),
        "ct_emit_map": ("map", "ct_EmitRun", True),
        "ct_emit_model": ("model", "ct_EmitRun", True),
        "ct_emit_last_error": ("last_error", "ct_EmitRun", True),
        "ct_emit_error_line": ("error_line", "ct_EmitRun", True),
        "ct_emit_error_col": ("error_col", "ct_EmitRun", True),
    },
    "EmitterQuery": {
        "sb_life_needs_handle_guard": ("needs_handle_guard", "ct_EmitQueryNs", True),
        "impl_writes": ("writes", "ct_EmitQueryNs", True),
        "impl_exists_anywhere": ("exists_anywhere", "ct_EmitQueryNs", True),
        "default_missing_field_text": ("missing_field_text", "ct_EmitQueryNs", True),
        "map_param_index": ("param_index", "ct_EmitQueryNs", True),
        "trait_qual_name": ("qual_name", "ct_EmitQueryNs", True),
        "inst_is_builtin_Box": ("is_builtin_Box", "ct_EmitQueryNs", True),
        "emit_impl_score": ("impl_score", "ct_EmitQueryNs", True),
        "type_needs_layout": ("needs_layout", "ct_EmitQueryNs", True),
        "type_inst_index": ("inst_index", "ct_EmitQueryNs", True),
        "materializable_ctype": ("materializable", "ct_EmitQueryNs", True),
    },
    "EmitterText": {
        "dims_depth": ("dims", "ct_EmitTextNs", True),
        "hoist_ctype": ("hoist", "ct_EmitTextNs", True),
        "sb_prefix": ("prefix", "ct_EmitTextNs", True),
        "sb_text_has_word": ("has_word", "ct_EmitTextNs", True),
        "sb_text_place_p": ("is_place", "ct_EmitTextNs", True),
        "sb_view_ret": ("view_ret", "ct_EmitTextNs", True),
        "unit_has_adt": ("has_adt", "ct_EmitTextNs", True),
        "init_has_elem_groups": ("has_elem_groups", "ct_EmitTextNs", True),
        "elem_ret_ctype": ("ret_ctype", "ct_EmitTextNs", True),
    },
    "EmitHeader": {
        "abi_param_row": ("param_row", "ct_EmitHeaderNs", True),
        "abi_write_param": ("write_param", "ct_EmitHeaderNs", True),
        "abi_write_sig": ("write_sig", "ct_EmitHeaderNs", True),
        "abi_fwd_add": ("fwd_add", "ct_EmitHeaderNs", True),
        "abi_obj_name": ("obj_name", "ct_EmitHeaderNs", True),
        "abi_sig_same": ("sig_same", "ct_EmitHeaderNs", True),
        "abi_build_groups": ("build_groups", "ct_EmitHeaderNs", True),
    },
    "EmitterMapText": {
        "map_path_base": ("path_base", "ct_EmitMapTextNs", True),
        "map_bind_key_text": ("bind_key_text", "ct_EmitMapTextNs", True),
        "map_clean_type_text": ("clean_type_text", "ct_EmitMapTextNs", True),
        "map_recipe_callee_text": ("recipe_callee_text", "ct_EmitMapTextNs", True),
        "map_is_ident": ("is_ident", "ct_EmitMapTextNs", True),
        "map_repeatable": ("repeatable", "ct_EmitMapTextNs", True),
    },
    "Init": {"Init"},
    "EntryWriter": {
        "ee_iface_type_text": ("iface_type_text", "ct_EntryText", True),
        "ee_type_has_array_init": ("type_has_array_init", "ct_EntryText", True),
        "ct_base_type_text": ("base_type_text", "ct_EntryText", True),
        "ct_norm_type_text": ("norm_type_text", "ct_EntryText", True),
        "ct_layout_base": ("layout_base", "ct_EntryText", True),
        "ct_spell_container_release": ("spell_container_release", "ct_EntryText", True),
        "ee_map_count": ("map_count", "ct_EntryMap", True),
        "ee_map_at": ("map_at", "ct_EntryMap", True),
        "ee_call_count": ("call_count", "ct_EntryMap", True),
        "ee_call_at": ("call_at", "ct_EntryMap", True),
        "ee_elem_foreign": ("elem_foreign", "ct_EntryMap", True),
        "ee_io_header_for": ("io_header_for", "ct_EntryMap", True),
        "ee_map_row_live": ("map_row_live", "ct_EntryMap", True),
        "ct_shell_inc": ("shell_inc", "ct_EntryMap", True),
        "ct_map_plan_add": ("map_plan_add", "ct_EntryMap", True),
    },
    "EmitBoundary": {
        "emit_boundary_bind": ("bind", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_units": ("bind_units", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_io_mask": ("bind_io_mask", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_path": ("set_path", "ct_EmitBoundaryCfg", True),
        "emit_boundary_clear_builtins": ("clear_builtins", "ct_EmitBoundaryCfg", True),
        "emit_boundary_add_builtin": ("add_builtin", "ct_EmitBoundaryCfg", True),
        "emit_boundary_no_write": ("no_write", "ct_EmitBoundaryCfg", True),
        "emit_boundary_ntmp": ("ntmp", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_user_trim": ("set_user_trim", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_lir_body_hook": ("set_lir_body_hook", "ct_EmitBoundaryCfg", True),
        "emit_boundary_plan_reset": ("plan_reset", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_program": ("plan_program", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_abi": ("plan_abi", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_map": ("plan_map", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_model": ("plan_model", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_needs_layer": ("unit_needs_layer", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_dead_builtin": ("unit_dead_builtin", "ct_EmitBoundaryPlan", True),
        "emit_boundary_inst_layout_owner": ("inst_layout_owner", "ct_EmitBoundaryPlan", True),
        "emit_boundary_abi_source": ("abi_source", "ct_EmitBoundaryPlan", True),
        "emit_boundary_program": ("program", "ct_EmitBoundaryRun", True),
        "emit_boundary_header": ("header", "ct_EmitBoundaryRun", True),
        "emit_boundary_map": ("map", "ct_EmitBoundaryRun", True),
        "emit_boundary_model": ("model", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit": ("unit", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit_header": ("unit_header", "ct_EmitBoundaryRun", True),
        "emit_boundary_last_error": ("last_error", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_line": ("error_line", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_col": ("error_col", "ct_EmitBoundaryRun", True),
    },
    "Emitter": {
        "ct_emit_bind": ("bind", "ct_EmitBind", True),
        "ct_emit_bind_tables": ("bind_tables", "ct_EmitBind", True),
        "ct_emit_bind_units": ("bind_units", "ct_EmitBind", True),
        "ct_emit_bind_flags": ("bind_flags", "ct_EmitBind", True),
        "ct_emit_bind_layout": ("bind_layout", "ct_EmitBind", True),
        "ct_emit_bind_parse": ("bind_parse", "ct_EmitBind", True),
        "ct_emit_bind_io_mask": ("bind_io_mask", "ct_EmitBind", True),
        "ct_emit_ntmp": ("ntmp", "ct_EmitCfg", True),
        "ct_emit_set_out": ("set_out", "ct_EmitCfg", True),
        "ct_emit_body_hook": ("body_hook", "ct_EmitCfg", True),
        "ct_emit_clear_builtins": ("clear_builtins", "ct_EmitCfg", True),
        "ct_emit_add_builtin": ("add_builtin", "ct_EmitCfg", True),
        "ct_emit_set_path": ("set_path", "ct_EmitCfg", True),
        "ct_emit_set_user_node_start": ("set_user_node_start", "ct_EmitCfg", True),
        "ct_emit_set_self_trim": ("set_self_trim", "ct_EmitCfg", True),
        "ct_emit_set_user_trim": ("set_user_trim", "ct_EmitCfg", True),
        "ct_emit_set_no_write": ("set_no_write", "ct_EmitCfg", True),
        "ct_emit_no_write": ("no_write", "ct_EmitCfg", True),
        "shell_ctx_init": ("shell_ctx_init", "ct_EmitCfg", True),
        "ct_emit_abi_source": ("abi_source", "ct_EmitRun", True),
        "ct_emit_program": ("program", "ct_EmitRun", True),
        "ct_emit_unit": ("unit", "ct_EmitRun", True),
        "ct_emit_unit_header": ("unit_header", "ct_EmitRun", True),
        "ct_emit_header": ("header", "ct_EmitRun", True),
        "ct_emit_map": ("map", "ct_EmitRun", True),
        "ct_emit_model": ("model", "ct_EmitRun", True),
        "ct_emit_last_error": ("last_error", "ct_EmitRun", True),
        "ct_emit_error_line": ("error_line", "ct_EmitRun", True),
        "ct_emit_error_col": ("error_col", "ct_EmitRun", True),
    },
    "EmitterQuery": {
        "sb_life_needs_handle_guard": ("needs_handle_guard", "ct_EmitQueryNs", True),
        "impl_writes": ("writes", "ct_EmitQueryNs", True),
        "impl_exists_anywhere": ("exists_anywhere", "ct_EmitQueryNs", True),
        "default_missing_field_text": ("missing_field_text", "ct_EmitQueryNs", True),
        "map_param_index": ("param_index", "ct_EmitQueryNs", True),
        "trait_qual_name": ("qual_name", "ct_EmitQueryNs", True),
        "inst_is_builtin_Box": ("is_builtin_Box", "ct_EmitQueryNs", True),
        "emit_impl_score": ("impl_score", "ct_EmitQueryNs", True),
        "type_needs_layout": ("needs_layout", "ct_EmitQueryNs", True),
        "type_inst_index": ("inst_index", "ct_EmitQueryNs", True),
        "materializable_ctype": ("materializable", "ct_EmitQueryNs", True),
    },
    "EmitterText": {
        "dims_depth": ("dims", "ct_EmitTextNs", True),
        "hoist_ctype": ("hoist", "ct_EmitTextNs", True),
        "sb_prefix": ("prefix", "ct_EmitTextNs", True),
        "sb_text_has_word": ("has_word", "ct_EmitTextNs", True),
        "sb_text_place_p": ("is_place", "ct_EmitTextNs", True),
        "sb_view_ret": ("view_ret", "ct_EmitTextNs", True),
        "unit_has_adt": ("has_adt", "ct_EmitTextNs", True),
        "init_has_elem_groups": ("has_elem_groups", "ct_EmitTextNs", True),
        "elem_ret_ctype": ("ret_ctype", "ct_EmitTextNs", True),
    },
    "EmitHeader": {
        "abi_param_row": ("param_row", "ct_EmitHeaderNs", True),
        "abi_write_param": ("write_param", "ct_EmitHeaderNs", True),
        "abi_write_sig": ("write_sig", "ct_EmitHeaderNs", True),
        "abi_fwd_add": ("fwd_add", "ct_EmitHeaderNs", True),
        "abi_obj_name": ("obj_name", "ct_EmitHeaderNs", True),
        "abi_sig_same": ("sig_same", "ct_EmitHeaderNs", True),
        "abi_build_groups": ("build_groups", "ct_EmitHeaderNs", True),
    },
    "EmitterMapText": {"EmitterMapText"},
    "EntryWriter": {
        "ee_iface_type_text": ("iface_type_text", "ct_EntryText", True),
        "ee_type_has_array_init": ("type_has_array_init", "ct_EntryText", True),
        "ct_base_type_text": ("base_type_text", "ct_EntryText", True),
        "ct_norm_type_text": ("norm_type_text", "ct_EntryText", True),
        "ct_layout_base": ("layout_base", "ct_EntryText", True),
        "ct_spell_container_release": ("spell_container_release", "ct_EntryText", True),
        "ee_map_count": ("map_count", "ct_EntryMap", True),
        "ee_map_at": ("map_at", "ct_EntryMap", True),
        "ee_call_count": ("call_count", "ct_EntryMap", True),
        "ee_call_at": ("call_at", "ct_EntryMap", True),
        "ee_elem_foreign": ("elem_foreign", "ct_EntryMap", True),
        "ee_io_header_for": ("io_header_for", "ct_EntryMap", True),
        "ee_map_row_live": ("map_row_live", "ct_EntryMap", True),
        "ct_shell_inc": ("shell_inc", "ct_EntryMap", True),
        "ct_map_plan_add": ("map_plan_add", "ct_EntryMap", True),
    },
    "EmitBoundary": {
        "emit_boundary_bind": ("bind", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_units": ("bind_units", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_io_mask": ("bind_io_mask", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_path": ("set_path", "ct_EmitBoundaryCfg", True),
        "emit_boundary_clear_builtins": ("clear_builtins", "ct_EmitBoundaryCfg", True),
        "emit_boundary_add_builtin": ("add_builtin", "ct_EmitBoundaryCfg", True),
        "emit_boundary_no_write": ("no_write", "ct_EmitBoundaryCfg", True),
        "emit_boundary_ntmp": ("ntmp", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_user_trim": ("set_user_trim", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_lir_body_hook": ("set_lir_body_hook", "ct_EmitBoundaryCfg", True),
        "emit_boundary_plan_reset": ("plan_reset", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_program": ("plan_program", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_abi": ("plan_abi", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_map": ("plan_map", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_model": ("plan_model", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_needs_layer": ("unit_needs_layer", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_dead_builtin": ("unit_dead_builtin", "ct_EmitBoundaryPlan", True),
        "emit_boundary_inst_layout_owner": ("inst_layout_owner", "ct_EmitBoundaryPlan", True),
        "emit_boundary_abi_source": ("abi_source", "ct_EmitBoundaryPlan", True),
        "emit_boundary_program": ("program", "ct_EmitBoundaryRun", True),
        "emit_boundary_header": ("header", "ct_EmitBoundaryRun", True),
        "emit_boundary_map": ("map", "ct_EmitBoundaryRun", True),
        "emit_boundary_model": ("model", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit": ("unit", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit_header": ("unit_header", "ct_EmitBoundaryRun", True),
        "emit_boundary_last_error": ("last_error", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_line": ("error_line", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_col": ("error_col", "ct_EmitBoundaryRun", True),
    },
    "Emitter": {
        "ct_emit_bind": ("bind", "ct_EmitBind", True),
        "ct_emit_bind_tables": ("bind_tables", "ct_EmitBind", True),
        "ct_emit_bind_units": ("bind_units", "ct_EmitBind", True),
        "ct_emit_bind_flags": ("bind_flags", "ct_EmitBind", True),
        "ct_emit_bind_layout": ("bind_layout", "ct_EmitBind", True),
        "ct_emit_bind_parse": ("bind_parse", "ct_EmitBind", True),
        "ct_emit_bind_io_mask": ("bind_io_mask", "ct_EmitBind", True),
        "ct_emit_ntmp": ("ntmp", "ct_EmitCfg", True),
        "ct_emit_set_out": ("set_out", "ct_EmitCfg", True),
        "ct_emit_body_hook": ("body_hook", "ct_EmitCfg", True),
        "ct_emit_clear_builtins": ("clear_builtins", "ct_EmitCfg", True),
        "ct_emit_add_builtin": ("add_builtin", "ct_EmitCfg", True),
        "ct_emit_set_path": ("set_path", "ct_EmitCfg", True),
        "ct_emit_set_user_node_start": ("set_user_node_start", "ct_EmitCfg", True),
        "ct_emit_set_self_trim": ("set_self_trim", "ct_EmitCfg", True),
        "ct_emit_set_user_trim": ("set_user_trim", "ct_EmitCfg", True),
        "ct_emit_set_no_write": ("set_no_write", "ct_EmitCfg", True),
        "ct_emit_no_write": ("no_write", "ct_EmitCfg", True),
        "shell_ctx_init": ("shell_ctx_init", "ct_EmitCfg", True),
        "ct_emit_abi_source": ("abi_source", "ct_EmitRun", True),
        "ct_emit_program": ("program", "ct_EmitRun", True),
        "ct_emit_unit": ("unit", "ct_EmitRun", True),
        "ct_emit_unit_header": ("unit_header", "ct_EmitRun", True),
        "ct_emit_header": ("header", "ct_EmitRun", True),
        "ct_emit_map": ("map", "ct_EmitRun", True),
        "ct_emit_model": ("model", "ct_EmitRun", True),
        "ct_emit_last_error": ("last_error", "ct_EmitRun", True),
        "ct_emit_error_line": ("error_line", "ct_EmitRun", True),
        "ct_emit_error_col": ("error_col", "ct_EmitRun", True),
    },
    "EmitterQuery": {
        "sb_life_needs_handle_guard": ("needs_handle_guard", "ct_EmitQueryNs", True),
        "impl_writes": ("writes", "ct_EmitQueryNs", True),
        "impl_exists_anywhere": ("exists_anywhere", "ct_EmitQueryNs", True),
        "default_missing_field_text": ("missing_field_text", "ct_EmitQueryNs", True),
        "map_param_index": ("param_index", "ct_EmitQueryNs", True),
        "trait_qual_name": ("qual_name", "ct_EmitQueryNs", True),
        "inst_is_builtin_Box": ("is_builtin_Box", "ct_EmitQueryNs", True),
        "emit_impl_score": ("impl_score", "ct_EmitQueryNs", True),
        "type_needs_layout": ("needs_layout", "ct_EmitQueryNs", True),
        "type_inst_index": ("inst_index", "ct_EmitQueryNs", True),
        "materializable_ctype": ("materializable", "ct_EmitQueryNs", True),
    },
    "EmitterText": {
        "dims_depth": ("dims", "ct_EmitTextNs", True),
        "hoist_ctype": ("hoist", "ct_EmitTextNs", True),
        "sb_prefix": ("prefix", "ct_EmitTextNs", True),
        "sb_text_has_word": ("has_word", "ct_EmitTextNs", True),
        "sb_text_place_p": ("is_place", "ct_EmitTextNs", True),
        "sb_view_ret": ("view_ret", "ct_EmitTextNs", True),
        "unit_has_adt": ("has_adt", "ct_EmitTextNs", True),
        "init_has_elem_groups": ("has_elem_groups", "ct_EmitTextNs", True),
        "elem_ret_ctype": ("ret_ctype", "ct_EmitTextNs", True),
    },
    "EmitHeader": {"EmitHeader", "Emitter"},
    "EntryWriter": {
        "ee_iface_type_text": ("iface_type_text", "ct_EntryText", True),
        "ee_type_has_array_init": ("type_has_array_init", "ct_EntryText", True),
        "ct_base_type_text": ("base_type_text", "ct_EntryText", True),
        "ct_norm_type_text": ("norm_type_text", "ct_EntryText", True),
        "ct_layout_base": ("layout_base", "ct_EntryText", True),
        "ct_spell_container_release": ("spell_container_release", "ct_EntryText", True),
        "ee_map_count": ("map_count", "ct_EntryMap", True),
        "ee_map_at": ("map_at", "ct_EntryMap", True),
        "ee_call_count": ("call_count", "ct_EntryMap", True),
        "ee_call_at": ("call_at", "ct_EntryMap", True),
        "ee_elem_foreign": ("elem_foreign", "ct_EntryMap", True),
        "ee_io_header_for": ("io_header_for", "ct_EntryMap", True),
        "ee_map_row_live": ("map_row_live", "ct_EntryMap", True),
        "ct_shell_inc": ("shell_inc", "ct_EntryMap", True),
        "ct_map_plan_add": ("map_plan_add", "ct_EntryMap", True),
    },
    "EmitBoundary": {
        "emit_boundary_bind": ("bind", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_units": ("bind_units", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_io_mask": ("bind_io_mask", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_path": ("set_path", "ct_EmitBoundaryCfg", True),
        "emit_boundary_clear_builtins": ("clear_builtins", "ct_EmitBoundaryCfg", True),
        "emit_boundary_add_builtin": ("add_builtin", "ct_EmitBoundaryCfg", True),
        "emit_boundary_no_write": ("no_write", "ct_EmitBoundaryCfg", True),
        "emit_boundary_ntmp": ("ntmp", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_user_trim": ("set_user_trim", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_lir_body_hook": ("set_lir_body_hook", "ct_EmitBoundaryCfg", True),
        "emit_boundary_plan_reset": ("plan_reset", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_program": ("plan_program", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_abi": ("plan_abi", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_map": ("plan_map", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_model": ("plan_model", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_needs_layer": ("unit_needs_layer", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_dead_builtin": ("unit_dead_builtin", "ct_EmitBoundaryPlan", True),
        "emit_boundary_inst_layout_owner": ("inst_layout_owner", "ct_EmitBoundaryPlan", True),
        "emit_boundary_abi_source": ("abi_source", "ct_EmitBoundaryPlan", True),
        "emit_boundary_program": ("program", "ct_EmitBoundaryRun", True),
        "emit_boundary_header": ("header", "ct_EmitBoundaryRun", True),
        "emit_boundary_map": ("map", "ct_EmitBoundaryRun", True),
        "emit_boundary_model": ("model", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit": ("unit", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit_header": ("unit_header", "ct_EmitBoundaryRun", True),
        "emit_boundary_last_error": ("last_error", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_line": ("error_line", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_col": ("error_col", "ct_EmitBoundaryRun", True),
    },
    "Emitter": {
        "ct_emit_bind": ("bind", "ct_EmitBind", True),
        "ct_emit_bind_tables": ("bind_tables", "ct_EmitBind", True),
        "ct_emit_bind_units": ("bind_units", "ct_EmitBind", True),
        "ct_emit_bind_flags": ("bind_flags", "ct_EmitBind", True),
        "ct_emit_bind_layout": ("bind_layout", "ct_EmitBind", True),
        "ct_emit_bind_parse": ("bind_parse", "ct_EmitBind", True),
        "ct_emit_bind_io_mask": ("bind_io_mask", "ct_EmitBind", True),
        "ct_emit_ntmp": ("ntmp", "ct_EmitCfg", True),
        "ct_emit_set_out": ("set_out", "ct_EmitCfg", True),
        "ct_emit_body_hook": ("body_hook", "ct_EmitCfg", True),
        "ct_emit_clear_builtins": ("clear_builtins", "ct_EmitCfg", True),
        "ct_emit_add_builtin": ("add_builtin", "ct_EmitCfg", True),
        "ct_emit_set_path": ("set_path", "ct_EmitCfg", True),
        "ct_emit_set_user_node_start": ("set_user_node_start", "ct_EmitCfg", True),
        "ct_emit_set_self_trim": ("set_self_trim", "ct_EmitCfg", True),
        "ct_emit_set_user_trim": ("set_user_trim", "ct_EmitCfg", True),
        "ct_emit_set_no_write": ("set_no_write", "ct_EmitCfg", True),
        "ct_emit_no_write": ("no_write", "ct_EmitCfg", True),
        "shell_ctx_init": ("shell_ctx_init", "ct_EmitCfg", True),
        "ct_emit_abi_source": ("abi_source", "ct_EmitRun", True),
        "ct_emit_program": ("program", "ct_EmitRun", True),
        "ct_emit_unit": ("unit", "ct_EmitRun", True),
        "ct_emit_unit_header": ("unit_header", "ct_EmitRun", True),
        "ct_emit_header": ("header", "ct_EmitRun", True),
        "ct_emit_map": ("map", "ct_EmitRun", True),
        "ct_emit_model": ("model", "ct_EmitRun", True),
        "ct_emit_last_error": ("last_error", "ct_EmitRun", True),
        "ct_emit_error_line": ("error_line", "ct_EmitRun", True),
        "ct_emit_error_col": ("error_col", "ct_EmitRun", True),
    },
    "EmitterQuery": {
        "sb_life_needs_handle_guard": ("needs_handle_guard", "ct_EmitQueryNs", True),
        "impl_writes": ("writes", "ct_EmitQueryNs", True),
        "impl_exists_anywhere": ("exists_anywhere", "ct_EmitQueryNs", True),
        "default_missing_field_text": ("missing_field_text", "ct_EmitQueryNs", True),
        "map_param_index": ("param_index", "ct_EmitQueryNs", True),
        "trait_qual_name": ("qual_name", "ct_EmitQueryNs", True),
        "inst_is_builtin_Box": ("is_builtin_Box", "ct_EmitQueryNs", True),
        "emit_impl_score": ("impl_score", "ct_EmitQueryNs", True),
        "type_needs_layout": ("needs_layout", "ct_EmitQueryNs", True),
        "type_inst_index": ("inst_index", "ct_EmitQueryNs", True),
        "materializable_ctype": ("materializable", "ct_EmitQueryNs", True),
    },
    "EmitterText": {"EmitterText"},
    "EntryWriter": {
        "ee_iface_type_text": ("iface_type_text", "ct_EntryText", True),
        "ee_type_has_array_init": ("type_has_array_init", "ct_EntryText", True),
        "ct_base_type_text": ("base_type_text", "ct_EntryText", True),
        "ct_norm_type_text": ("norm_type_text", "ct_EntryText", True),
        "ct_layout_base": ("layout_base", "ct_EntryText", True),
        "ct_spell_container_release": ("spell_container_release", "ct_EntryText", True),
        "ee_map_count": ("map_count", "ct_EntryMap", True),
        "ee_map_at": ("map_at", "ct_EntryMap", True),
        "ee_call_count": ("call_count", "ct_EntryMap", True),
        "ee_call_at": ("call_at", "ct_EntryMap", True),
        "ee_elem_foreign": ("elem_foreign", "ct_EntryMap", True),
        "ee_io_header_for": ("io_header_for", "ct_EntryMap", True),
        "ee_map_row_live": ("map_row_live", "ct_EntryMap", True),
        "ct_shell_inc": ("shell_inc", "ct_EntryMap", True),
        "ct_map_plan_add": ("map_plan_add", "ct_EntryMap", True),
    },
    "EmitBoundary": {
        "emit_boundary_bind": ("bind", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_units": ("bind_units", "ct_EmitBoundaryCfg", True),
        "emit_boundary_bind_io_mask": ("bind_io_mask", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_path": ("set_path", "ct_EmitBoundaryCfg", True),
        "emit_boundary_clear_builtins": ("clear_builtins", "ct_EmitBoundaryCfg", True),
        "emit_boundary_add_builtin": ("add_builtin", "ct_EmitBoundaryCfg", True),
        "emit_boundary_no_write": ("no_write", "ct_EmitBoundaryCfg", True),
        "emit_boundary_ntmp": ("ntmp", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_user_trim": ("set_user_trim", "ct_EmitBoundaryCfg", True),
        "emit_boundary_set_lir_body_hook": ("set_lir_body_hook", "ct_EmitBoundaryCfg", True),
        "emit_boundary_plan_reset": ("plan_reset", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_program": ("plan_program", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_abi": ("plan_abi", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_map": ("plan_map", "ct_EmitBoundaryPlan", True),
        "emit_boundary_plan_model": ("plan_model", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_needs_layer": ("unit_needs_layer", "ct_EmitBoundaryPlan", True),
        "emit_boundary_unit_dead_builtin": ("unit_dead_builtin", "ct_EmitBoundaryPlan", True),
        "emit_boundary_inst_layout_owner": ("inst_layout_owner", "ct_EmitBoundaryPlan", True),
        "emit_boundary_abi_source": ("abi_source", "ct_EmitBoundaryPlan", True),
        "emit_boundary_program": ("program", "ct_EmitBoundaryRun", True),
        "emit_boundary_header": ("header", "ct_EmitBoundaryRun", True),
        "emit_boundary_map": ("map", "ct_EmitBoundaryRun", True),
        "emit_boundary_model": ("model", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit": ("unit", "ct_EmitBoundaryRun", True),
        "emit_boundary_unit_header": ("unit_header", "ct_EmitBoundaryRun", True),
        "emit_boundary_last_error": ("last_error", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_line": ("error_line", "ct_EmitBoundaryRun", True),
        "emit_boundary_error_col": ("error_col", "ct_EmitBoundaryRun", True),
    },
    "Emitter": {
        "ct_emit_bind": ("bind", "ct_EmitBind", True),
        "ct_emit_bind_tables": ("bind_tables", "ct_EmitBind", True),
        "ct_emit_bind_units": ("bind_units", "ct_EmitBind", True),
        "ct_emit_bind_flags": ("bind_flags", "ct_EmitBind", True),
        "ct_emit_bind_layout": ("bind_layout", "ct_EmitBind", True),
        "ct_emit_bind_parse": ("bind_parse", "ct_EmitBind", True),
        "ct_emit_bind_io_mask": ("bind_io_mask", "ct_EmitBind", True),
        "ct_emit_ntmp": ("ntmp", "ct_EmitCfg", True),
        "ct_emit_set_out": ("set_out", "ct_EmitCfg", True),
        "ct_emit_body_hook": ("body_hook", "ct_EmitCfg", True),
        "ct_emit_clear_builtins": ("clear_builtins", "ct_EmitCfg", True),
        "ct_emit_add_builtin": ("add_builtin", "ct_EmitCfg", True),
        "ct_emit_set_path": ("set_path", "ct_EmitCfg", True),
        "ct_emit_set_user_node_start": ("set_user_node_start", "ct_EmitCfg", True),
        "ct_emit_set_self_trim": ("set_self_trim", "ct_EmitCfg", True),
        "ct_emit_set_user_trim": ("set_user_trim", "ct_EmitCfg", True),
        "ct_emit_set_no_write": ("set_no_write", "ct_EmitCfg", True),
        "ct_emit_no_write": ("no_write", "ct_EmitCfg", True),
        "shell_ctx_init": ("shell_ctx_init", "ct_EmitCfg", True),
        "ct_emit_abi_source": ("abi_source", "ct_EmitRun", True),
        "ct_emit_program": ("program", "ct_EmitRun", True),
        "ct_emit_unit": ("unit", "ct_EmitRun", True),
        "ct_emit_unit_header": ("unit_header", "ct_EmitRun", True),
        "ct_emit_header": ("header", "ct_EmitRun", True),
        "ct_emit_map": ("map", "ct_EmitRun", True),
        "ct_emit_model": ("model", "ct_EmitRun", True),
        "ct_emit_last_error": ("last_error", "ct_EmitRun", True),
        "ct_emit_error_line": ("error_line", "ct_EmitRun", True),
        "ct_emit_error_col": ("error_col", "ct_EmitRun", True),
    },
    "EmitterQuery": {"EmitterQuery"},
    "EntryWriter": {"EntryWriter"},
    "EmitBoundary": {"EmitBoundary"},
    "Emitter": {"Emitter"},
    "LirPrint": {"LirPrint", "LirPrinter", "ct_LirCond", "ct_LirExpr",
                 "ct_LirExprLeaf", "ct_LirStmt", "ct_LirStmtArm"},
}


def header_of(src, fn):
    lines = src.splitlines()
    return " ".join(lines[fn["hdr_line"] - 1:fn["line"] - 1]).strip()


def main():
    errors = []
    scanned = {u["path"]: u for u in inv.scan(ROOT)}
    tsv = open(os.path.join(ROOT, "selfhost", "types.tsv"),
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
        by_name = {f["name"]: f for f in fns}
        want = UNITS[unit]
        allowed = {m for (m, _o, _s) in want.values()} | PREEXISTING.get(unit, set())
        for free, (method, owner, is_static) in sorted(want.items()):
            f = by_name.get(method)
            if f is None:
                errors.append("%s: '%s' (from '%s') is missing"
                              % (rel, method, free))
                continue
            if f["kind"] != "method":
                errors.append("%s: '%s' is not a method/static"
                              % (rel, method))
                continue
            if (f.get("owner") or "") != owner:
                errors.append("%s: '%s' owner is %r, expected %r"
                              % (rel, method, f.get("owner"), owner))
                continue
            if bool(re.search(r"\bstatic\b", header_of(src, f))) != is_static:
                errors.append("%s: '%s' static is %r, expected %r"
                              % (rel, method, not is_static, is_static))
        for f in fns:
            if f["kind"] != "method":
                continue
            if (f["name"] not in allowed
                    and (f.get("owner") or "") not in PREEXISTING.get(unit, set())):
                errors.append("%s:%d: '%s' has an unexpected owner %r"
                              % (rel, f["line"], f["name"],
                                 f.get("owner") or ""))
        counts = {}
        for f in fns:
            if f["kind"] == "method" and (f.get("owner") or "").startswith("ct_"):
                counts[f["owner"]] = counts.get(f["owner"], 0) + 1
        for owner in sorted({o for (_m, o, _s) in want.values()
                             if o.startswith("ct_")}):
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
        if legacy > 608:
            errors.append("legacy free functions is %d, above the O7.5 "
                          "exit 608" % legacy)
    for e in errors:
        print("check_o75_emit: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o75_emit: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o75_emit: ok (%d landed unit(s); O7.5 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
