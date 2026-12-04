#!/bin/sh
# test/ref1/w2_ast_run.sh - build and run the R2-4 NodeRef/arena_node fixture.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
mkdir -p .temp || exit 1
ct=".temp/ref1-w2-ct-ast"
if [ ! -x "$ct" ]; then
    sh selfhost/seed-ct.sh build "$ct" >.temp/ref1-w2-seed.log 2>&1 || {
        echo "w2_ast: the seed did not build: $(tail -2 .temp/ref1-w2-seed.log)"
        exit 1
    }
fi
rm -rf .ctbuild
work=.temp/ref1-w2-ast
rm -rf "$work"; mkdir -p "$work"
if ! "$ct" build -I selfhost/ct-ast test/ref1/w2_ast.ct -o "$work/prog" \
        >"$work/build.log" 2>&1; then
    echo "w2_ast: fixture did not build: $(tail -2 "$work/build.log")"
    exit 1
fi
"$work/prog"
rc=$?
[ "$rc" -eq 0 ] || echo "w2_ast: fixture returned $rc"
exit "$rc"
