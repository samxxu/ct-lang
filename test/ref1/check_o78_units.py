#!/usr/bin/env python3
"""check_o78_units.py - REF-3c O7.8 semantics-rest / program closeout (shapes).

O7.8 closes the remaining semantics units and the program module.  The shape
follows the batch rules:

  * every unit here is a `row` (or a stateless unit shell), so no method is
    added to the row itself: the helpers land on explicit static-only
    namespaces (`ct_<Unit>Ns`) with a `no-state` reason, split so every
    companion stays <=12 methods;
  * the `ct_pkg_*`-style C ABI entries are not in this batch; the units here
    keep no free function at all;
  * cross-unit prototypes are deleted, not kept as free declarations.

`LANDED` grows one unit per red/green pair.  Every landed unit must have no
untagged free function, no baseline row, each new owner must carry the
expected static method and be declared in `types.tsv`, and no other owner may
appear.  When the last unit lands the batch exit (277 -> 190) is checked too.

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

# Units already converted, one per red/green pair (oldest first).
LANDED = ["BuildCtx", "TypeCheck", "BuildApi", "DiagApi", "AbiPlan", "CheckEntry", "TraitSlot", "TypeInitRewrite", "BuildChecks"]

UNIT_PATH = {
    "BuildCtx": "program/BuildCtx.h.ct",
    "TypeCheck": "semantics/TypeCheck.h.ct",
    "TypeInitRewrite": "semantics/TypeInitRewrite.h.ct",
    "AbiPlan": "program/AbiPlan.h.ct",
    "CheckEntry": "semantics/CheckEntry.h.ct",
    "TraitSlot": "semantics/TraitSlot.h.ct",
    "DiagApi": "semantics/DiagApi.h.ct",
    "BuildApi": "program/BuildApi.h.ct",
    "BuildChecks": "semantics/BuildChecks.h.ct",
}

# unit -> {old free function: (new method, owner, static)}
UNITS = {
    "BuildCtx": {
        "build_ctx_bind": ("build_ctx_bind", "ct_BuildCtxNs", True),
    },
    "TypeCheck": {
        "type_key_text": ("type_key_text", "ct_TypeCheckNs", True),
        "tc_new_node": ("tc_new_node", "ct_TypeCheckNs", True),
        "tc_fail": ("tc_fail", "ct_TypeCheckNs", True),
        "tc_last_error": ("tc_last_error", "ct_TypeCheckNs", True),
        "type_get": ("type_get", "ct_TypeCheckNs", True),
    },
    "TypeInitRewrite": {
        "tc_type_has_array_init": ("tc_type_has_array_init", "ct_TypeInitRewriteNs", True),
        "tc_needs_init": ("tc_needs_init", "ct_TypeInitRewriteNs", True),
        "tc_init_item_text": ("tc_init_item_text", "ct_TypeInitRewriteNs", True),
        "tc_rewrite_init_text": ("tc_rewrite_init_text", "ct_TypeInitRewriteNs", True),
        "tc_rewrite_init_names": ("tc_rewrite_init_names", "ct_TypeInitRewriteNs", True),
        "init_text_reserve": ("init_text_reserve", "ct_TypeInitRewriteNs", True),
    },
    "AbiPlan": {
        "abi_plan_reset": ("abi_plan_reset", "ct_AbiPlanNs", True),
        "abi_plan_add": ("abi_plan_add", "ct_AbiPlanNs", True),
        "abi_plan_param": ("abi_plan_param", "ct_AbiPlanNs", True),
        "abi_plan_count": ("abi_plan_count", "ct_AbiPlanNs", True),
        "abi_plan_at": ("abi_plan_at", "ct_AbiPlanNs", True),
        "abi_plan_free": ("abi_plan_free", "ct_AbiPlanNs", True),
    },
    "CheckEntry": {
        "ct_check_entry_bind": ("ct_check_entry_bind", "ct_CheckEntryNs", True),
        "ct_check_entry_set_path": ("ct_check_entry_set_path", "ct_CheckEntryNs", True),
        "ct_check_entry_in_builtin_layer": ("ct_check_entry_in_builtin_layer", "ct_CheckEntryNs", True),
        "ct_check_entry_set_in_builtin_layer": ("ct_check_entry_set_in_builtin_layer", "ct_CheckEntryNs", True),
        "ct_check_entry_iface_type_text": ("ct_check_entry_iface_type_text", "ct_CheckEntryNs", True),
        "ct_check_entry_type_has_array_init": ("ct_check_entry_type_has_array_init", "ct_CheckEntryNs", True),
        "ct_check_entry_type_key_text": ("ct_check_entry_type_key_text", "ct_CheckEntryNs", True),
    },
    "TraitSlot": {
        "ct_trait_slot_set_sym": ("ct_trait_slot_set_sym", "ct_TraitSlotNs", True),
        "ct_overload_count": ("ct_overload_count", "ct_TraitSlotNs", True),
        "ct_overload_pos": ("ct_overload_pos", "ct_TraitSlotNs", True),
        "ct_overload_key_text": ("ct_overload_key_text", "ct_TraitSlotNs", True),
        "trait_slot_dup": ("trait_slot_dup", "ct_TraitSlotNs", True),
        "ct_trait_slot_suffix": ("ct_trait_slot_suffix", "ct_TraitSlotNs", True),
        "ct_trait_slot_text": ("ct_trait_slot_text", "ct_TraitSlotNs", True),
        "ct_trait_impl_slot_text": ("ct_trait_impl_slot_text", "ct_TraitSlotNs", True),
    },
    "DiagApi": {
        "diagapi_sem_error": ("diagapi_sem_error", "ct_DiagWarnNs", True),
        "diagapi_sem_note": ("diagapi_sem_note", "ct_DiagWarnNs", True),
        "diagapi_type_warn": ("diagapi_type_warn", "ct_DiagWarnNs", True),
        "diagapi_cycle_warn": ("diagapi_cycle_warn", "ct_DiagWarnNs", True),
        "diagapi_cycle_limit_warn": ("diagapi_cycle_limit_warn", "ct_DiagWarnNs", True),
        "diagapi_std_shadow_warn": ("diagapi_std_shadow_warn", "ct_DiagWarnNs", True),
        "diagapi_emit": ("diagapi_emit", "ct_DiagApiNs", True),
        "diagapi_nsem": ("diagapi_nsem", "ct_DiagApiNs", True),
        "diagapi_nwarn": ("diagapi_nwarn", "ct_DiagApiNs", True),
        "diagapi_leaks_failed": ("diagapi_leaks_failed", "ct_DiagApiNs", True),
        "diagapi_set_codes": ("diagapi_set_codes", "ct_DiagApiNs", True),
        "diagapi_set_leaks_error": ("diagapi_set_leaks_error", "ct_DiagApiNs", True),
        "diagapi_set_strict": ("diagapi_set_strict", "ct_DiagApiNs", True),
        "diagapi_set_types_level": ("diagapi_set_types_level", "ct_DiagApiNs", True),
    },
    "BuildApi": {
        "prog_fmt": ("prog_fmt", "ct_BuildApiNs", True),
        "prog_dup": ("prog_dup", "ct_BuildApiNs", True),
        "prog_alloc": ("prog_alloc", "ct_BuildApiNs", True),
        "prog_pos": ("prog_pos", "ct_BuildApiNs", True),
        "prog_intern": ("prog_intern", "ct_BuildApiNs", True),
        "prog_intern_len": ("prog_intern_len", "ct_BuildApiNs", True),
        "prog_intern_join": ("prog_intern_join", "ct_BuildApiNs", True),
        "prog_stable_path": ("prog_stable_path", "ct_BuildApiNs", True),
        "prog_text_init": ("prog_text_init", "ct_BuildTextNs", True),
        "prog_text_reset": ("prog_text_reset", "ct_BuildTextNs", True),
        "prog_text_fmt": ("prog_text_fmt", "ct_BuildTextNs", True),
        "prog_text_dup": ("prog_text_dup", "ct_BuildTextNs", True),
        "prog_text_cat": ("prog_text_cat", "ct_BuildTextNs", True),
        "prog_text_quote": ("prog_text_quote", "ct_BuildTextNs", True),
        "prog_text_free": ("prog_text_free", "ct_BuildTextNs", True),
        "prog_text_printf": ("prog_text_printf", "ct_BuildTextNs", True),
    },
    "BuildChecks": {
        "bca_needs_prefix": ("bca_needs_prefix", "ct_BuildChecksAbiNs", True),
        "bca_sym": ("bca_sym", "ct_BuildChecksAbiNs", True),
        "bca_name_boundary": ("bca_name_boundary", "ct_BuildChecksAbiNs", True),
        "bca_type_reason": ("bca_type_reason", "ct_BuildChecksAbiNs", True),
        "bca_method_count": ("bca_method_count", "ct_BuildChecksAbiNs", True),
        "bca_one_method": ("bca_one_method", "ct_BuildChecksAbiNs", True),
        "bca_scan_abi": ("bca_scan_abi", "ct_BuildChecksAbiNs", True),
        "build_checks_tag_forward_ptrs": ("build_checks_tag_forward_ptrs", "ct_BuildChecksAbiNs", True),
        "bc_forward_struct_row": ("bc_forward_struct_row", "ct_BuildChecksAbiNs", True),
        "bc_forward_ptr_tag": ("bc_forward_ptr_tag", "ct_BuildChecksAbiNs", True),
        "build_checks_inst_count": ("build_checks_inst_count", "ct_BuildChecksAbiNs", True),
        "build_checks_layout_owner": ("build_checks_layout_owner", "ct_BuildChecksAbiNs", True),
        "build_checks_layout_owner_set": ("build_checks_layout_owner_set", "ct_BuildChecksNs", True),
        "build_checks_struct_header_form": ("build_checks_struct_header_form", "ct_BuildChecksNs", True),
        "build_checks_inst_header_form": ("build_checks_inst_header_form", "ct_BuildChecksNs", True),
        "build_checks_check_drop_visibility": ("build_checks_check_drop_visibility", "ct_BuildChecksNs", True),
        "build_checks_lib_scan": ("build_checks_lib_scan", "ct_BuildChecksNs", True),
        "build_checks_cycle_check": ("build_checks_cycle_check", "ct_BuildChecksNs", True),
        "build_checks_arena_reset": ("build_checks_arena_reset", "ct_BuildChecksNs", True),
        "bc_is_builtin_unit": ("bc_is_builtin_unit", "ct_BuildChecksNs", True),
        "bc_cycle_file": ("bc_cycle_file", "ct_BuildChecksNs", True),
        "bc_cycle_is_builtin_Box": ("bc_cycle_is_builtin_Box", "ct_BuildChecksNs", True),
        "bc_cycle_Box_target": ("bc_cycle_Box_target", "ct_BuildChecksNs", True),
        "bc_cycle_emit": ("bc_cycle_emit", "ct_BuildChecksNs", True),
    },
}

ALLOWED_FREE = {unit: {} for unit in UNIT_PATH}

PREEXISTING = {unit: set() for unit in UNIT_PATH}
PREEXISTING["CheckEntry"] = {"ct_CheckOpts"}

ALL = ["BuildCtx", "TypeCheck", "TypeInitRewrite", "AbiPlan", "CheckEntry",
       "TraitSlot", "DiagApi", "BuildApi", "BuildChecks"]

TARGET_LEGACY = 190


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
        if legacy != TARGET_LEGACY:
            errors.append("legacy free functions is %d, expected the O7.8 "
                          "exit %d" % (legacy, TARGET_LEGACY))
    for e in errors:
        print("check_o78_units: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o78_units: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o78_units: ok (%d landed unit(s); O7.8 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
