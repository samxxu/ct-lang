#!/usr/bin/env bash
# S5.5-01: `#c-name` is a parser pre-scanned directive; the fixture must build.
set -u
CT=${1:?usage: s55_cname.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/s55cname.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/T"
if ! TMPDIR="$tmp/T" "$CT" build -I "$root/selfhost/ct-ast" "$root/test/ast/s55_cname.ct" -o "$tmp/a.out" >"$tmp/build.log" 2>&1; then
    echo "FAIL s55cname: build failed" >&2
    cat "$tmp/build.log" >&2
    exit 1
fi
if ! "$tmp/a.out"; then
    echo "FAIL s55cname: program returned non-zero" >&2
    exit 1
fi
echo "s55cname: OK (#c-name parsed, program exits 0)"
