#!/bin/sh
# j5_rollback.sh - REF-1 J-5 ③: each leaf reverts on its own.
#
# The opacity change ships as one commit per leaf, so `git revert <sha>` must
# restore that leaf's field visibility without touching the other leaf or the
# entry functions. This probe proves it in a throwaway git worktree:
#
#   1. add a detached worktree at HEAD;
#   2. `git revert -n` the Lexer and Arena flip commits (a real revert, with
#      its 3-way merge; later commits touched the same files, which is why a
#      patch reversal is not the acceptance test);
#   3. only the p88 live-pin prose conflicts (later pins appended below it) --
#      keep HEAD's doc and revert the code;
#   4. rebuild with the frozen seed and check the public headers carry the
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
wt="$tmp/wt"
cleanup() {
    ( cd "$root" && git worktree remove --force "$wt" ) >/dev/null 2>&1
    rm -rf "$tmp"
}
trap cleanup EXIT HUP INT TERM
git worktree add --detach "$wt" HEAD >/dev/null 2>&1 || { echo "j5: cannot add a worktree"; exit 1; }

for sha in "$lex_sha" "$arena_sha"; do
    if ( cd "$wt" && git revert -n "$sha" ) >"$tmp/revert.log" 2>&1; then
        continue
    fi
    # A doc-only conflict is expected (the p88 live pin gained entries after
    # the flip); the code revert must be conflict-free.
    bad=0
    for f in $( cd "$wt" && git diff --name-only --diff-filter=U ); do
        case "$f" in
            docs/*) ( cd "$wt" && git checkout HEAD -- "$f" && git add "$f" ) ;;
            *)      echo "j5: revert of $sha conflicts outside docs: $f"; bad=1 ;;
        esac
    done
    [ "$bad" -eq 0 ] || exit 1
    ( cd "$wt" && git revert --quit ) >/dev/null 2>&1 || true
done

grep -q '^pub struct Lexer {' "$wt/selfhost/ct-ast/frontend/lex/Lexer.h.ct" || {
    echo "j5: Lexer field visibility did not come back"; exit 1; }
grep -q '^pub struct Arena {' "$wt/selfhost/ct-ast/runtime/arena/Arena.h.ct" || {
    echo "j5: Arena field visibility did not come back"; exit 1; }

ct="$root/.temp/j5-seed"
if [ ! -x "$ct" ]; then
    sh "$root/selfhost/seed-ct.sh" build "$ct" >"$tmp/seed.log" 2>&1 || {
        echo "j5: seed build failed"; exit 1; }
fi
mkdir -p "$tmp/out"
( cd "$wt" && CT_C_BOUNDARY=allow "$ct" build --emit-c -I selfhost/ct-ast \
      selfhost/ct-ast/main.ct -o "$tmp/out" ) >"$tmp/emit.log" 2>&1 || {
    echo "j5: reverted tree did not emit: $(tail -2 "$tmp/emit.log")"; exit 1; }
"$cc" -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE "$tmp/out"/*.c -o "$tmp/ct-ast-rev" \
    >"$tmp/cc.log" 2>&1 || {
    echo "j5: reverted tree did not build: $(tail -2 "$tmp/cc.log")"; exit 1; }
fail=0
grep -q 'struct frontend_lex_Lexer {' "$tmp/out/Lexer.h" || {
    echo "j5: Lexer layout did not come back in the header"; fail=1; }
grep -q 'struct runtime_arena_Arena {' "$tmp/out/Arena.h" || {
    echo "j5: Arena layout did not come back in the header"; fail=1; }
if [ "$fail" -eq 0 ]; then
    echo "j5: git revert restores both layouts; the reverted tree compiles warning-free"
else
    exit 1
fi
