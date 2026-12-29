#!/bin/sh
# SH-209 DG-09 stage II bundle (D-119): the five Expr slice singletons leave
# the file scope together.
#
# `grammar/Expr.h.ct` kept five (b) file-scope value definitions in one file,
# same `Expr` host: `g_tmpl`, `g_conv`, `g_scan`, `g_atom`, `g_postfix`
# (register rows at lines 346-350).  This bundle deletes all five and holds the
# same process-lifetime instances in function-local `static` objects inside
# the existing `ct_expr_bind()` binder (`tmpl_session`, `conv_session`,
# `scan_session`, `atom_session`, `postfix_session`), wiring every slice to
# `g_expr`, to each other and to the untouched file-scope `g_chain`.
# `static struct ExprChain g_chain;` (line 346) and `static struct Expr g_expr;`
# (line 476) stay file-scope for later slices.  `--class b` drops 99 -> 94
# (five rows), `--register` diffs to 0, `ns_stateful_types` stays 15, `--class
# a` stays 0 and no new type/field/method/get()/`char *`/goto is introduced.
#
# All five hosts carry trait impls, so the trait-vptr initialisers move into
# the function-local statics through the emitter's existing `emit_vptr_stmts`
# path (same as EmitBoundary.c's `entry`, StmtMatch.c's `match_host` and the
# earlier stage II host slices); the two-round seed re-sign, `check-seed` and
# the expression behaviour fixtures gate that.  `g_pkg` / `g_pat` are not
# touched.
#
# The probe has four parts:
#   * the static shape (tools/exprslices_state_check.py): no retired name in
#     code, exactly g_chain/g_expr stay file-scope, exactly the five
#     function-local statics in ct_expr_bind with all 55 wires kept, unit
#     types/layouts/`use` clauses and trait impl surfaces unchanged;
#   * the DG-09 gate: (a) 0, (b) 94 against the frozen 130 baseline, the
#     register lost only the five rows and diffs to 0;
#   * the compiler's own audit facts: the unit has exactly g_chain/g_expr
#     globals, 20 audit types, 121 functions (11 static) and ct_expr_bind's
#     five static local sessions;
#   * the behaviour: syntax, tokens, generic ADTs, docs, functors, calls,
#     switch and expression-type fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprslices_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprslices.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprslices: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprslices_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprslices_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the five Expr slice singletons are ct_expr_bind function-local statics ($(tail -n 1 "$work/check.out"))"
else
    bad "Expr slice shape" "$(sed -n '1,12p' "$work/check.out")"
fi
for old in g_tmpl g_conv g_scan g_atom g_postfix; do
    if grep -q "static struct Expr[A-Za-z]* $old;" selfhost/ct-ast/grammar/Expr.h.ct; then
        bad "retired definition" "the file-scope $old definition is still in the unit"
    fi
done
if ! grep -q 'static struct ExprTemplate g_tmpl;' selfhost/ct-ast/grammar/Expr.h.ct \
    && ! grep -q 'static struct ExprConvert g_conv;' selfhost/ct-ast/grammar/Expr.h.ct \
    && ! grep -q 'static struct ExprScan g_scan;' selfhost/ct-ast/grammar/Expr.h.ct \
    && ! grep -q 'static struct ExprAtom g_atom;' selfhost/ct-ast/grammar/Expr.h.ct \
    && ! grep -q 'static struct ExprPostfix g_postfix;' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "all five file-scope definitions are gone"
else
    bad "retired definitions" "one of the five file-scope definitions is still present"
fi
if [ "$(grep -c 'static struct Expr[A-Za-z]* [a-z]*_session;' selfhost/ct-ast/grammar/Expr.h.ct)" -eq 5 ]; then
    ok "ct_expr_bind() holds its five function-local static sessions"
else
    bad "local sessions" "expected exactly 5 function-local static sessions in Expr.h.ct"
fi
if grep -q 'static struct ExprChain g_chain;' selfhost/ct-ast/grammar/Expr.h.ct \
    && grep -q 'static struct Expr g_expr;' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "g_chain and g_expr stay file-scope for later slices"
else
    bad "kept file-scope data" "g_chain or g_expr left the file scope"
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
        *b_mutable_defs=94*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/Expr.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ')" = "g_chain g_expr " ]; then
    ok "dg09 (b) register shape: Expr.h.ct keeps only g_chain/g_expr rows"
else
    bad "dg09 (b) register shape" "Expr.h.ct register rows are not exactly g_chain/g_expr"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=94*scan=94*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exprslices: OK"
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
units = {u["path"]: u for u in d["units"]}
u = units["selfhost/ct-ast/grammar/Expr.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
assert gnames == ["g_chain", "g_expr"], "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
assert len(types) == 20, "unit type surface changed: %s" % types
raw = u["functions"]
assert len(raw) == 121, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert fns["ct_expr_bind"]["kind"] == "free", "ct_expr_bind kind changed"
locs = [x for x in fns["ct_expr_bind"].get("locals", []) if x.get("static")]
want = ["tmpl_session", "conv_session", "scan_session", "atom_session",
        "postfix_session"]
assert sorted(x["name"] for x in locs) == sorted(want), \
    "ct_expr_bind function-local statics changed: %s" % locs
statics = sorted(f["name"] for f in raw if f["kind"] == "static")
assert len(statics) == 11, "static method set changed: %s" % statics
print("audit facts: Expr.h.ct has exactly g_chain/g_expr globals, 20 audit "
      "types, 121 functions (11 static) and ct_expr_bind holds the five "
      "static local sessions")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- expression behaviour ----------------------------------------------------
for probe in p84_syntax p86_tokens p86_adt_generic p86_docs p3_functor \
             p69_calls p70_switch p68_exprtypes; do
    if [ ! -f "test/ast/$probe.sh" ]; then
        bad "$probe" "fixture script is missing"
        continue
    fi
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (expression behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_exprslices: OK"
exit "$fail"
