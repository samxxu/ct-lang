#!/usr/bin/env bash
# sh219_trait_names_wiring.sh - SH-219/SH-220: the trait-name gate must run
# from a real gate chain, and its wiring must be provably failed by a deletion.
#
# Same shape as the SH-194/SH-227/SH-230 wiring negatives: the gate is invoked
# from selfhost/check-all.sh under a numbered banner, is not masked with
# `|| true`, keeps the run_gate count at 11, has a tools/check.sh entry whose
# self-test passes, and deleting the wiring from a copy turns the detector red.
#
# Usage: bash test/gates/sh219_trait_names_wiring.sh [check-all.sh path]
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh219w: $1" >&2; }

checkall="${1:-selfhost/check-all.sh}"
needed='tools/check.sh trait-names'

# The detector, factored out so the negative can run it against a copy.
wired() { grep -qF "$needed" "$1"; }

if [ ! -f "$checkall" ]; then
    bad "missing $checkall"
    echo "sh219_trait_names_wiring: 1 failure(s)" >&2
    exit 1
fi
if wired "$checkall"; then
    ok "check-all.sh invokes the trait-name gate"
else
    bad "check-all.sh does not invoke '$needed' (the gate runs nowhere)"
fi

if grep -q '13j) trait naming gate' "$checkall"; then
    ok "the gate is announced by a numbered 13j banner"
else
    bad "the gate has no numbered 13j banner in check-all.sh"
fi

if grep -F "$needed" "$checkall" | grep -q '|| true'; then
    bad "the gate call is masked with '|| true' (fail-open)"
else
    ok "the gate call is not masked with '|| true'"
fi

n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "11" ]; then
    ok "check-all.sh still declares 11 run_gate blocks (no count churn)"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 11)"
fi

# The check.sh entry exists and its self-test passes.
if grep -q 'trait_names' tools/check.sh; then
    ok "tools/check.sh defines the trait-name gate entry"
else
    bad "tools/check.sh has no trait_names function"
fi
if [ -f tools/gates/trait_name_check.py ] &&
   python3 tools/gates/trait_name_check.py --selftest >/dev/null 2>&1; then
    ok "the gate self-test passes (negative injections included)"
else
    bad "tools/gates/trait_name_check.py is missing or its self-test fails"
fi

# NEGATIVE: delete the wiring from a copy and require the detector to red.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh219w.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
grep -vF "$needed" "$checkall" >"$tmp/check-all.sh"
if wired "$tmp/check-all.sh"; then
    bad "detector stayed green on a copy with the wiring removed (fail-open)"
else
    ok "deleting the wiring from a copy turns the detector red"
fi
if [ "$(wc -l <"$tmp/check-all.sh")" -ge 50 ] && wired "$checkall"; then
    ok "the negative copy keeps the file's body (assertion 1 is meaningful)"
else
    bad "the negative copy is degenerate; assertion 1 would not be meaningful"
fi

if [ "$fail" -eq 0 ]; then echo "sh219_trait_names_wiring: OK"; exit 0; fi
echo "sh219_trait_names_wiring: $fail failure(s)" >&2
exit 1
