#!/bin/sh
# SH-209 DG-09 (3rd slice): the ABI plan is an instance.
#
# `program/AbiPlan.type.ct` used to keep the `--lib` ABI plan rows in two
# file-scope globals (`g_abi_rows`, `g_abi_n`) behind a zero-field
# `AbiPlanNs` -- state the namespace did not declare, invisible to
# `check-naming.py`'s `ns_behavior=0`.
#
# The probe has two halves:
#   * the static shape (tools/abiplan_instance_check.py): no `AbiPlanNs`, no
#     `g_abi_*` globals, one `impl AbiPlan` block of instance methods with
#     `get()` the only static accessor;
#   * the ABI surface the plan drives: the `--lib` product's `.abi.h` and the
#     p39 r3/r8 fixtures still match.
#
# `check-ast.sh` runs it after the compiler it just built (gate 8).
#
# Usage: sh test/ast/p209_abiplan_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209abiplan.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/abiplan_instance: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/abiplan_instance_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (namespace, rows/count globals, static entry, missing entry, missing get())"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/abiplan_instance_check.py --check >"$work/check.out" 2>&1; then
    ok "AbiPlan instance shape ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "AbiPlan instance shape" "$(sed -n '1,8p' "$work/check.out")"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_abiplan_instance: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# The ABI surface the plan feeds: the p39 r3/r8 fixtures and the pinned
# `lib.expected.abi.h`.
if bash test/modules/p39_lib/r3_probe.sh "$ct" >"$work/r3.out" 2>&1; then
    ok "p39 r3 ($(tail -n 1 "$work/r3.out"))"
else
    bad "p39 r3" "$(sed -n '1,8p' "$work/r3.out")"
fi
if bash test/modules/p39_lib/r8_probe.sh "$ct" >"$work/r8.out" 2>&1; then
    ok "p39 r8 ($(tail -n 1 "$work/r8.out"))"
else
    bad "p39 r8" "$(sed -n '1,8p' "$work/r8.out")"
fi

# The emitted plan unit: the record owns the rows, entries take the instance.
src="$root/bootstrap/ct-ast/AbiPlan.c"
hdr="$root/bootstrap/ct-ast/AbiPlan.h"
if [ ! -f "$src" ] || [ ! -f "$hdr" ]; then
    bad "emitted plan unit" "bootstrap/ct-ast/AbiPlan.{c,h} is missing"
elif grep -qE 'AbiPlanNs|g_abi_rows|g_abi_n' "$src" "$hdr"; then
    bad "emitted plan unit" "$(grep -nE 'AbiPlanNs|g_abi_' "$src" "$hdr" | head -3)"
elif ! grep -qE 'ct_program_AbiPlan_abi_plan_at\(struct program_AbiPlan \*' "$src"; then
    bad "emitted plan unit" \
        "$(grep -nE 'abi_plan_(at|count|add)\(' "$src" "$hdr" | head -4)"
else
    ok "emitted plan unit: instance record + instance methods, no namespace"
fi

[ "$fail" -eq 0 ] && echo "p209_abiplan_instance: OK"
exit "$fail"
