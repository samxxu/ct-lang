#!/usr/bin/env bash
# SH-184: ModuleBoundary must use realpath(in, NULL), not a fixed 4096 buffer.
# Usage: bash test/ast/sh184_realpath.sh <ct-ast>
set -u
CT=${1:?usage: sh184_realpath.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh184.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh184: cannot emit compiler C" >&2; sed -n '1,3p' "$work/emit.log" >&2; exit 1
fi
c="$work/gen/ModuleBoundary.c"
if grep -q 'char buf\[4096\]' "$c"; then
    echo "FAIL sh184: fixed 4096 realpath buffer remains" >&2; exit 1
fi
if ! grep -qF 'realpath(in, (char *)(0))' "$c"; then
    echo "FAIL sh184: realpath(in, NULL) not found" >&2; exit 1
fi
if grep -q '^extern char \*realpath' selfhost/ct-ast/build/Module.shim.h; then
    echo "FAIL sh184: duplicate realpath declaration remains in Module.shim.h" >&2; exit 1
fi
echo "ok   sh184 realpath NULL allocation and single shim declaration"
