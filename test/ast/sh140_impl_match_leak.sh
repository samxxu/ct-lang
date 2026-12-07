#!/bin/sh
#
# SH-140: `ct_impl_matches` / `ct_method_bind` temporary rows must not leak.
#
# Both methods allocate a `vals` row block (`ct_rows_reserve`, one calloc'd
# MAX_TEXT row per type parameter) and a `set` bitmap for every call. Before the
# fix, every early `return 0` / `return -1` (a pattern that does not match, a
# parameter left unbound, a bad instance) dropped both without freeing them.
# Matching is on the ordinary path, so a plain compile leaked on every failed
# impl match -- not only under OOM.
#
# The probe runs the compiler over a fixture whose generic impl matches only
# part of the instances (so `ct_impl_matches` returns 0 several times and
# `ct_method_bind` is exercised), under macOS `leaks(1)` or, on a Linux host
# with an ASan-instrumented binary, LeakSanitizer. The assertion is specific to
# the two functions: their leaked frames must not appear in the report.
#
# Usage: sh test/ast/sh140_impl_match_leak.sh <ct-ast>
#
# A host with neither leak checker prints a skip and exits 0: this is a runtime
# leak probe, not a portable behavioural assertion. On the Darwin developer
# host and on the Linux sanitizer nightly it runs for real.

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh140: usage: sh test/ast/sh140_impl_match_leak.sh <ct-ast>" >&2
    exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh140.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fixture="$root/test/ast/147_generic_impl/prog.ct"
log="$work/leaks.log"
tool=

if command -v leaks >/dev/null 2>&1; then
    tool=leaks
    leaks --atExit -- "$ct" "$fixture" -o "$work/out.c" >"$log" 2>&1
elif command -v nm >/dev/null 2>&1 && nm "$ct" 2>/dev/null | grep -q '__asan_init'; then
    tool=lsan
    ASAN_OPTIONS="detect_leaks=1:halt_on_error=0" \
        "$ct" "$fixture" -o "$work/out.c" >"$log" 2>&1
    if grep -q 'detect_leaks is not supported' "$log"; then
        printf 'skip sh140: this platform has no LeakSanitizer and no leaks(1)\n'
        exit 0
    fi
else
    printf 'skip sh140: neither leaks(1) nor an ASan-instrumented ct-ast is available\n'
    exit 0
fi

# A leak report names the allocating function. `ct_impl_matches` /
# `ct_method_bind` must not appear at all: the rows are freed before every
# return once the fix is in place.
if grep -Eq 'ct_impl_matches|ct_method_bind' "$log"; then
    printf 'FAIL sh140: vals/set leak through ct_impl_matches / ct_method_bind\n'
    grep -E 'ROOT LEAK|ct_impl_matches|ct_method_bind' "$log" | head -12
    exit 1
fi

printf 'ok   sh140: no vals/set leak attributed to ct_impl_matches / ct_method_bind (%s)\n' "$tool"
exit 0
