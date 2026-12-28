#!/usr/bin/env python3
"""check_o710_units.py - REF-3c O7.10 build/ast/cli/lex/main closeout (shapes).

O7.10 closes the last 87 free functions outside `pkg`/`semantics`:

  * `build`, `ast`, `cli` and `lex` helpers land on explicit static-only
    namespaces (`ct_<Unit>Ns`), split to stay <=12 methods;
  * `main` stays a free `entry`; its two static helpers move to a private
    (non-`pub`) `ct_MainNs` because `main.ct` is not a `.h.ct` unit;
  * `cli/Driver` keeps its C ABI entries (`ct_driver_bind`/`ct_driver_run`)
    as `ffi` and the LIR body hook as `callback`;
  * `UnitGraph::unitgraph_cache_order` is self-recursive, so it gets a trait
    declaration as forward prototype (B8) plus a static wrapper.

`LANDED` grows one unit per red/green pair.  When the last unit lands the
batch exit (87 -> 0) is checked too.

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

LANDED = ["Lexer", "CcCommand", "UnitGraph", "NodeRef", "StrPool", "CallTemps", "CheckBoundary", "BuiltinLayer", "SourceScan", "ModuleBoundary", "LowerBoundary", "Driver", "Main"]

UNIT_PATH = {
    "Lexer": "lex/Lexer.type.ct",
    "CcCommand": "build/CcCommand.type.ct",
    "UnitGraph": "build/UnitGraph.type.ct",
    "NodeRef": "ast/NodeRef.type.ct",
    "StrPool": "ast/StrPool.type.ct",
    "CallTemps": "ast/CallTemps.type.ct",
    "CheckBoundary": "build/CheckBoundary.type.ct",
    "BuiltinLayer": "build/BuiltinLayer.type.ct",
    "SourceScan": "cli/SourceScan.type.ct",
    "ModuleBoundary": "build/ModuleBoundary.type.ct",
    "LowerBoundary": "build/LowerBoundary.type.ct",
    "Driver": "cli/Driver.h.ct",
    "Main": "main.ct",
}

UNITS = {
    "Lexer": {
        "num_accumulate": ("num_accumulate", "ct_LexerNs", True),
    },
    "CcCommand": {
        "cc_compose": ("cc_compose", "ct_CcCommandNs", True),
    },
    "UnitGraph": {
        "unitgraph_reaches": ("unitgraph_reaches", "ct_UnitGraphNs", True),
        "unitgraph_cache_order": ("unitgraph_cache_order", "ct_UnitGraphNs", True),
    },
    "NodeRef": {
        "noderef_new": ("noderef_new", "ct_NodeRefNs", True),
        "noderef_index": ("noderef_index", "ct_NodeRefNs", True),
        "noderef_kind": ("noderef_kind", "ct_NodeRefNs", True),
    },
    # SH-209 DG-09: the pool is an instance. `get` stays the static accessor
    # on the record; the four builder/reader entries are instance methods on
    # `StrPool` (the old `ct_StrPoolNs` companion is retired with the
    # namespace, so no companion owner is expected).
    "StrPool": {
        "strpool_get": ("get", "StrPool", True),
        "strpool_begin": ("begin", "StrPool", False),
        "strpool_put": ("put", "StrPool", False),
        "strpool_end": ("end", "StrPool", False),
        "strpool_at": ("at", "StrPool", False),
    },
    # SH-209 DG-09: the pool's entries are instance methods on the record, so
    # the companion namespace that used to own them is gone.
    "CallTemps": {
        "calltemps_nargtemp": ("calltemps_nargtemp", "ct_CallTempsNs", True),
        "calltemps_set_nargtemp": ("calltemps_set_nargtemp", "ct_CallTempsNs", True),
        "calltemps_noutconv": ("calltemps_noutconv", "ct_CallTempsNs", True),
        "calltemps_set_noutconv": ("calltemps_set_noutconv", "ct_CallTempsNs", True),
        "calltemps_argtemp_at": ("calltemps_argtemp_at", "ct_CallTempsNs", True),
        "calltemps_outconv_at": ("calltemps_outconv_at", "ct_CallTempsNs", True),
        "calltemps_reset": ("calltemps_reset", "ct_CallTempsNs", True),
    },
    "CheckBoundary": {
        "check_boundary_bind": ("check_boundary_bind", "ct_CheckBoundaryNs", True),
        "check_boundary_reset": ("check_boundary_reset", "ct_CheckBoundaryNs", True),
        "check_boundary_set_path": ("check_boundary_set_path", "ct_CheckBoundaryNs", True),
        "check_boundary_in_builtin_layer": ("check_boundary_in_builtin_layer", "ct_CheckBoundaryNs", True),
        "check_boundary_set_in_builtin_layer": ("check_boundary_set_in_builtin_layer", "ct_CheckBoundaryNs", True),
        "check_boundary_iface_type_text": ("check_boundary_iface_type_text", "ct_CheckBoundaryNs", True),
        "check_boundary_type_has_array_init": ("check_boundary_type_has_array_init", "ct_CheckBoundaryNs", True),
        "check_boundary_type_key_text": ("check_boundary_type_key_text", "ct_CheckBoundaryNs", True),
    },
    "BuiltinLayer": {
        "builtin_layer_slot_count": ("builtin_layer_slot_count", "ct_BuiltinLayerNs", True),
        "builtin_layer_file": ("builtin_layer_file", "ct_BuiltinLayerNs", True),
        "builtin_layer_is_box": ("builtin_layer_is_box", "ct_BuiltinLayerNs", True),
        "builtin_layer_init": ("builtin_layer_init", "ct_BuiltinLayerNs", True),
        "builtin_layer_add": ("builtin_layer_add", "ct_BuiltinLayerNs", True),
        "builtin_layer_count": ("builtin_layer_count", "ct_BuiltinLayerNs", True),
        "builtin_layer_unit": ("builtin_layer_unit", "ct_BuiltinLayerNs", True),
        "builtin_layer_slot": ("builtin_layer_slot", "ct_BuiltinLayerNs", True),
        "builtin_layer_live": ("builtin_layer_live", "ct_BuiltinLayerNs", True),
        "builtin_layer_set_live": ("builtin_layer_set_live", "ct_BuiltinLayerNs", True),
        "builtin_layer_units": ("builtin_layer_units", "ct_BuiltinLayerNs", True),
        "builtin_layer_lives": ("builtin_layer_lives", "ct_BuiltinLayerNs", True),
    },
    "SourceScan": {
        "file_has_import": ("file_has_import", "ct_SourceScanNs", True),
        "src_has_word": ("src_has_word", "ct_SourceScanNs", True),
        "src_has_prefix": ("src_has_prefix", "ct_SourceScanNs", True),
        "src_id0": ("src_id0", "ct_SourceScanNs", True),
        "src_idc": ("src_idc", "ct_SourceScanNs", True),
        "src_skip_ws_com": ("src_skip_ws_com", "ct_SourceScanNs", True),
        "src_recv_after": ("src_recv_after", "ct_SourceScanNs", True),
        "src_has_str_recv": ("src_has_str_recv", "ct_SourceScanNs", True),
        "src_has_new_expr": ("src_has_new_expr", "ct_SourceScanNs", True),
        "src_has_Box_type": ("src_has_Box_type", "ct_SourceScanNs", True),
        "src_declares_Box": ("src_declares_Box", "ct_SourceScanNs", True),
        "layer_wanted": ("layer_wanted", "ct_SourceScanNs", True),
    },
    "ModuleBoundary": {
        "c_manifest_boundary": ("c_manifest_boundary", "ct_ModuleBoundaryNs", True),
        "ct_append_flags": ("ct_append_flags", "ct_ModuleBoundaryNs", True),
        "ct_cmd_raw": ("ct_cmd_raw", "ct_ModuleBoundaryNs", True),
        "ct_cmd_token": ("ct_cmd_token", "ct_ModuleBoundaryNs", True),
        "ct_cmd_flags": ("ct_cmd_flags", "ct_ModuleBoundaryNs", True),
        "ct_ensure_dir": ("ct_ensure_dir", "ct_ModuleBoundaryNs", True),
        "ct_norm_path": ("ct_norm_path", "ct_ModuleBoundaryNs", True),
        "ct_pkg_key": ("ct_pkg_key", "ct_ModuleBoundaryNs", True),
        "ct_rel_cands": ("ct_rel_cands", "ct_ModuleBoundaryNs", True),
        "ct_root_find": ("ct_root_find", "ct_ModuleBoundaryNs", True),
        "has_word": ("has_word", "ct_ModuleBoundaryNs", True),
        "word_is": ("word_is", "ct_ModuleBoundaryNs", True),
        "io_header_for": ("io_header_for", "ct_CstdScanNs", True),
        "ct_cstd_scan_file": ("ct_cstd_scan_file", "ct_CstdScanNs", True),
        "ct_cstd_construct_name": ("ct_cstd_construct_name", "ct_CstdScanNs", True),
    },
    "LowerBoundary": {
        "lower_boundary_on": ("lower_boundary_on", "ct_LowerBoundaryNs", True),
        "lower_boundary_emit_on": ("lower_boundary_emit_on", "ct_LowerBoundaryNs", True),
        "lower_boundary_set_switch": ("lower_boundary_set_switch", "ct_LowerBoundaryNs", True),
        "lower_boundary_default_build": ("lower_boundary_default_build", "ct_LowerBoundaryNs", True),
        "lower_boundary_disable_bodies": ("lower_boundary_disable_bodies", "ct_LowerBoundaryNs", True),
        "lower_boundary_build_unit": ("lower_boundary_build_unit", "ct_LowerBoundaryNs", True),
        "lower_boundary_report_printed": ("lower_boundary_report_printed", "ct_LowerBoundaryNs", True),
        "lower_boundary_tir_shadow_on": ("lower_boundary_tir_shadow_on", "ct_LowerBoundaryNs", True),
        "lower_boundary_tir_shadow_unit": ("lower_boundary_tir_shadow_unit", "ct_LowerBoundaryNs", True),
        "lower_boundary_verifier_errors": ("lower_boundary_verifier_errors", "ct_LowerBoundaryNs", True),
        "lower_boundary_tgraph_builtin_live": ("lower_boundary_tgraph_builtin_live", "ct_LowerBoundaryNs", True),
        "lower_boundary_plan_reset": ("lower_boundary_plan_reset", "ct_LowerBoundaryPlanNs", True),
        "lower_boundary_plan_set_live": ("lower_boundary_plan_set_live", "ct_LowerBoundaryPlanNs", True),
        "lower_boundary_plan_set_builtin_headers": ("lower_boundary_plan_set_builtin_headers", "ct_LowerBoundaryPlanNs", True),
        "lower_boundary_plan_set_abi": ("lower_boundary_plan_set_abi", "ct_LowerBoundaryPlanNs", True),
    },
    "Driver": {},
    "Main": {
        "main_eq": ("main_eq", "MainNs", True),
        "main_last_slash": ("main_last_slash", "MainNs", True),
    },
}

ALLOWED_FREE = {unit: {} for unit in UNIT_PATH}
ALLOWED_FREE["Driver"] = {
    "ct_driver_bind": "ffi",
    "ct_driver_run": "ffi",
    "drv_lir_body": "callback",
}
ALLOWED_FREE["Main"] = {"main": "entry"}

PREEXISTING = {unit: set() for unit in UNIT_PATH}
PREEXISTING["Driver"] = {"Driver"}
PREEXISTING["Lexer"] = {"Lexer"}
PREEXISTING["UnitGraph"] = {"ct_UnitGraphNsRec"}

ALL = ["Lexer", "CcCommand", "UnitGraph", "NodeRef", "StrPool", "CallTemps",
       "CheckBoundary", "BuiltinLayer", "SourceScan", "ModuleBoundary",
       "LowerBoundary", "Driver", "Main"]

TARGET_LEGACY = 0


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
        if "ct-free:" in src and not ALLOWED_FREE.get(unit):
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
            if unit != "Main" and ("\t%s\t" % owner) not in tsv:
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
            errors.append("legacy free functions is %d, expected the O7.10 "
                          "exit %d" % (legacy, TARGET_LEGACY))
    for e in errors:
        print("check_o710_units: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o710_units: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o710_units: ok (%d landed unit(s); O7.10 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
