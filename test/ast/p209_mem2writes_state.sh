#!/bin/sh
# SH-209 DG-09 (a)-slice: the mem2 write-summary run tables live on `Mem2Writes`.
#
# `grammar/Mem2Writes.type.ct` kept the two D-117 (a) value definitions of its
# run: `static Vec<struct ct_mem2_arg> mem2_args;` (L71) and
# `static Vec<struct ct_mem2_call> mem2_calls;` (L72).  All eight accesses
# (len/push x4, finish walks x4) sit inside `impl Mem2WritesNs`.  They are the
# mem2 pass's own state, so the slice parks them on the existing `Mem2Writes`
# record in the singleton-instance shape of battle `sh209-dg09-ab` (verdict B,
# D-117 "形态优先"): the instance is the function-local `static` inside
# `Mem2Writes::get()` (function scope, neither (a) nor (b)), so no file-scope
# value and no holding slot are added and the (b) row set is unchanged.
#
# No new type, no new `char *` declaration, no `goto`, no `static` method
# called through an instance handle (D-116: every access is the static path
# `Mem2Writes::get()->field`), no `--emit-c` product-set change.
#
# The probe has four parts:
#   * the static shape (tools/mem2writes_state_check.py): the two retired names
#     only in comments, no file-scope data definition at all, the record's two
#     Vec fields next to `int unused`, the file's type set unchanged, the
#     `get()` function-local singleton ahead of `impl Mem2WritesNs`, and the
#     eight accesses through `Mem2Writes::get()`;
#   * the DG-09 gate: no (a) row for this unit, (b) stayed at 130, the register
#     still diffs to 0 and holds no row for this unit;
#   * the compiler's own audit facts: the two file-scope globals are gone and
#     `get()` is a static member of `struct grammar_Mem2Writes`;
#   * the behaviour: the mem2 error fixtures keep their diagnostics, the S7
#     write-summary probe passes, and the readonly borrow fixture emits the
#     same C and behaves the same as the frozen-seed compiler.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09h).
#
# Usage: sh test/ast/p209_mem2writes_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209mem2.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/mem2writes_state: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/mem2writes_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/mem2writes_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the mem2 run tables are on the Mem2Writes singleton ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "the mem2 run tables are on the Mem2Writes singleton" "$(sed -n '1,12p' "$work/check.out")"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif grep -q 'grammar/Mem2Writes.type.ct' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m3 'grammar/Mem2Writes.type.ct' "$work/dg09a.out")"
else
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out"), no Mem2Writes.type.ct row"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    ok "dg09 (b) ratchet: $(head -1 "$work/dg09b.out")"
else
    bad "dg09 (b) ratchet" "$(head -3 "$work/dg09b.out" | tr '\n' ' ')"
fi
if grep -q 'b_mutable_defs' tools/gates/dg09-scope-baseline.tsv \
    && awk -F '\t' '$1=="b_mutable_defs"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 130 \
    && awk -F '\t' '$1=="ns_stateful_types"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 26; then
    ok "dg09 baseline still b=130 / types=26 (no baseline raise)"
else
    bad "dg09 baseline" "the frozen b/types baseline moved"
fi
if [ -f tools/gates/dg09-b-register.tsv ]; then
    if grep -q 'grammar/Mem2Writes.type.ct' tools/gates/dg09-b-register.tsv; then
        bad "dg09 (b) register shape" "the register must hold no Mem2Writes.type.ct row"
    elif grep -qE 'mem2_args|mem2_calls' tools/gates/dg09-b-register.tsv; then
        bad "dg09 (b) register shape" "the register still lists mem2_args / mem2_calls"
    else
        ok "dg09 (b) register shape: no row for the mem2 tables or a new holder"
    fi
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    ok "dg09 (b) register: $(head -1 "$work/dg09r.out")"
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_mem2writes_state: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/Mem2Writes.type.ct"]
assert len(unit) == 1, "Mem2Writes.type.ct not in the facts"
u = unit[0]
names = {g["name"] for g in u["globals"]}
assert names == set(), "the file-scope set is not empty: %s" % sorted(names)
fns = {f["name"]: f for f in u["functions"]}
g = fns["get"]
assert g["kind"] == "static", "get is not a static member: %s" % g["kind"]
assert g["target"] in ("struct grammar_Mem2Writes", "Mem2Writes"), g["target"]
for meth in ("mem2_add_arg", "mem2_add_call", "mem2_finish_unit"):
    f = fns[meth]
    assert f["kind"] == "static", "%s is not a static member" % meth
    assert f["target"] == "struct grammar_Mem2WritesNs", meth
assert "mem2_args" not in names and "mem2_calls" not in names
print("audit facts: both mem2 globals gone, the file-scope set is empty, "
      "get() is a static member of Mem2Writes")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the oracle: the frozen seed's compiler ---------------------------------
seedct="$work/seed-ct-ast"
have_seed=0
if sh selfhost/seed-ct.sh build "$seedct" >"$work/seedct.out" 2>&1; then
    have_seed=1
else
    bad "building the oracle ct-ast from the frozen seed" \
        "$(sed -n '1,4p' "$work/seedct.out")"
fi

# --- the mem2 behaviour fixtures ---------------------------------------------
# The five S7-c error fixtures pin the write-summary diagnostic: the message
# names the callee, the parameter and the write line.  They exercise the
# add_call/add_arg tables and the one-level forwarding walk.
n=0
for stem in mem2_n1_write_global mem2_n2_write_field mem2_n3_write_container \
            mem2_n4_one_level mem2_n5_conditional; do
    want=$(awk -F '\t' -v s="$stem" '$1==s{print $3}' test/ast/errors/diag-codes.tsv)
    [ -n "$want" ] || { bad "mem2 diagnostics" "no diag-codes row for $stem"; continue; }
    "$ct" "test/ast/errors/$stem.ct" -o "$work/$stem.c" >"$work/$stem.out" 2>"$work/$stem.err"
    rc=$?
    if [ "$rc" -ne 0 ] && grep -Fq -- "$want" "$work/$stem.err"; then
        n=$((n + 1))
    else
        bad "mem2 diagnostics" "$stem: rc=$rc; $(sed -n '1,2p' "$work/$stem.err")"
    fi
done
[ "$n" -eq 5 ] && ok "mem2 error fixtures keep their diagnostics (5/5)"

if bash test/ast/s7_mem2_probe.sh "$ct" >"$work/s7.out" 2>"$work/s7.err"; then
    ok "s7_mem2_probe.sh: $(tail -n 1 "$work/s7.out")"
else
    bad "s7_mem2_probe.sh" "$(cat "$work/s7.out" "$work/s7.err" | head -8)"
fi

# The readonly borrow fixture is clean: both compilers compile and run it, and
# the emitted C is byte-identical (this slice changes the compiler's own state
# shape, not the emitted product).
if [ "$have_seed" -eq 1 ]; then
    "$ct" --emit-c test/ast/317_mem2_readonly/prog.ct -o "$work/ro.c" >"$work/ro.out" 2>"$work/ro.err"
    rc1=$?
    "$seedct" --emit-c test/ast/317_mem2_readonly/prog.ct -o "$work/ro.seed.c" >"$work/ro.seed.out" 2>"$work/ro.seed.err"
    rc2=$?
    if [ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ] && cmp -s "$work/ro.c" "$work/ro.seed.c"; then
        ok "readonly borrow fixture emits byte-identical C to the seed compiler"
    else
        bad "readonly borrow C" "rc=$rc1/$rc2; $(sed -n '1,2p' "$work/ro.err" "$work/ro.seed.err")"
    fi
    if "$ct" build test/ast/317_mem2_readonly/prog.ct -o "$work/ro.bin" >"$work/ro.build" 2>&1 \
        && "$work/ro.bin" >"$work/ro.run" 2>&1 \
        && [ "$(cat "$work/ro.run")" = "$(cat test/ast/317_mem2_readonly/prog.expected.out)" ]; then
        ok "readonly borrow fixture builds and runs to its expected output"
    else
        bad "readonly borrow run" "$(sed -n '1,3p' "$work/ro.build")"
    fi
fi

[ "$fail" -eq 0 ] && echo "p209_mem2writes_state: OK"
exit "$fail"
