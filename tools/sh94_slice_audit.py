#!/usr/bin/env python3
"""sh94_slice_audit.py - the A/B/C/D method slices are where the design put them.

`docs/design/sh94-m1-core-layout.md` §4 assigns each method group to its own
`.h.ct` unit. The S1a-1 slices landed them; this tool re-derives the claim from
the tree so a later move cannot silently re-inline a group in the host (which
would put the method back in `ExprOps` / `StmtOps` / `EmitOps` without changing
any behaviour, so no other gate notices).

It checks, for every slice in the table below:

  * the method is defined exactly once in `selfhost/ct-ast/**`;
  * it is a trait-impl method (`impl <Trait> for <Struct>`), not a free
    function -- the split moved whole `impl` blocks;
  * it lives in the unit the design table names.

The table is split by card §7.1: S2b covers A1-A7 / B1-B5 (first commit), S2c
adds C1-C5 and D2 -> D1 -> D3. `--host-residual` also prints how many methods
stayed in each host; the design's "remaining" tables expect 17 / 8 / 4 for
`ExprOps` / `StmtOps` / `EmitOps`.

Usage: python3 tools/sh94_slice_audit.py [--root R] [--host-residual]
Exit: 0 every slice is in place, 1 a method is missing / duplicated / moved.
"""

import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import p85_inventory as inv  # noqa: E402

PARSE = "selfhost/ct-ast/grammar/"
EMIT = "selfhost/ct-ast/emit/"

# slice id -> (expected unit, method group from design §4.2-§4.5.1)
SLICES = {}


def _add(sid, unit, methods):
    SLICES[sid] = (unit, methods)


# --- S2b: Expr small traits (design §4.2) and ExprOps split (design §4.3) ---
_add("A1", PARSE + "ExprTypes.h.ct",
     ["chk_type", "chk_assignable", "chk_mcall_args", "chk_callptr_args",
      "chk_brace_init", "slice_view_from_array", "lit_coerce"])
_add("A2", PARSE + "ExprSubscript.type.ct",
     ["custom_index_label", "custom_index_method"])
_add("A3", PARSE + "ExprOptional.type.ct",
     ["opt_suffix_kind", "opt_field", "opt_subscript", "opt_lvalue_check",
      "opt_result_ok"])
_add("A4", PARSE + "ExprTraitInst.type.ct", ["parse_trait_inst_type"])
_add("A5", PARSE + "ExprRecvMut.type.ct", ["recv_mut_check"])
_add("A6", PARSE + "ExprTry.type.ct",
     ["q_suffix_ahead", "result_tag", "result_cols"])
_add("A7", PARSE + "ExprBinding.type.ct", ["binding_convert"])
_add("B1", PARSE + "ExprCallCheck.type.ct",
     ["record_call", "arity_check", "map_arity", "argtype_check",
      "argtype_check_static", "argtype_mismatch"])
_add("B2", PARSE + "ExprClosure.type.ct",
     ["type_is_fnptr", "type_is_void_ptr", "formal_is_env_fn", "arg_is_closure",
      "closure_arg_count", "closure_arg_check", "map_closure_check",
      "decl_type_compat", "parse_closure", "closure_bind", "closure_arg_bind"])
_add("B3", PARSE + "ExprInstantiate.type.ct",
     ["inst_make", "inst_register_nested", "generic_instance",
      "inst_inherent_method", "inst_static_method", "static_call_ahead",
      "inst_subst_type", "container_elem_foreign", "container_vptr_type",
      "container_iface_ptr"])
_add("B4", PARSE + "ExprTypeParse.type.ct",
     ["is_type_word", "type_append", "parse_type", "parse_inst_type"])
_add("B5", PARSE + "ExprStaticType.type.ct",
     ["static_ctype", "ctype_expand", "fnptr_ret", "peel_ptr",
      "container_init_check", "container_global_init_check",
      "container_subscript_kind", "container_write_check",
      "container_addr_check", "brace_arg_ok", "parse_array_dims",
      "next_is_type_name", "tok_is_type_name", "offsetof_ahead",
      "fnptr_field", "const_ok"])
# --- S2c: StmtOps split (design §4.4) and Emitter D1-D3 (design §4.5.1) -----
_add("C1", PARSE + "StmtMatch.type.ct",
     ["match_ahead", "parse_match", "expr_match_ahead", "parse_match_expr"])
_add("C2", PARSE + "StmtLoop.type.ct",
     ["loop_ahead", "parse_loop", "foreach_ahead", "parse_foreach",
      "range_init_ahead", "parse_range_init"])
_add("C3", PARSE + "StmtSwitch.type.ct",
     ["parse_switch_body", "parse_case_value", "parse_label", "label_ahead",
      "label_find", "parse_named_label", "parse_goto"])
_add("C4", PARSE + "StmtControl.type.ct",
     ["missing_return_check", "stmt_terminates", "body_has_jump", "func_begin",
      "func_end"])
_add("C5", PARSE + "StmtUninit.type.ct",
     ["u_reset", "u_add", "u_mark_lvalue", "u_scan", "uninit_check", "del_base",
      "del_take"])
# D ran D2 -> D1 -> D3 (§4.5.1); the id still names the method group, not the
# order.
_add("D2", EMIT + "EmitInvariant.type.ct",
     ["invariant_check", "invariant_scan", "invariant_edge",
      "invariant_temp_check"])
_add("D1", EMIT + "EmitHoist.h.ct",
     ["expr_unstable", "hoist_rvalue", "hoist_scan", "emit_hoists",
      "hoist_expr"])
_add("D3", EMIT + "EmitInit.type.ct",
     ["emit_raw_init", "emit_range_init", "emit_brace_init",
      "emit_map_brace_init"])

HOSTS = {
    "ExprOps": (PARSE + "Expr.h.ct", 17),
    "StmtOps": (PARSE + "Stmt.h.ct", 8),
    "EmitOps": (EMIT + "Emitter.h.ct", 4),
}


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=None)
    ap.add_argument("--host-residual", action="store_true")
    args = ap.parse_args(argv)
    root = args.root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    units = {u["path"]: u for u in inv.scan(root)}
    by_name = {}
    for path, unit in units.items():
        for f in unit["functions"]:
            by_name.setdefault(f["name"], []).append((path, f))
    bad = []
    total = 0
    for sid in sorted(SLICES):
        unit, methods = SLICES[sid]
        ok = 0
        for name in methods:
            total += 1
            hits = by_name.get(name, [])
            if len(hits) != 1:
                bad.append("%s %s: defined %d time(s)" % (sid, name, len(hits)))
                continue
            path, f = hits[0]
            if path != unit:
                bad.append("%s %s: in %s, expected %s" % (sid, name, path, unit))
                continue
            if f["kind"] != "method":
                bad.append("%s %s: not a trait-impl method" % (sid, name))
                continue
            ok += 1
        print("%-3s %-2d/%-2d %s" % (sid, ok, len(methods), unit.split("/")[-1]))
    if args.host_residual:
        for host, (path, want) in HOSTS.items():
            got = sum(1 for f in units[path]["functions"]
                      if f["kind"] == "method")
            mark = "ok" if got == want else "FAIL"
            print("host %-8s %s (%d method(s), design says %d)"
                  % (host, mark, got, want))
            if got != want:
                bad.append("%s has %d method(s), design says %d"
                           % (host, got, want))
    if bad:
        for line in bad:
            print("sh94_slice_audit: FAIL %s" % line, file=sys.stderr)
        print("sh94_slice_audit: FAIL (%d method(s), %d finding(s))"
              % (total, len(bad)))
        return 1
    print("sh94_slice_audit: %d slice(s), %d method(s) in place" % (len(SLICES), total))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
