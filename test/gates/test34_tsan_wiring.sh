#!/usr/bin/env bash
# test34_tsan_wiring.sh - TEST-34: the TSan negative must run from a real gate
# chain, and its wiring must be provably failed by a deletion.
#
# TEST-34 shipped two artefacts on 2026-12-16 -- `test/thread/run.sh` grew a TSan
# race probe and `test/gates/test34_tsan_negative.sh` pins it -- but neither sat
# on any chain: `selfhost/check-all.sh` did not call them and no CI job did
# either. A fixture nobody runs protects nothing, which is SH-193's lesson and
# the same hole SH-194 had.
#
# The negative here is REAL: it copies `selfhost/check-all.sh`, deletes the
# wiring line from the copy, and runs the detector against that copy, requiring
# a non-zero verdict.
#
# Usage: bash test/gates/test34_tsan_wiring.sh [check-all.sh path]
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL test34w: $1" >&2; }

checkall="${1:-selfhost/check-all.sh}"
needed='test/gates/test34_tsan_negative.sh'

if [ ! -f "$checkall" ]; then
    bad "missing $checkall"
    echo "test34_tsan_wiring: 1 failure(s)" >&2
    exit 1
fi
if [ ! -f test/gates/test34_tsan_negative.sh ]; then
    bad "test/gates/test34_tsan_negative.sh is missing"
fi

# The detector, factored out so the negative can run it against a copy.
#   $1 = path to a check-all.sh
wired() { grep -qF "$needed" "$1"; }

# 1) the TSan fixture is invoked from the local hard-gate chain.
if wired "$checkall"; then
    ok "check-all.sh invokes the TEST-34 TSan fixture"
else
    bad "check-all.sh does not invoke '$needed' (the probe runs nowhere)"
fi

# 2) that invocation is announced by a numbered banner, so a failure names
#    itself in the check-all output instead of dying silently.
if grep -q '13e) TSan' "$checkall"; then
    ok "the TSan fixture is announced by a numbered 13e banner"
else
    bad "the TSan fixture has no numbered 13e banner in check-all.sh"
fi

# 3) a failing probe must actually fail the run (not `|| true`).
if grep -F "$needed" "$checkall" | grep -q '|| true'; then
    bad "the TSan call is masked with '|| true' (fail-open)"
else
    ok "the TSan call is not masked with '|| true'"
fi

# 4) the binary the fixture needs is passed through, and the source/runner arm
#    still guards the other half of the claim (the runner carries the probe).
if grep -F "$needed" "$checkall" | grep -q 'CT_AST_KEEP'; then
    ok "the TSan call receives the ct-ast binary (CT_AST_KEEP)"
else
    bad "the TSan call does not receive CT_AST_KEEP; the race arm would skip"
fi
if grep -q 'tsan\|TSan\|-fsanitize=thread' test/thread/run.sh 2>/dev/null; then
    ok "test/thread/run.sh still carries the TSan probe"
else
    bad "test/thread/run.sh lost its TSan probe"
fi

# 5) the run_gate count stays 11: wiring rides an existing numbered block.
n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "11" ]; then
    ok "check-all.sh still declares 11 run_gate blocks (no count churn)"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 11)"
fi

# 6) NEGATIVE: delete the wiring from a copy and require the detector to red.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/test34w.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
grep -vF "$needed" "$checkall" >"$tmp/check-all.sh"
if wired "$tmp/check-all.sh"; then
    bad "detector stayed green on a copy with the wiring removed (fail-open)"
else
    ok "deleting the wiring from a copy turns the detector red"
fi
# ...and the copy keeps the file's body, so the negative above is not passing
# for an unrelated reason (e.g. grep broken, copy empty).
if [ "$(wc -l <"$tmp/check-all.sh")" -ge 50 ] && wired "$checkall"; then
    ok "the negative copy keeps the file's body (assertion 1 is meaningful)"
else
    bad "the negative copy is degenerate; assertion 1 would not be meaningful"
fi

if [ "$fail" -eq 0 ]; then echo "test34_tsan_wiring: OK"; exit 0; fi
echo "test34_tsan_wiring: $fail failure(s)" >&2
exit 1
