#!/bin/sh
# SH-195 D2 / battle sh195-d2-tags A': the hybrid libc-ratchet gate.
#
# The gate is one tool with two policies: the historical per-unit libc call
# ratchet and the D2 site-exception ledger (`ct-d2:` B/C tags plus the second
# pin).  This fixture is the gate-8 wiring proof for that hybrid, not the
# negative matrix itself (the matrix runs inside --selftest, which is invoked
# by tools/check.sh libc-ratchet).
#
# Usage: sh test/gates/sh195_d2_tags.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh195d2tags.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh195d2tags: $1" >&2; }

# 1) --selftest must exercise the new ct-d2 policy (the old libc-only matrix
#    does not mention it), and it must stay green.
if python3 tools/gates/libc_ratchet_check.py --selftest >"$work/selftest.out" 2>&1; then
    if grep -q 'ct-d2' "$work/selftest.out"; then
        ok "--selftest includes ct-d2 cases"
    else
        bad "--selftest output does not include ct-d2"
    fi
else
    bad "--selftest is red"
    tail -4 "$work/selftest.out" >&2
fi

# 2) The default real-tree check must print both halves of the hybrid and the
#    frozen B/C ledger (7/10; SH-190 shrunk Sh.h.ct C 3->2).
if python3 tools/gates/libc_ratchet_check.py "$root" >"$work/check.out" 2>&1; then
    if grep -q '^d2-tags: OK (B=7 C=10)$' "$work/check.out"; then
        ok "default gate prints d2-tags: OK (B=7 C=10)"
    else
        bad "default gate output lacks 'd2-tags: OK (B=7 C=10)'"
        tail -4 "$work/check.out" >&2
    fi
else
    bad "default hybrid gate is red"
    tail -6 "$work/check.out" >&2
fi

# 3) The policy is declared at the entry point, not hidden inside the circle.
if python3 tools/gates/libc_ratchet_check.py --help >"$work/help.out" 2>&1 \
        && grep -q 'ct-d2' "$work/help.out" \
        && grep -qi 'hybrid' "$work/help.out"; then
    ok "--help declares the hybrid + ct-d2 policy"
else
    bad "--help does not declare the hybrid + ct-d2 policy"
fi

if [ ! -f tools/gates/d2-tags-baseline.tsv ]; then
    bad "tools/gates/d2-tags-baseline.tsv is missing"
else
    ok "tools/gates/d2-tags-baseline.tsv is present"
fi

if [ "$fail" -eq 0 ]; then
    echo "sh195_d2_tags: OK"
    exit 0
fi
echo "sh195_d2_tags: $fail failure(s)" >&2
exit 1
