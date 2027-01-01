#!/bin/sh
# SH-195 D4a Expr cluster: the if/else-if decision chains in grammar/Expr.h.ct
# are converted to `match` slices (D-136, source shape only; behavior unchanged).
#
# The claim (this slice): `else if` occurrences remaining in Expr.h.ct are at
# most the threshold below. Each slice lowers it by up to 5 chain sites; the
# final slice is 0.
#
# Usage: sh test/gates/d4_expr_elseif.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want=18

cd "$root" || exit 1
f=selfhost/ct-ast/grammar/Expr.h.ct
[ -f "$f" ] || { echo "FAIL d4_expr_elseif: missing $f" >&2; exit 1; }
n=$(grep -oE '\belse[[:space:]]+if\b' "$f" | wc -l | tr -d ' ')
if [ "$n" -gt "$want" ]; then
    echo "FAIL d4_expr_elseif: Expr.h.ct else-if=$n (expected <= $want)" >&2
    exit 1
fi
echo "d4_expr_elseif: OK (Expr.h.ct else-if=$n <= $want)"
