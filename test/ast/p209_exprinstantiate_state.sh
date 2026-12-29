#!/bin/sh
# SH-209 DG-09 stage II: the ExprInstantiateHost host leaves the file scope.
#
# `grammar/ExprInstantiate.type.ct` kept its `ExprInstantiateHost` instance in
# the file-scope value definition
# `static struct ExprInstantiateHost g_expr_instantiate;` (D-117 (b), register
# row `selfhost/ct-ast/grammar/ExprInstantiate.type.ct:148 g_expr_instantiate`).
# The slice deletes that definition and holds the same process-lifetime
# instance in a function-local `static struct ExprInstantiateHost` inside the
# existing `ExprInstantiateHost::get()` accessor.  `--class b` drops
# 118 -> 117 and the register diffs to 0.  `ns_stateful_types` stays 20:
# `ExprInstantiateHost` is not a zero-field `*Ns` type, and no namespace impl in
# the unit reached the retired global.
#
# `ExprInstantiateHost::get()` already is the host accessor (Expr.h.ct:7935
# binds `g_expr.slices.instantiate = ExprInstantiateHost::get();`); its name,
# signature and visibility are unchanged.  `ExprInstantiateHost` has two trait
# impls (`impl ExprInstantiate for` and `impl ExprInstantiateCallOps for`), so
# the generated C carries two trait-vptr static initialisers: the function-local
# static is initialised through the same emitter `emit_vptr_stmts` path used by
# `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, the two-vptr
# `ExprCallCheck` slice, and the stage II host slices, verified by the two-round
# seed re-sign and `check-seed`.  No new get(), type, field, method, `char *` or
# goto is added; no static method through an instance handle (D-116); the
# ExprInstantiateHost type-cap row (host/4/13) and the 12
# ExprInstantiate/ExprInstantiateCallOps instance methods are untouched; the
# `g_pkg`/`g_pat` holding slots are not touched.
#
# The probe has four parts:
#   * the static shape (tools/exprinstantiate_state_check.py): no
#     g_expr_instantiate, no file-scope data or type in the unit, exactly one
#     `ExprInstantiateHost::get()` returning its single function-local static,
#     and the 12 trait-impl instance methods;
#   * the DG-09 gate: (a) 0, (b) 114 against the frozen 130 baseline, the
#     register lost only the g_expr_instantiate row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get
#     is a static member, ExprInstantiateHost still has its 4 fields and no new
#     type;
#   * the behaviour: generic instantiation fixtures (generic struct/fn/impl,
#     cross-unit, nested ADT generics) and the generic shell probes stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprinstantiate_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprinst.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprinstantiate: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprinstantiate_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprinstantiate_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprInstantiateHost has no g_expr_instantiate file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprInstantiate shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.instantiate = ExprInstantiateHost::get();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprInstantiateHost::get() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.instantiate through ExprInstantiateHost::get()"
fi
if grep -q 'static struct ExprInstantiateHost g_expr_instantiate' selfhost/ct-ast/grammar/ExprInstantiate.type.ct; then
    bad "retired definition" "the file-scope g_expr_instantiate definition is still in the unit"
else
    ok "the file-scope g_expr_instantiate definition is gone"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif awk -F '=' '/a_mutable_defs=/{split($2,a," "); print a[1]}' "$work/dg09a.out" | grep -qx 0; then
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out")"
else
    bad "dg09 (a) numbers" "$(head -2 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=103*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
        *) bad "dg09 (b) numbers" "$first" ;;
    esac
else
    bad "dg09 (b) ratchet" "$(head -4 "$work/dg09b.out" | tr '\n' ' ')"
fi
if awk -F '\t' '$1=="b_mutable_defs"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 130 \
    && awk -F '\t' '$1=="ns_stateful_types"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 26; then
    ok "dg09 baseline still b=130 / types=26 (frozen snapshot, no raise)"
else
    bad "dg09 baseline" "the frozen b/types baseline moved"
fi
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprInstantiate.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_instantiate'; then
    bad "dg09 (b) register shape" "the retired g_expr_instantiate row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprInstantiate.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprInstantiate.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprInstantiate.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=103*scan=103*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exprinstantiate: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# --- the compiler's own audit facts for the unit -----------------------------
if python3 tools/ct_audit_all.py --ct "$ct" --no-cache >"$work/facts.json" 2>"$work/facts.err"; then
    python3 - "$work/facts.json" >"$work/facts.out" 2>&1 <<'PY_END'
import json
import sys
d = json.load(open(sys.argv[1]))
unit = [u for u in d["units"]
        if u["path"] == "selfhost/ct-ast/grammar/ExprInstantiate.type.ct"]
assert len(unit) == 1, "ExprInstantiate.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "ExprInstantiateHost::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
assert "expr_generic_param" in fns, "Expr::expr_generic_param() is gone"
assert fns["expr_generic_param"]["kind"] != "static", fns["expr_generic_param"]
want = ["generic_instance", "inst_subst_type", "inst_subst_type_text",
        "inst_arg_foreign", "container_vptr_type", "container_iface_ptr",
        "container_elem_foreign", "inst_make", "inst_register_nested",
        "inst_inherent_method", "inst_static_method", "static_call_ahead"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprInstantiateHost methods missing: %s" % missing
tys = {t["name"]: t for t in u["types"]}
assert sorted(tys) == [], "unit types changed: %s" % sorted(tys)
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprInstantiateHost")]
assert len(defs) == 1, "expected one ExprInstantiateHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 4, \
    "ExprInstantiateHost field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprInstantiate.type.ct has no file-scope global, get is "
      "a static member, the 12 ExprInstantiate/ExprInstantiateCallOps methods "
      "and one ExprInstantiateHost four-field layout remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- generic instantiation behaviour fixtures --------------------------------
for fixture in 123_generic_identity 124_generic_struct 125_generic_type_positions \
               126_generic_struct_tag 127_generic_name_retry 128_generic_type_operands \
               138_generic_struct 139_generic_struct_two 144_generic_struct_user \
               145_generic_closure 147_generic_impl; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "generic fixture $fixture runs to its pinned output"
    else
        bad "generic fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
if sh test/ast/p42_generic.sh "$ct" >"$work/p42.out" 2>"$work/p42.err"; then
    ok "p42_generic (private vs pub generic template method linkage)"
else
    bad "p42_generic" "$(cat "$work/p42.out" "$work/p42.err" | tail -8)"
fi
if sh test/ast/p114_generic_order.sh "$ct" >"$work/p114.out" 2>"$work/p114.err"; then
    ok "p114_generic_order (template defined before first instantiation)"
else
    bad "p114_generic_order" "$(cat "$work/p114.out" "$work/p114.err" | tail -8)"
fi
if sh test/ast/p86_adt_generic.sh "$ct" >"$work/p86.out" 2>"$work/p86.err"; then
    ok "p86_adt_generic (ADT generic instances)"
else
    bad "p86_adt_generic" "$(cat "$work/p86.out" "$work/p86.err" | tail -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_exprinstantiate: OK"
exit "$fail"
