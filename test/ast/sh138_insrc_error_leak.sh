#!/bin/sh
#
# SH-138: `Driver::load_builtin` must release `insrc` on every error exit.
#
# `insrc` is the whole input source, read before the built-in layer is located
# (up to 4 MiB). The normal path frees it at the end; the `module_find_builtin`
# `-2` return, a `read_file` failure and a failed layer parse returned without
# it. A single failed load could leak the source buffer.
#
# The probe triggers the `-2` exit with `CT_CORE_DIR` pointing at a missing
# directory and a ~700 KiB input that mentions `Vec` (so the layer lookup is
# actually reached), then runs the compiler under `leaks(1)` or LeakSanitizer.
# Before the fix the report has a ~700 KiB ROOT LEAK allocated in
# `load_builtin`; after it, the function's name must not appear in any leak
# stack.
#
# Usage: sh test/ast/sh138_insrc_error_leak.sh <ct-ast>
#
# A host with neither leak checker prints a skip and exits 0.

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh138: usage: sh test/ast/sh138_insrc_error_leak.sh <ct-ast>" >&2
    exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh138.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# A source large enough that a leaked `insrc` is unambiguous (malloc rounds the
# ~700 KiB up, so the size is not asserted byte-for-byte).
{
    printf 'Vec<int> v;\n'
    dd if=/dev/zero bs=1000 count=700 2>/dev/null | tr '\0' 'x'
    printf '\n'
} >"$work/big.ct"
missing="$work/missing-core"

# Prove the error exit is reached before asking the leak checker anything.
CT_CORE_DIR="$missing" "$ct" "$work/big.ct" -o "$work/direct.c" \
    >"$work/direct.log" 2>&1
if ! grep -q 'CT_CORE_DIR points to a missing directory' "$work/direct.log"; then
    printf 'FAIL sh138: the CT_CORE_DIR=-2 exit was not reached\n'
    sed -n '1,5p' "$work/direct.log"
    exit 1
fi

log="$work/leaks.log"
tool=
if command -v leaks >/dev/null 2>&1; then
    tool=leaks
    CT_CORE_DIR="$missing" leaks --atExit -- "$ct" "$work/big.ct" \
        -o "$work/out.c" >"$log" 2>&1
elif command -v nm >/dev/null 2>&1 && nm "$ct" 2>/dev/null | grep -q '__asan_init'; then
    tool=lsan
    CT_CORE_DIR="$missing" ASAN_OPTIONS="detect_leaks=1:halt_on_error=0" \
        "$ct" "$work/big.ct" -o "$work/out.c" >"$log" 2>&1
    if grep -q 'detect_leaks is not supported' "$log"; then
        printf 'skip sh138: this platform has no LeakSanitizer and no leaks(1)\n'
        exit 0
    fi
else
    printf 'skip sh138: neither leaks(1) nor an ASan-instrumented ct-ast is available\n'
    exit 0
fi

if grep -q 'load_builtin' "$log"; then
    printf 'FAIL sh138: insrc (the ~700 KiB input buffer) leaks on the -2 exit\n'
    grep -E 'ROOT LEAK|load_builtin|Direct leak|indirect leak' "$log" | head -12
    exit 1
fi

printf 'ok   sh138: no load_builtin allocation leaks on the -2 exit (%s)\n' "$tool"
exit 0
