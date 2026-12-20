#!/usr/bin/env python3
"""check_o74_tir.py - REF-3c O7.4 module/TIR free-function closeout (unit shapes).

O7.4 converts the five remaining `tir/`+`lir/` units' untagged free
functions.  The batch keeps `LModule`/`TModule` as `row` types (D-067 B3):
their instance accessors move to `ct_` companion namespaces, only the
singleton entries stay on the type (`TModule::get`, `LModule::get`/`plan`/
`reset`).  `TGraph`/`Verifier` get a thin method face (row + methods is the
only-down type-cap baseline entry, B1-2); `TBuilder` is already at its pinned
14 methods, so its five entries land on the `ct_TirEntry` companion.

This fixture is the red-first shape check for the batch.  `LANDED` names the
units already converted; every landed unit must have 0 free functions (no
`pure`/`callback` leftovers in this batch), and each expected function must
be a method on the documented owner, static or instance as recorded.  When
the last unit lands the global baseline is checked too (874 -> 758).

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

LANDED = ['TModule', 'LModule', 'TGraph', 'Verifier', 'TBuilder']

# unit -> {function: (owner, static?)}
UNITS = {
    "TModule": {
        "get": ("TModule", True),
        "tir_reserve": ("ct_TmodTypes", True),
        "tir_free_param": ("ct_TmodTypes", True),
        "tir_type_kind": ("ct_TmodTypes", True),
        "tir_type_intern": ("ct_TmodTypes", True),
        "tmod_type": ("ct_TmodTypes", True),
        "tmod_type_void": ("ct_TmodTypes", True),
        "tmod_cspell": ("ct_TmodTypes", True),
        "tmod_has_free_param": ("ct_TmodTypes", True),
        "tmod_spelling_free": ("ct_TmodTypes", True),
        "tmod_stats": ("ct_TmodLinks", True),
        "tmod_files": ("ct_TmodLinks", True),
        "tmod_pools": ("ct_TmodLinks", True),
        "tmod_body": ("ct_TmodLinks", True),
        "tmod_adt": ("ct_TmodLinks", True),
        "tmod_graph": ("ct_TmodLinks", True),
        "tmod_mark": ("ct_TmodLinks", True),
        "tmod_graph_node": ("ct_TmodLinks", True),
        "tmod_graph_edge": ("ct_TmodLinks", True),
        "tmod_report": ("ct_TmodLinks", True),
        "tmod_file": ("ct_TmodStore", True),
        "tmod_new_unit": ("ct_TmodStore", True),
        "tmod_unit_add_import": ("ct_TmodStore", True),
        "tmod_unit_add_decl": ("ct_TmodStore", True),
        "tmod_new_decl": ("ct_TmodStore", True),
        "tmod_decl_add_param": ("ct_TmodStore", True),
        "tmod_decl_add_trait": ("ct_TmodStore", True),
        "tmod_new_expr": ("ct_TmodBody", True),
        "tmod_expr_add_kid": ("ct_TmodBody", True),
        "tmod_new_stmt": ("ct_TmodBody", True),
        "tmod_stmt_add_kid": ("ct_TmodBody", True),
        "tmod_new_scope": ("ct_TmodBody", True),
        "tmod_scope_add_var": ("ct_TmodBody", True),
        "tmod_scope_add_cleanup": ("ct_TmodBody", True),
        "tmod_new_inst": ("ct_TmodInsts", True),
        "tmod_inst_add_arg": ("ct_TmodInsts", True),
        "tmod_inst_add_member": ("ct_TmodInsts", True),
        "tmod_new_member": ("ct_TmodInsts", True),
        "tmod_member_count": ("ct_TmodInsts", True),
        "tmod_new_struct": ("ct_TmodAdt", True),
        "tmod_struct_add_use": ("ct_TmodAdt", True),
        "tmod_struct_add_field": ("ct_TmodAdt", True),
        "tmod_find_struct": ("ct_TmodAdt", True),
        "tmod_new_adt": ("ct_TmodAdt", True),
        "tmod_adt_add_variant": ("ct_TmodAdt", True),
        "tmod_adt_add_field": ("ct_TmodAdt", True),
        "tmod_find_adt": ("ct_TmodAdt", True),
        "tmod_add_root": ("ct_TmodAdt", True),
    },
    "LModule": {
        "get": ("LModule", True),
        "plan": ("LModule", True),
        "reset": ("LModule", False),
        "lir_reserve": ("ct_LmodBase", True),
        "lir_type_kind": ("ct_LmodBase", True),
        "lir_add_int": ("ct_LmodBase", True),
        "lir_tmp_prefix": ("ct_LmodBase", True),
        "lmod_report": ("ct_LmodBase", True),
        "lmod_type": ("ct_LmodTypes", True),
        "lmod_cspell": ("ct_LmodTypes", True),
        "lmod_new_expr": ("ct_LmodBody", True),
        "lmod_expr_add_kid": ("ct_LmodBody", True),
        "lmod_new_stmt": ("ct_LmodBody", True),
        "lmod_stmt_add_kid": ("ct_LmodBody", True),
        "lmod_stmt_add_cleanup": ("ct_LmodBody", True),
        "lmod_new_block": ("ct_LmodBody", True),
        "lmod_block_add_stmt": ("ct_LmodBody", True),
        "lmod_block_add_cleanup": ("ct_LmodBody", True),
        "lmod_block_add_tail": ("ct_LmodBody", True),
        "lmod_new_scope": ("ct_LmodBody", True),
        "lmod_scope_add_cleanup": ("ct_LmodBody", True),
        "lmod_add_decl": ("ct_LmodBody", True),
        "lmod_new_func": ("ct_LmodFunc", True),
        "lmod_func_add_param": ("ct_LmodFunc", True),
        "lmod_func_add_block": ("ct_LmodFunc", True),
        "lmod_new_temp": ("ct_LmodFunc", True),
        "lmod_temp_name": ("ct_LmodFunc", True),
        "lmod_temp_num": ("ct_LmodFunc", True),
        "lmod_new_rawc": ("ct_LmodFunc", True),
        "lmod_add_header": ("ct_LmodFunc", True),
        "lmod_map_plan_reset": ("ct_LmodPlanRows", True),
        "lmod_map_plan_add": ("ct_LmodPlanRows", True),
        "lmod_map_plan_count": ("ct_LmodPlanRows", True),
        "lmod_map_plan_row": ("ct_LmodPlanRows", True),
        "lmod_spell_reset": ("ct_LmodPlanRows", True),
        "lmod_spell_add": ("ct_LmodPlanRows", True),
        "lmod_spell_count": ("ct_LmodPlanRows", True),
        "lmod_spell_row": ("ct_LmodPlanRows", True),
        "lmod_row": ("ct_LmodPlanRows", True),
    },
    "TGraph": {
        "reset": ("TGraph", False),
        "dispose": ("TGraph", False),
        "node": ("TGraph", False),
        "edge": ("TGraph", False),
        "has_cycle": ("TGraph", False),
        "builtin_live": ("TGraph", True),
        "tg_reserve": ("ct_TgNs", True),
        "tg_dfs": ("ct_TgNs", True),
        "tg_word": ("ct_TgNs", True),
        "tg_layers_init": ("ct_TgNs", True),
        "tg_slot_type": ("ct_TgNs", True),
        "tg_slot_fn": ("ct_TgNs", True),
        "tg_scan_node": ("ct_TgNs", True),
        "tg_layer_needs": ("ct_TgNs", True),
        "tg_instances": ("ct_TgNs", True),
        "tg_reach": ("ct_TgNs", True),
    },
    "Verifier": {
        "set_quiet": ("Verifier", True),
        "error_count": ("Verifier", True),
        "fail": ("Verifier", False),
        "decl_kind": ("Verifier", False),
        "check_types": ("Verifier", False),
        "check_value_class": ("Verifier", False),
        "check_targets": ("Verifier", False),
        "check_instances": ("Verifier", False),
        "run": ("Verifier", True),
    },
    "TBuilder": {
        "ct_tir_shadow_on": ("ct_TirEntry", True),
        "ct_tir_build_program": ("ct_TirEntry", True),
        "ct_tir_shadow_program": ("ct_TirEntry", True),
        "ct_tir_build_unit": ("ct_TirEntry", True),
        "ct_tir_shadow_unit": ("ct_TirEntry", True),
    },
}
UNITS_PATH = {
    "TModule": "tir/TModule.type.ct",
    "TGraph": "tir/TGraph.h.ct",
    "Verifier": "tir/Verifier.type.ct",
    "TBuilder": "tir/TBuilder.type.ct",
    "LModule": "lir/LModule.type.ct",
}
ALL = ["TModule", "LModule", "TGraph", "Verifier", "TBuilder"]
# Owners that predate this batch and are allowed to keep methods in the unit.
PREEXISTING = {
    "LModule": {"LModulePlan"},
    # TBuilder's own companion split (TbState/TypeBuilder/ExprBuilder/
    # StmtBuilder/BlockBuilder) predates REF-3c and is pinned by the type-cap
    # baseline, so only the new ct_TirEntry is judged by this batch.
    "TBuilder": {"TBuilder", "ct_TbState", "ct_TypeBuilder",
                 "ct_ExprBuilder", "ct_StmtBuilder", "ct_BlockBuilder"},
}
COMPANIONS = {u: sorted({o for (o, _s) in UNITS[u].values()
                         if o.startswith("ct_")}) for u in ALL}


def header_of(src, fn):
    lines = src.splitlines()
    return " ".join(lines[fn["hdr_line"] - 1:fn["line"] - 1]).strip()


def main():
    errors = []
    scanned = {u["path"]: u for u in inv.scan(ROOT)}
    tsv = open(os.path.join(ROOT, "selfhost", "types.tsv"),
               encoding="utf-8").read()
    for unit in LANDED:
        rel = "selfhost/ct-ast/" + UNITS_PATH[unit]
        u = scanned.get(rel)
        if u is None:
            errors.append("%s: unit is missing" % rel)
            continue
        src = open(os.path.join(ROOT, rel), encoding="utf-8").read()
        fns = u["functions"]
        for f in fns:
            if f["kind"] == "free":
                errors.append("%s:%d: '%s' is still a free function"
                              % (rel, f["line"], f["name"]))
        if "ct-free:" in src:
            errors.append("%s: a ct-free tag is still present" % rel)
        by_name = {f["name"]: f for f in fns}
        want = UNITS[unit]
        allowed = set(want)
        for owner in PREEXISTING.get(unit, set()):
            for f in fns:
                if f["kind"] == "method" and f.get("owner") == owner:
                    allowed.add(f["name"])
        for name, (owner, is_static) in sorted(want.items()):
            f = by_name.get(name)
            if f is None:
                errors.append("%s: '%s' is missing" % (rel, name))
                continue
            if f["kind"] != "method":
                errors.append("%s: '%s' is not a method/static"
                              % (rel, name))
                continue
            if (f.get("owner") or "") != owner:
                errors.append("%s: '%s' owner is %r, expected %r"
                              % (rel, name, f.get("owner"), owner))
                continue
            if bool(re.search(r"\bstatic\b", header_of(src, f))) != is_static:
                errors.append("%s: '%s' static is %r, expected %r"
                              % (rel, name,
                                 not is_static, is_static))
        for f in fns:
            if f["kind"] != "method":
                continue
            if f["name"] not in allowed:
                errors.append("%s:%d: '%s' has an unexpected owner %r"
                              % (rel, f["line"], f["name"],
                                 f.get("owner") or ""))
        counts = {}
        for f in fns:
            if f["kind"] == "method" and (f.get("owner") or "").startswith("ct_"):
                counts[f["owner"]] = counts.get(f["owner"], 0) + 1
        for owner in COMPANIONS[unit]:
            n = counts.get(owner, 0)
            if n > 12:
                errors.append("%s: companion %s has %d methods (>12)"
                              % (rel, owner, n))
        for owner in COMPANIONS[unit]:
            if owner not in counts:
                errors.append("%s: companion %s carries no method"
                              % (rel, owner))
    if "TBuilder" in LANDED:
        u = scanned.get("selfhost/ct-ast/tir/TBuilder.type.ct")
        n = sum(1 for f in u["functions"]
                if f["kind"] == "method" and f.get("owner") == "TBuilder")
        if n != 14:
            errors.append("TBuilder keeps %d methods, pinned baseline is 14" % n)
    for unit in LANDED:
        for owner in COMPANIONS[unit]:
            if ("\t%s\t" % owner) not in tsv:
                errors.append("%s: companion %s is not declared in types.tsv"
                              % (UNITS_PATH[unit], owner))
    if sorted(LANDED) == sorted(ALL):
        free = 0
        tagged = 0
        for rel, u in scanned.items():
            lines = open(os.path.join(ROOT, rel), encoding="utf-8").read().splitlines()
            for f in u["functions"]:
                if f["kind"] != "free":
                    continue
                free += 1
                if labels_for(lines, max(0, f["hdr_line"] - 1)):
                    tagged += 1
        legacy = free - tagged
        # The batch exit is 874 -> 758; later batches (O7.5+) may only shrink
        # the tree further, so assert "at most 758" here (free_fn_check's
        # ratchet owns exact growth).
        if legacy > 758:
            errors.append("legacy free functions is %d, above the O7.4 exit 758"
                          % legacy)
    for e in errors:
        print("check_o74_tir: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o74_tir: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o74_tir: ok (%d landed unit(s); O7.4 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
