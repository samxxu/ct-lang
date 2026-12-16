#!/usr/bin/env bash
# s701_oo_negative_wiring.sh - E8-5: the OO negative fixture must be wired into
# the LOCAL hard-gate chain, and the OO subsection must be visible in check-all.
#
# v1-PH-8 S2 (D-099 option C, S7-01 remainder):
#   1. `test/gates/s701_oo_negative.sh` used to run only from ci.yml:195, so the
#      "inject a violation and it must go red" proof was a CI single point and
#      the local `check-all` could not reproduce it (SH-193 lesson).
#   2. the OO subsection in `selfhost/check-all.sh` routed its own stdout to
#      /dev/null, so a passing subsection was invisible; E8-5 requires it to be
#      visible in the `check-all` output.
#
# This fixture also closes the wiring hole the old fixture could not see: if the
# `s701_oo_negative.sh` call is deleted from check-all.sh, the old negatives stay
# green. Each assertion below therefore greps for the wiring itself.
#
# Usage: bash test/gates/s701_oo_negative_wiring.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
root="${1:-$(cd -- "$(dirname -- "$0")/../.." && pwd)}"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL e8s2: $1" >&2; }

checkall=selfhost/check-all.sh

# 1) the negative fixture is invoked from check-all.sh (not only from CI).
if grep -q 's701_oo_negative\.sh' "$checkall"; then
    ok "check-all.sh invokes s701_oo_negative.sh"
else
    bad "check-all.sh does not invoke s701_oo_negative.sh (CI-only single point)"
fi

# 2) that invocation is announced by a numbered 13c banner, so a failure names
#    itself in the check-all output instead of dying silently.
if grep -q '13c) OO negative fixtures' "$checkall"; then
    ok "the OO negative fixture is announced by a numbered 13c banner"
else
    bad "the OO negative fixture has no numbered banner in check-all.sh"
fi

# 3) the gate count is unchanged (11): adding a fourth run_gate line would force
#    README/docs/glossary/issues README edits and is the wrong lever here.
n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "11" ]; then
    ok "check-all.sh still declares 11 run_gate blocks (no count churn)"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 11)"
fi
if python3 test/docs/check-docs.py >/tmp/e8s2-docs.out 2>&1; then
    ok "check-docs gate count stays consistent"
else
    bad "check-docs red: $(grep -m2 'states .* hard gates' /tmp/e8s2-docs.out | tr '\n' ' ')"
fi

# 4) the OO subsection is VISIBLE on success: no redirection of its stdout to
#    /dev/null in the pre-block, and it announces itself.
if grep -A6 'bash tools/oo-gates.sh' "$checkall" | grep -q '>/dev/null'; then
    bad "the OO subsection still swallows its stdout (E8-5 wants it visible)"
else
    ok "the OO subsection does not redirect its stdout to /dev/null"
fi
if grep -q 'OO ratchet subsection: OK' "$checkall"; then
    ok "check-all.sh announces the OO subsection on success"
else
    bad "check-all.sh does not announce the OO subsection on success"
fi

# 5) NEGATIVE: deleting the wiring must be detectable (the assertion in 1 reds).
#    The original form tested `grep -q` on the already-edited copy in both the
#    if and the elif, so it could never red and proved nothing. Run the same
#    detector assertion 1 uses (a grep for the call) and require a non-zero
#    verdict on the copy.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/e8s2.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
detect() { grep -q 's701_oo_negative\.sh' "$1"; }
grep -v 's701_oo_negative\.sh' "$checkall" >"$tmp/check-all.sh"
if detect "$tmp/check-all.sh"; then
    bad "detector stayed green on a copy with the wiring removed (fail-open)"
else
    ok "removing the wiring is detectable (assertion 1 would red)"
fi
# ...and the copy keeps the file's body, so the negative above is not passing
# because the copy came out empty.
if [ "$(wc -l <"$tmp/check-all.sh")" -ge 50 ]; then
    ok "the negative copy keeps the file's body (assertion 1 is meaningful)"
else
    bad "the negative copy is degenerate; assertion 1 would not be meaningful"
fi

if [ "$fail" -eq 0 ]; then echo "s701_oo_negative_wiring: OK"; exit 0; fi
echo "s701_oo_negative_wiring: $fail failure(s)" >&2
exit 1
