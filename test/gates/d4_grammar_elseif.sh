#!/bin/sh
# SH-195 D4a2 grammar+lex cluster: the remaining if/else-if decision chains in
# selfhost/ct-ast/grammar/** and selfhost/ct-ast/lex/** are converted to
# `match` slices (D-136 / D-131, source shape only; behavior unchanged).
#
# Usage: sh test/gates/d4_grammar_elseif.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want_grammar=109
want_lex=3

cd "$root" || exit 1
ng=0
for f in selfhost/ct-ast/grammar/*.ct; do
    [ -f "$f" ] || continue
    n=$(grep -oE '\belse[[:space:]]+if\b' "$f" | wc -l | tr -d ' ')
    ng=$((ng + n))
done
nl=0
for f in selfhost/ct-ast/lex/*.ct; do
    [ -f "$f" ] || continue
    n=$(grep -oE '\belse[[:space:]]+if\b' "$f" | wc -l | tr -d ' ')
    nl=$((nl + n))
done
if [ "$ng" -gt "$want_grammar" ] || [ "$nl" -gt "$want_lex" ]; then
    echo "FAIL d4_grammar_elseif: grammar else-if=$ng (expected <= $want_grammar); lex else-if=$nl (expected <= $want_lex)" >&2
    exit 1
fi
echo "d4_grammar_elseif: OK (grammar else-if=$ng <= $want_grammar; lex else-if=$nl <= $want_lex)"
