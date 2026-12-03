#!/bin/sh
# test/errors/run.sh - drive the negative corpus under test/errors (TEST-28).
#
# These 61 pairs began as L0 (`ctc`) negative fixtures. L0 retired with
# SH-119 S3 and the directory lost its driver (TEST-28 FR-03). This script
# drives every pair that still pins a rejection by the shipping ct-ast:
#
#   * active: `<name>.ct` must exit non-zero with a diagnostic of the shape
#     `<path>:<line>:<col>: error: ...`, and that diagnostic must contain the
#     pinned line from `<name>.expected-err` (the last non-comment, non-empty
#     line). Path/line/column are checked as a shape, not as fixed numbers.
#   * retired: listed in `retired.tsv`; the construct is accepted today, or
#     the current diagnostic no longer concerns the rule the fixture was
#     written for. The files stay in tree as history, are named in README.md,
#     and are counted in the summary; the driver never skips them silently.
#
# Usage: sh test/errors/run.sh <ct-ast>
#        (the binary is normally the seed-built ct-ast from check-ast.sh)
set -u
ctast=${1:?usage: run.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/cterrors.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
# The legacy fixtures were written before the strict boundary default; the
# allow flag keeps them about their diagnostic, not about `#include`.
export CT_C_BOUNDARY=allow

active=0
retired=0
fail=0
bad() { echo "FAIL test/errors: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
errdir=${CT_ERRORS_DIR:-"$root/test/errors"}
retired_tsv="$errdir/retired.tsv"

for src in "$errdir"/*.ct; do
    name=$(basename "$src" .ct)
    exp="$errdir/$name.expected-err"
    if [ ! -f "$exp" ]; then
        bad "$name" "missing $name.expected-err"
        continue
    fi
    if [ -f "$retired_tsv" ] \
            && awk -F'\t' -v n="$name" '$1==n{f=1} END{exit !f}' "$retired_tsv"; then
        retired=$((retired + 1))
        continue
    fi
    pin=$(grep -v '^[[:space:]]*#' "$exp" | grep -v '^[[:space:]]*$' | tail -1)
    if [ -z "$pin" ]; then
        bad "$name" "expected-err has no pinned line"
        continue
    fi
    out=$("$ctast" compile "$src" -o "$work/$name.c" 2>&1)
    rc=$?
    if [ "$rc" -eq 0 ]; then
        bad "$name" "accepted (expected a rejection)"
        continue
    fi
    if ! printf '%s\n' "$out" \
            | awk -v p="$src" 'index($0, p ":") == 1 && $0 ~ /:[0-9]+:[0-9]+: error: /{f=1} END{exit !f}'; then
        bad "$name" "no '<path>:<line>:<col>: error:' diagnostic: $(printf '%s' "$out" | head -1)"
        continue
    fi
    if ! printf '%s\n' "$out" | grep -Fq -- "$pin"; then
        bad "$name" "pinned diagnostic not found (want '$pin'): $(printf '%s' "$out" | head -1)"
        continue
    fi
    active=$((active + 1))
done

npair=$(ls "$errdir"/*.ct | wc -l | tr -d ' ')
printf 'test/errors: %d active, %d retired (of %d pairs)\n' "$active" "$retired" "$npair"
if [ "$fail" -eq 0 ]; then
    echo "test/errors: OK"
fi
exit "$fail"
