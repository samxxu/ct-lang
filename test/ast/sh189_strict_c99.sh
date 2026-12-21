#!/usr/bin/env bash
# SH-189: the generated C must be ISO C99-clean for the two root causes that
# dominated the strict audit: empty structs and zero-parameter prototypes.
set -u
CT=${1:?usage: sh189_strict_c99.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh189.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh189: the self-host emit failed" >&2; sed -n '1,3p' "$work/emit.log" >&2; exit 1
fi
empty=$(grep -rn '^struct [A-Za-z_][A-Za-z0-9_]* {$' -A1 "$work/gen"/*.h 2>/dev/null | grep -c '^.*-};' || true)
n1=$(grep -rlE '^[A-Za-z_].*\(\);$' "$work/gen"/*.h 2>/dev/null | wc -l | tr -d ' ')
if [ "$empty" -gt 0 ]; then
    echo "FAIL sh189: $empty empty struct definition(s) remain (ISO C99 forbids them)" >&2
    exit 1
fi
echo "ok   no empty struct definitions"
if [ "$n1" -gt 0 ]; then
    echo "FAIL sh189: $n1 header(s) still declare a zero-parameter prototype as '()'" >&2
    exit 1
fi
echo "ok   zero-parameter prototypes spell (void)"
echo "sh189: OK"
