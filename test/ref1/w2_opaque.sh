#!/bin/sh
# test/ref1/w2_opaque.sh - R2-5: the leaf headers carry a tag, not a layout.
#
# Emits the compiler from the frozen seed and checks each leaf's public header:
# the forward declaration must be there (public functions take the pointer) and
# the field definitions must not be. This is the same fact `module_check
# --opaque` judges at the declaration site; the header check proves the emitter
# agrees.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
mkdir -p .temp || exit 1
ct=".temp/ref1-w2-ct-ast"
if [ ! -x "$ct" ]; then
    sh selfhost/seed-ct.sh build "$ct" >.temp/ref1-w2-seed.log 2>&1 || {
        echo "w2_opaque: the seed did not build: $(tail -2 .temp/ref1-w2-seed.log)"
        exit 1
    }
fi
out=.temp/ref1-w2-opaque
rm -rf "$out"; mkdir -p "$out"
if ! "$ct" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$out" \
        >"$out/emit.log" 2>&1; then
    echo "w2_opaque: emit failed: $(tail -2 "$out/emit.log")"
    exit 1
fi
fail=0
check() { # unit tag
    h="$out/$1.h"
    if [ ! -f "$h" ]; then
        echo "w2_opaque: $h is missing"; fail=1; return
    fi
    if ! grep -q "struct $2;" "$h"; then
        echo "w2_opaque: $1.h lacks the forward tag 'struct $2;'"; fail=1
    fi
    if grep -q "struct $2 {" "$h"; then
        echo "w2_opaque: $1.h still carries the full layout of $2"; fail=1
    fi
}
check Lexer frontend_lex_Lexer
check Arena runtime_arena_Arena
[ "$fail" -eq 0 ] && echo "w2_opaque: Lexer/Arena are tags in the public headers"
exit "$fail"
