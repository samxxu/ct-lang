#!/usr/bin/env bash
# sh227_charstr_ratchet_wiring.sh - SH-227: the char * ratchet must run from a
# real gate chain, and its wiring must be provably failed by a deletion.
#
# The lesson is SH-193's: a checker wired to nothing is a checker that reports
# nothing. The libc ratchet (SH-194) has the same fixture shape; this one
# proves the charstr ratchet is invoked from selfhost/check-all.sh, is named by
# a numbered banner, is not masked with `|| true`, keeps the run_gate count at
# 11, and that deleting the wiring from a copy turns the detector red.
#
# Usage: bash test/gates/sh227_charstr_ratchet_wiring.sh [check-all.sh path]
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh227w: $1" >&2; }

checkall="${1:-selfhost/check-all.sh}"
needed='tools/check.sh charstr-ratchet'

# The detector, factored out so the negative can run it against a copy.
wired() { grep -qF "$needed" "$1"; }

if [ ! -f "$checkall" ]; then
    bad "missing $checkall"
    echo "sh227_charstr_ratchet_wiring: 1 failure(s)" >&2
    exit 1
fi
if wired "$checkall"; then
    ok "check-all.sh invokes the charstr ratchet"
else
    bad "check-all.sh does not invoke '$needed' (the gate runs nowhere)"
fi

if grep -q '13h) charstr ratchet' "$checkall"; then
    ok "the ratchet is announced by a numbered 13h banner"
else
    bad "the ratchet has no numbered 13h banner in check-all.sh"
fi

if grep -F "$needed" "$checkall" | grep -q '|| true'; then
    bad "the ratchet call is masked with '|| true' (fail-open)"
else
    ok "the ratchet call is not masked with '|| true'"
fi

n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "11" ]; then
    ok "check-all.sh still declares 11 run_gate blocks (no count churn)"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 11)"
fi

# The check.sh entry exists and its self-test passes.
if grep -q 'charstr_ratchet' tools/check.sh; then
    ok "tools/check.sh defines the charstr ratchet entry"
else
    bad "tools/check.sh has no charstr_ratchet function"
fi
if [ -f tools/gates/charstr_ratchet_check.py ] &&
   python3 tools/gates/charstr_ratchet_check.py --selftest >/dev/null 2>&1; then
    ok "the ratchet self-test passes (negative injections included)"
else
    bad "tools/gates/charstr_ratchet_check.py is missing or its self-test fails"
fi

# NEGATIVE: delete the wiring from a copy and require the detector to red.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh227w.XXXXXX")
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

if [ "$fail" -eq 0 ]; then echo "sh227_charstr_ratchet_wiring: OK"; exit 0; fi
echo "sh227_charstr_ratchet_wiring: $fail failure(s)" >&2
exit 1
