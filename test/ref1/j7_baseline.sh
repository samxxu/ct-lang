#!/bin/sh
# test/ref1/j7_baseline.sh - the J-7 trio entry for REF-1 W3 (R3-5).
#
# J-7 is three commands that must pass together before the P2 boundary is
# signed (selfhost-refactor-plan.md §8):
#
#   1. diagnostics verbatim: `bash test/ast/p86_errors.sh` re-runs the negative
#      corpus and compares (exit, stderr) with test/probes/p86_error_diags.tsv;
#   2. `--types` cases: `bash test/ast/c2p_limits.sh`;
#   3. generated C: `bash test/goldens/check-emit-goldens.sh`.
#
# The harness wraps the compiler with test/c-boundary-wrap.sh: the diagnostics
# manifest was recorded for the fixtures registered in test/c-boundary-allow.tsv,
# so an unwrapped binary rejects their `#include` at the strict boundary and
# reports a different error (this is a harness precondition, not a J-7 red).
#
# Usage:
#   sh test/ref1/j7_baseline.sh            build the compiler from the seed
#   sh test/ref1/j7_baseline.sh <ct-ast>   use the given compiler (copied)
#
# Exit: 0 all three green, 1 any red, 2 usage/precondition.
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
TMPDIR="${TMPDIR:-$root/.temp/tmp}"
mkdir -p "$TMPDIR" || exit 1
export TMPDIR

work=$(mktemp -d "$TMPDIR/j7.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

given=${1:-}
if [ -n "$given" ]; then
    [ -x "$given" ] || { echo "j7: not executable: $given" >&2; exit 2; }
    cp "$given" "$work/ct-ast" || exit 1
else
    sh selfhost/seed-ct.sh build "$work/ct-ast" || {
        echo "j7: the seed did not build" >&2
        exit 2
    }
fi
sh test/make-ct-ast-wrapper.sh "$work/ct-ast" "$root" || {
    echo "j7: cannot install the C-boundary wrapper" >&2
    exit 2
}

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL  %s%s\n' "$1" "${2:+: $2}"; }

# ---- 1. diagnostics verbatim ---------------------------------------------
if bash test/ast/p86_errors.sh "$work/ct-ast" >"$work/diag.log" 2>&1; then
    rows=$(grep -vc '^#' test/probes/p86_error_diags.tsv)
    ok "J-7 diagnostics verbatim ($rows manifest rows, exit+stderr sha256)"
else
    bad "J-7 diagnostics verbatim" \
        "$(grep -E 'FAIL|differ' "$work/diag.log" | head -2 | tr '\n' ' ')"
fi

# ---- 2. --types cases -----------------------------------------------------
if bash test/ast/c2p_limits.sh "$work/ct-ast" >"$work/types.log" 2>&1; then
    ok "J-7 --types cases ($(grep -o '[0-9]* passed, [0-9]* failed' "$work/types.log" | tail -1))"
else
    bad "J-7 --types cases" "$(tail -1 "$work/types.log")"
fi

# ---- 3. generated C -------------------------------------------------------
if bash test/goldens/check-emit-goldens.sh "$work/ct-ast" >"$work/gold.log" 2>&1; then
    ok "J-7 generated C ($(tail -1 "$work/gold.log"))"
else
    bad "J-7 generated C" "$(tail -1 "$work/gold.log")"
fi

printf '\nj7_baseline: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
