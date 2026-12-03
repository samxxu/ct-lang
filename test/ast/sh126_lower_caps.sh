#!/bin/sh
# SH-126 B4: the Lower row tables grow; they do not refuse past a fixed bound.
#
# `struct Lower` used to hold `sb_*[64]`, `h_*[64]`, `h_map_*[256]`, and the
# cleanup materialiser refused past 64 rows with `lw_abort`. A function with
# more owning locals than the old bound therefore lowered to `ready=0` (the
# body fell back to the AST writer), which the compiler's own report exposes:
#
#   lir: unit=own70 ready=0 funcs=0/1 ... cleanups=70
#
# The D0 prototype measured the same shape as "silent refusal at the cap".
# The row vectors must lower the function end to end instead. `--ir=on` keeps
# the AST fallback out of the answer and CT_LIR_REPORT prints the coverage.
#
# Usage: sh test/ast/sh126_lower_caps.sh <ct-ast>
# Exit: 0 the 70-owning-local function is printed from LIR; 1 otherwise.
set -u

CT=${1:-}
[ -n "$CT" ] && [ -x "$CT" ] || { echo "usage: $0 <ct-ast>" >&2; exit 2; }
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=${TMPDIR:-/tmp}
work=$(mktemp -d "$tmp/sh126-lower-caps.XXXXXX") || exit 2
trap 'rm -rf "$work"' EXIT HUP INT TERM

src="$work/own70.ct"
{
    echo '#include <stdio.h>'
    echo '#include <stdlib.h>'
    echo 'struct Box { int n; } use Drop;'
    printf '%s\n' 'impl Drop for Box { void drop(void) { printf("d%d\n", self->n); } }'
    echo 'int main(void) {'
    i=0
    while [ "$i" -lt 70 ]; do
        echo "    own Box *p$i = malloc(sizeof(struct Box)); p$i->n = $i;"
        i=$((i + 1))
    done
    echo '    return 0;'
    echo '}'
} >"$src" || exit 2

if ! CT_LIR_REPORT=1 "$CT" "$src" -o "$work/out.c" --ir=on --c-boundary=allow \
        >"$work/out.log" 2>"$work/err.log"; then
    echo "FAIL: the 70-owning-local fixture did not compile" >&2
    head -5 "$work/err.log" >&2
    exit 1
fi
if ! grep -q 'lir: unit=own70 ready=1 funcs=1/1' "$work/err.log"; then
    echo "FAIL: Lower refused the 70-owning-local function (fixed row cap)" >&2
    grep 'lir:' "$work/err.log" | tail -2 >&2
    exit 1
fi
if ! grep -q 'lir: bodies printed=1 skipped=0' "$work/err.log"; then
    echo "FAIL: the lowered body was not printed from the LIR seam" >&2
    grep 'lir:' "$work/err.log" | tail -2 >&2
    exit 1
fi
# The product must still carry all 70 releases: the old cleanup cap dropped
# the rows past 64 and the body silently lost those releases.
drops=$(grep -c 'Box_Drop_drop' "$work/out.c" 2>/dev/null || true)
drops=${drops:-0}
if [ "$drops" -lt 70 ]; then
    echo "FAIL: the product carries $drops/70 owning-local releases" >&2
    exit 1
fi
echo "sh126 lower caps: 70 owning locals lowered and printed (ready=1, drops=$drops)"
exit 0
