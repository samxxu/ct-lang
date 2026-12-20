#!/usr/bin/env bash
# SH-185: generated ct_runtime.c/.h must carry the LICENSE.EXCEPTION banner.
# Usage: bash test/ast/sh185_runtime_banner.sh <ct-ast>
set -u
CT=${1:?usage: sh185_runtime_banner.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh185.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh185: cannot emit compiler C" >&2; sed -n '1,3p' "$work/emit.log" >&2; exit 1
fi
for f in "$work/gen/ct_runtime.c" "$work/gen/ct_runtime.h"; do
    if ! head -3 "$f" | grep -q 'LICENSE.EXCEPTION'; then
        echo "FAIL sh185: $(basename "$f") lacks LICENSE.EXCEPTION banner" >&2; exit 1
    fi
done
echo "ok   sh185 ct_runtime.c/.h carry LICENSE.EXCEPTION"
