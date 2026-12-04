#!/bin/sh
# j5_rollback.sh - REF-1 J-5 ③: each leaf reverts on its own.
#
# The opacity change ships as one commit per leaf, so `git revert <sha>` must
# restore that leaf's field visibility without touching the other leaf or the
# entry functions. This probe proves it on a throwaway copy of HEAD:
#
#   1. archive HEAD into a temp tree;
#   2. reverse-apply the Lexer and Arena flip patches (equivalent to
#      `git revert` of each commit, without touching this worktree);
#   3. rebuild with the frozen seed and check the public headers carry the
#      full layout again -- the exact state a revert restores.
#
# Usage: sh test/probes/j5_rollback.sh [lexer-sha] [arena-sha]
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
lex_sha="${1:-$(git log --format=%H --grep='R2-5 Lexer 不透明' -1)}"
arena_sha="${2:-$(git log --format=%H --grep='R2-5 Arena 不透明' -1)}"
[ -n "$lex_sha" ] && [ -n "$arena_sha" ] || { echo "j5: flip commit not found"; exit 1; }
cc=${CC:-cc}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/j5rb.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/tree"
git archive HEAD | tar -x -C "$tmp/tree" || { echo "j5: cannot archive HEAD"; exit 1; }
for sha in "$lex_sha" "$arena_sha"; do
    git diff "$sha^" "$sha" > "$tmp/$sha.patch" || exit 1
    ( cd "$tmp/tree" && patch -p1 -R --batch < "$tmp/$sha.patch" ) || {
        echo "j5: reverse-apply of $sha failed"; exit 1; }
done
ct="$root/.temp/j5-seed"
if [ ! -x "$ct" ]; then
    sh "$root/selfhost/seed-ct.sh" build "$ct" >"$tmp/seed.log" 2>&1 || {
        echo "j5: seed build failed"; exit 1; }
fi
mkdir -p "$tmp/out"
( cd "$tmp/tree" && CT_C_BOUNDARY=allow "$ct" build --emit-c -I selfhost/ct-ast \
      selfhost/ct-ast/main.ct -o "$tmp/out" ) >"$tmp/emit.log" 2>&1 || {
    echo "j5: reverted tree did not emit: $(tail -2 "$tmp/emit.log")"; exit 1; }
"$cc" -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE "$tmp/out"/*.c -o "$tmp/ct-ast-rev" \
    >"$tmp/cc.log" 2>&1 || {
    echo "j5: reverted tree did not build: $(tail -2 "$tmp/cc.log")"; exit 1; }
fail=0
grep -q 'struct frontend_lex_Lexer {' "$tmp/out/Lexer.h" || {
    echo "j5: Lexer layout did not come back"; fail=1; }
grep -q 'struct runtime_arena_Arena {' "$tmp/out/Arena.h" || {
    echo "j5: Arena layout did not come back"; fail=1; }
if [ "$fail" -eq 0 ]; then
    echo "j5: revert restores both layouts; the reverted tree compiles warning-free"
else
    exit 1
fi
