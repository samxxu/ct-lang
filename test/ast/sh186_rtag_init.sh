#!/usr/bin/env bash
# SH-186: EmitWriters rtag declaration must be initialized.
# Usage: bash test/ast/sh186_rtag_init.sh <ct-ast>
set -u
CT=${1:?usage: sh186_rtag_init.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh186.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh186: cannot emit compiler C" >&2; sed -n '1,3p' "$work/emit.log" >&2; exit 1
fi
f="$work/gen/EmitWriters.c"
if grep -q 'const char \*rtag;' "$f"; then
    echo "FAIL sh186: uninitialized rtag declaration remains" >&2; exit 1
fi
if ! grep -Eq 'const char \* ?rtag = 0;' "$f"; then
    echo "FAIL sh186: initialized rtag declaration not found" >&2; exit 1
fi
echo "ok   sh186 rtag is initialized"
