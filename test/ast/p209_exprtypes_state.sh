#!/bin/sh
# SH-209 DG-09 stage II bundle (D-119): the two ExprTypes host singletons
# leave the file scope together.
#
# `grammar/ExprTypes.h.ct` kept two (b) file-scope value definitions, both
# used only inside `ExprTypesHost::get()`: `g_expr_types` (the ExprTypesHost
# instance, register row at line 254) and `g_chk_host` (the ChkHost callback
# table, line 257).  This bundle deletes both and holds the same
# process-lifetime instances in function-local `static` objects inside
# `ExprTypesHost::get()` (`expr_types_host_session` / `chk_host_session`),
# wiring the seven ChkHost callback fields, `TypeChkNs::chk_bind` and the
# returned pointer to the local sessions.
#
# `--class b` drops 61 -> 59 (two rows), `--register` diffs to 0,
# `ns_stateful_types` stays 15, `--class a` stays 0 and no new type/field/
# method/get()/`char *`/goto is introduced.  `ExprTypesHost` carries trait
# impls (ExprTypes/ExprTry), so its trait-vptr initialiser moves into the
# function-local static through the emitter's existing `emit_vptr_stmts`
# path; `ChkHost` is a plain callback table.  The unit defines no struct of
# its own (both types live in ExprCore/TypeChk) and its whole file-scope data
# surface is now empty.
#
# The probe has four parts:
#   * the static shape (tools/exprtypes_state_check.py): no retired name in
#     code, no file-scope data definition left, exactly the two function-local
#     statics in `ExprTypesHost::get()` with all nine wires kept;
#   * the DG-09 gate: (a) 0, (b) 59 against the frozen 130 baseline, the
#     register lost only the two rows and diffs to 0;
#   * the compiler's own audit facts: the unit has no globals, 0 own types,
#     25 functions and get()'s two static locals;
#   * the behaviour: expression-type/semantics fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprtypes_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprtypes.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprtypes: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprtypes_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprtypes_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the two ExprTypes host singletons are ExprTypesHost::get() function-local statics ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprTypes host shape" "$(sed -n '1,12p' "$work/check.out")"
fi
for old in g_expr_types g_chk_host; do
    if grep -q "static struct [A-Za-z]* $old;" selfhost/ct-ast/grammar/ExprTypes.h.ct; then
        bad "retired definition" "the file-scope $old definition is still in the unit"
    fi
done
if [ "$(grep -c 'static struct [A-Za-z]* [a-z_]*_session;' selfhost/ct-ast/grammar/ExprTypes.h.ct)" -eq 2 ]; then
    ok "ExprTypesHost::get() holds its two function-local static sessions"
else
    bad "local sessions" "expected exactly 2 function-local static sessions in ExprTypes.h.ct"
fi
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprTypes.h.ct"' tools/gates/dg09-b-register.tsv | wc -l | tr -d ' ')" -eq 0 ]; then
    ok "no file-scope (b) row is left for ExprTypes.h.ct"
else
    bad "register shape" "ExprTypes.h.ct still has register rows"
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
        *b_mutable_defs=59*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -n 1 "$work/dg09r.out")
    case $first in
        *rows=59*scan=59*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exprtypes: OK"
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
u = units["selfhost/ct-ast/grammar/ExprTypes.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
assert gnames == [], "file-scope globals changed: %s" % gnames
raw = u["functions"]
assert len(raw) == 25, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert fns["get"]["kind"] == "static", "get kind changed"
locs = [x for x in fns["get"].get("locals", []) if x.get("static")]
want = ["expr_types_host_session", "chk_host_session"]
assert sorted(x["name"] for x in locs) == sorted(want), \
    "ExprTypesHost::get function-local statics changed: %s" % locs
print("audit facts: ExprTypes.h.ct has no globals, 25 functions and get() "
      "holds the two static local sessions")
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
        ok "$probe (exprtypes behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_exprtypes: OK"
exit "$fail"
