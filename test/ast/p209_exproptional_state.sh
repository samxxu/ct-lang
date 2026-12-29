#!/bin/sh
# SH-209 DG-09 stage II: the ExprOptional host leaves the file scope.
#
# `grammar/ExprOptional.type.ct` kept its `ExprOptionalHost` instance in the
# file-scope value definition `static struct ExprOptionalHost g_expr_optional;`
# (D-117 (b), register row
# `selfhost/ct-ast/grammar/ExprOptional.type.ct:123 g_expr_optional`).  The
# slice deletes that definition and holds the same process-lifetime instance
# in a function-local `static struct ExprOptionalHost` inside the existing
# `ExprOptionalHost::get()` accessor.  `--class b` drops 120 -> 119 and the
# register diffs to 0.  `ns_stateful_types` stays 20: `ExprOptionalHost` is not
# a zero-field `*Ns` type, and no namespace impl in the unit reached the
# retired global.
#
# `ExprOptionalHost::get()` already is the host accessor (Expr.h.ct binds
# `g_expr.slices.optional = ExprOptionalHost::get();`); its name/signature/
# visibility is unchanged.  `ExprOptionalHost` has a trait impl and the
# generated C carries a trait-vptr static initialiser: the function-local
# static is initialised through the same emitter `emit_vptr_stmts` path used
# by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II
# host slices, verified by the two-round seed re-sign and `check-seed`.  No
# new get(), type, field, method, `char *` or goto is added; no static method
# through an instance handle (D-116); the ExprOptionalHost type-cap row
# (host/1/8) and the 6 ExprOptional/ExprTraitInst instance methods are
# untouched.
#
# The probe has four parts:
#   * the static shape (tools/exproptional_state_check.py): no g_expr_optional,
#     no file-scope data or type in the unit, exactly one
#     `ExprOptionalHost::get()` returning its single function-local static,
#     and the 6 ExprOptional/ExprTraitInst instance methods;
#   * the DG-09 gate: (a) 0, (b) 119 against the frozen 130 baseline, the
#     register lost only the g_expr_optional row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get
#     is a static member, ExprOptionalHost still has its 1 field and no new
#     type;
#   * the behaviour: optional-chain fixtures and the p53 positive/negative
#     probes stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exproptional_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exproptional.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exproptional: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exproptional_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exproptional_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprOptionalHost has no g_expr_optional file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprOptional shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.optional = ExprOptionalHost::get();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprOptionalHost::get() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.optional through ExprOptionalHost::get()"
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
        *b_mutable_defs=111*baseline=130*ns_stateful_types=16*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprOptional.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_optional'; then
    bad "dg09 (b) register shape" "the retired g_expr_optional row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprOptional.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprOptional.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprOptional.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=111*scan=111*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exproptional: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ExprOptional.type.ct"]
assert len(unit) == 1, "ExprOptional.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "ExprOptionalHost::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
assert "trait_inst_spell" in fns, "ExprOptionalHost::trait_inst_spell() is gone"
assert fns["trait_inst_spell"]["kind"] == "static", fns["trait_inst_spell"]
want = ["opt_suffix_kind", "opt_result_ok", "opt_field", "opt_subscript",
        "opt_lvalue_check", "parse_trait_inst_type"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprOptional methods missing: %s" % missing
tys = {t["name"]: t for t in u["types"]}
assert sorted(tys) == [], "unit types changed: %s" % sorted(tys)
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprOptionalHost")]
assert len(defs) == 1, "expected one ExprOptionalHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 1, \
    "ExprOptionalHost field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprOptional.type.ct has no file-scope global, get and "
      "trait_inst_spell are static members, the 6 ExprOptional/ExprTraitInst "
      "methods and one ExprOptionalHost field remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the optional-chain behaviour fixtures ----------------------------------
for fixture in p53_ptr_field p53_field_ptr p53_map_value p53_map_ptr_sub p53_ptr_sub p53_chain p53_eval_once p53_ternary_dot5; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "optional fixture $fixture runs to its pinned output"
    else
        bad "optional fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
if sh test/ast/p53_optional.sh "$ct" >"$work/p53.out" 2>"$work/p53.err"; then
    ok "optional-chain positive/negative probe stays green"
else
    bad "optional p53 fixture" "$(cat "$work/p53.out" "$work/p53.err" | tail -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_exproptional: OK"
exit "$fail"
