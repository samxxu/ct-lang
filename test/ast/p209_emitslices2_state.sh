#!/bin/sh
# SH-209 DG-09 stage II bundle (D-119): five more EmitWriters slice singletons
# leave the file scope together.
#
# `emit/EmitWriters.h.ct` kept fourteen (b) file-scope slice stores for the
# `Emitter` host; the dg09aq bundle migrated the first five (`g_hoist`..`g_argtemp`).
# This bundle deletes the next five (`g_inl`, `g_exprkind`, `g_call`,
# `g_calltail`, `g_try`, register rows at lines 518-522) and holds them in
# `writers_init()` function-local statics (`inl_session`, `exprkind_session`,
# `call_session`, `calltail_session`, `try_session`), wiring each `.e` and
# `g_slices.<slot>` pointer to the local session.
#
# `static struct EmitSlices g_slices;` stays file-scope (the shared composition
# record, 896 references) as do the nine remaining slice stores, `g_own_host`
# and `g_body_hook`.  `--class b` drops 59 -> 54 (five rows), `--register`
# diffs to 0, `ns_stateful_types` stays 15, `--class a` stays 0 and no new
# type/field/method/get()/`char *`/goto is introduced.
#
# The five hosts carry trait impls, so their trait-vptr initialisers move into
# the function-local statics through the emitter's existing `emit_vptr_stmts`
# path; the two-round seed re-sign, `check-seed` and the emit behaviour
# fixtures gate that.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_emitslices2_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209emitslices2.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/emitslices2: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/emitslices2_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/emitslices2_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the five new EmitWriters slice singletons are writers_init() function-local statics ($(tail -n 1 "$work/check.out"))"
else
    bad "EmitWriters slice shape" "$(sed -n '1,12p' "$work/check.out")"
fi
for old in g_inl g_exprkind g_call g_calltail g_try; do
    if grep -q "static struct Emit[A-Za-z]* $old;" selfhost/ct-ast/emit/EmitWriters.h.ct; then
        bad "retired definition" "the file-scope $old definition is still in the unit"
    fi
done
if [ "$(grep -c 'static struct Emit[A-Za-z]* [a-z]*_session;' selfhost/ct-ast/emit/EmitWriters.h.ct)" -eq 10 ]; then
    ok "writers_init() holds its ten function-local static sessions"
else
    bad "local sessions" "expected exactly 10 function-local static sessions in EmitWriters.h.ct"
fi
if grep -q 'static struct EmitSlices g_slices;' selfhost/ct-ast/emit/EmitWriters.h.ct; then
    ok "g_slices stays file-scope"
else
    bad "kept file-scope data" "g_slices left the file scope"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif awk -F '=' '/a_mutable_defs=/{split($2,a," "); print a[1]}' "$work/dg09a.out" | grep -qx 0; then
    ok "dg09 (a) scan: $(head -n 1 "$work/dg09a.out")"
else
    bad "dg09 (a) numbers" "$(head -2 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -n 1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=54*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/emit/EmitWriters.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ')" = "g_closure g_control g_func g_match g_misc g_node g_own_host g_recipe g_slices g_stmtdecl g_support " ]; then
    ok "dg09 (b) register shape: EmitWriters.h.ct keeps the eleven retained rows"
else
    bad "dg09 (b) register shape" "EmitWriters.h.ct register rows are not the eleven retained names"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -n 1 "$work/dg09r.out")
    case $first in
        *rows=54*scan=54*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_emitslices2: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# --- the compiler's own audit facts for the unit -----------------------------
if python3 tools/ct_audit_all.py --ct "$ct" >"$work/facts.json" 2>"$work/facts.err"; then
    python3 - "$work/facts.json" >"$work/facts.out" 2>&1 <<'PY_END'
import json
import sys
d = json.load(open(sys.argv[1]))
units = {u["path"]: u for u in d["units"]}
u = units["selfhost/ct-ast/emit/EmitWriters.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
want = sorted(["g_slices", "g_stmtdecl", "g_func", "g_control", "g_misc",
               "g_match", "g_recipe", "g_closure", "g_node", "g_support",
               "g_own_host", "g_body_hook"])
assert gnames == want, "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
locs = [x for x in fns["writers_init"].get("locals", []) if x.get("static")]
assert len(locs) == 10, "writers_init static locals changed: %d" % len(locs)
print("audit facts: EmitWriters.h.ct has the 11 retained (b) globals plus "
      "g_body_hook and writers_init() holds 10 static local sessions")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- behaviour fixtures -------------------------------------------------------
for probe in p84_syntax p86_tokens p86_adt_generic p86_docs p69_calls \
             p70_switch p68_exprtypes p70_cfg p88_emit; do
    if [ ! -f "test/ast/$probe.sh" ]; then
        bad "$probe" "fixture script is missing"
        continue
    fi
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (emit behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_emitslices2: OK"
exit "$fail"
