#!/usr/bin/env bash
# sh194_libc_ratchet_wiring.sh - SH-194: the libc ratchet must run from a real
# gate chain, and its wiring must be provably failed by a deletion.
#
# The lesson is SH-193's: a checker wired to nothing is a checker that reports
# nothing. `tools/check.sh libc-ratchet` existed and its own fixture asserted
# "wired into tools/check.sh" -- but it only grepped for the *string*
# `libc_ratchet_check` inside check.sh, so the gate could sit outside every
# chain and nothing noticed. The same shape bit SH-194 when SH-177's fix pushed
# `PkgStore.type.ct` over its pin: the gate was red for days and no chain ran it.
#
# The negative here is REAL: it copies `selfhost/check-all.sh`, deletes the
# wiring line from the copy, and runs the detector against that copy, requiring
# a non-zero verdict. (A negative that merely greps the already-edited file
# proves nothing; `s701_oo_negative_wiring.sh` assertion 5 had exactly that
# vacuous shape and is fixed in the same batch.)
#
# SH-195 (battle sh195-d2-tags A') made the same hard gate a hybrid: its
# --selftest now also carries the ct-d2 site-exception matrix, and its default
# output prints `d2-tags: OK (B=7 C=11)`.  This fixture keeps that wiring
# explicit as well: tools/check.sh must still call --selftest, and that
# selftest must contain ct-d2 cases.
#
# Usage: bash test/gates/sh194_libc_ratchet_wiring.sh [repo-root | check-all.sh]
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh194w: $1" >&2; }

# Most test/gates fixtures take a repo-root argument; this one grew up taking
# the check-all.sh path itself.  Accept either, so `... .` works like the other
# fixtures while the check-all loop's no-argument call keeps its old default.
if [ "$#" -gt 0 ]; then
    if [ -d "$1" ]; then
        checkall="$(cd -- "$1" && pwd)/selfhost/check-all.sh"
    else
        checkall="$1"
    fi
else
    checkall="selfhost/check-all.sh"
fi
needed='tools/check.sh libc-ratchet'

# The detector, factored out so the negative can run it against a copy.
#   $1 = path to a check-all.sh
wired() { grep -qF "$needed" "$1"; }

# 1) the ratchet is invoked from the local hard-gate chain.
if [ ! -f "$checkall" ]; then
    bad "missing $checkall"
    echo "sh194_libc_ratchet_wiring: 1 failure(s)" >&2
    exit 1
fi
if wired "$checkall"; then
    ok "check-all.sh invokes the libc ratchet"
else
    bad "check-all.sh does not invoke '$needed' (the gate runs nowhere)"
fi

# 2) that invocation is announced by a numbered banner, so a failure names
#    itself in the check-all output instead of dying silently.
if grep -q '13d) libc ratchet' "$checkall"; then
    ok "the ratchet is announced by a numbered 13d banner"
else
    bad "the ratchet has no numbered 13d banner in check-all.sh"
fi

# 3) a failing ratchet must actually fail the run (not `|| true`).
if grep -F "$needed" "$checkall" | grep -q '|| true'; then
    bad "the ratchet call is masked with '|| true' (fail-open)"
else
    ok "the ratchet call is not masked with '|| true'"
fi

# 4) the run_gate count stays 13: wiring rides an existing numbered block, and
#    a new top-level run_gate line would force README/docs/glossary/issues
#    README edits for a proof, not a new gate (see phase card section 2.1).
n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "13" ]; then
    ok "check-all.sh still declares 13 run_gate blocks (no count churn)"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 13)"
fi

# 5) NEGATIVE: delete the wiring from a copy and require the detector to red.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh194w.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
grep -vF "$needed" "$checkall" >"$tmp/check-all.sh"
if wired "$tmp/check-all.sh"; then
    bad "detector stayed green on a copy with the wiring removed (fail-open)"
else
    ok "deleting the wiring from a copy turns the detector red"
fi
# ...and the detector agrees with the real file, so the negative above is not
# passing for an unrelated reason (e.g. grep broken, file empty).
if [ "$(wc -l <"$tmp/check-all.sh")" -ge 50 ] && wired "$checkall"; then
    ok "the negative copy keeps the file's body (assertion 1 is meaningful)"
else
    bad "the negative copy is degenerate; assertion 1 would not be meaningful"
fi

# 6) the entry still calls --selftest, and the hybrid's ct-d2 cases are in it.
if grep -qF 'libc_ratchet_check.py" --selftest' tools/check.sh; then
    ok "tools/check.sh still calls the libc-ratchet --selftest"
else
    bad "tools/check.sh no longer calls libc_ratchet_check.py --selftest"
fi
if python3 tools/gates/libc_ratchet_check.py --selftest >"$tmp/selftest.out" 2>&1 \
        && grep -q 'ct-d2' "$tmp/selftest.out"; then
    ok "the selftest includes ct-d2 cases"
else
    bad "the selftest does not contain the ct-d2 matrix"
fi
if grep -q 'd2-tags' tools/gates/libc_ratchet_check.py \
        && grep -q 'ct-d2' tools/gates/libc_ratchet_check.py; then
    ok "the gate source declares its ct-d2/hybrid policy"
else
    bad "the gate source does not declare the ct-d2/hybrid policy"
fi

if [ "$fail" -eq 0 ]; then echo "sh194_libc_ratchet_wiring: OK"; exit 0; fi
echo "sh194_libc_ratchet_wiring: $fail failure(s)" >&2
exit 1
