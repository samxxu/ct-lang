#!/bin/sh
# test/ref1/w2_source_run.sh - build and run the R2-2 `source` fixture.
#
# The fixture is compiled by the frozen seed (`bootstrap/ct-ast`), not by the
# subject tree: this task changes the four value types, and the seed is the
# stable oracle that must still accept them. Exit: 0 the fixture returned 0.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
mkdir -p .temp || exit 1
ct=".temp/ref1-w2-ct-ast"
if [ ! -x "$ct" ]; then
    sh selfhost/seed-ct.sh build "$ct" >.temp/ref1-w2-seed.log 2>&1 || {
        echo "w2_source: the seed did not build: $(tail -2 .temp/ref1-w2-seed.log)"
        exit 1
    }
fi
rm -rf .ctbuild
work=.temp/ref1-w2-source
rm -rf "$work"; mkdir -p "$work"
if ! "$ct" build -I selfhost/ct-ast test/ref1/w2_source.ct -o "$work/prog" \
        >"$work/build.log" 2>&1; then
    echo "w2_source: fixture did not build: $(tail -2 "$work/build.log")"
    exit 1
fi
"$work/prog"
rc=$?
[ "$rc" -eq 0 ] || echo "w2_source: fixture returned $rc"
exit "$rc"
