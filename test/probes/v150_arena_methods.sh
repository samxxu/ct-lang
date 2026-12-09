#!/bin/sh
# v1-PH-5 S3b: the Arena leaf's five inherent methods are callable.
#
# The fixture drives every entry (`Arena::get`, `make_node`, `nnode`,
# `truncate`, `node`) through a `struct Arena *` — the only receiver shape the
# leaf allows — and keeps the R2-4 semantics: `node` out of range answers 0.
#
# Usage: sh test/probes/v150_arena_methods.sh <ct-ast>
set -u
ctast=${1:?usage: v150_arena_methods.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/arenamethods.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
rm -rf .ctbuild
if ! "$ctast" build -I selfhost/ct-ast test/probes/v150_arena_methods.ct \
        -o "$work/prog" >"$work/build.log" 2>&1; then
    echo "FAIL v150_arena_methods: $(tail -2 "$work/build.log" | tr '\n' ' ')"
    exit 1
fi
"$work/prog"
rc=$?
if [ "$rc" -eq 0 ]; then
    echo "ok   v150_arena_methods (Arena::get / make_node / nnode / truncate / node)"
else
    echo "FAIL v150_arena_methods: fixture returned $rc"
fi
exit "$rc"
