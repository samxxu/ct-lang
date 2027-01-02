#!/bin/sh
# SH-195 D4a2 symbols+semantics cluster: the remaining if/else-if decision
# chains in selfhost/ct-ast/symbols/** and selfhost/ct-ast/semantics/** are
# converted to `match` slices (D-136 / D-131, source shape only; behavior
# unchanged).
#
# Counts code `else if` occurrences with comments and string/char literals
# stripped (non-chain hits are registered in the SH-195 card, not counted).
#
# Usage: sh test/gates/d4_symsem_elseif.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want=23

cd "$root" || exit 1
n=$(python3 - <<'PY'
import re
files = [
    "selfhost/ct-ast/symbols/Symbols.type.ct",
    "selfhost/ct-ast/symbols/SymbolsTypeText.type.ct",
    "selfhost/ct-ast/semantics/BuildChecks.type.ct",
    "selfhost/ct-ast/semantics/OwnershipPlanner.type.ct",
    "selfhost/ct-ast/semantics/TypeInfer.type.ct",
    "selfhost/ct-ast/semantics/TypeInitRewrite.type.ct",
]
def strip(s):
    out = []
    i, n = 0, len(s)
    while i < n:
        if s.startswith("/*", i):
            j = s.find("*/", i + 2)
            i = n if j < 0 else j + 2
            continue
        if s.startswith("//", i):
            j = s.find("\n", i)
            i = n if j < 0 else j
            continue
        if s[i] in "\"'":
            q = s[i]
            j = i + 1
            while j < n:
                if s[j] == "\\":
                    j += 2
                    continue
                if s[j] == q:
                    j += 1
                    break
                j += 1
            out.append(" ")
            i = j
            continue
        out.append(s[i])
        i += 1
    return "".join(out)
total = 0
for f in files:
    s = open(f, encoding="utf-8").read()
    total += len(re.findall(r"\belse\s+if\b", strip(s)))
print(total)
PY
)
if [ "$n" -gt "$want" ]; then
    echo "FAIL d4_symsem_elseif: symsem else-if=$n (expected <= $want)" >&2
    exit 1
fi
echo "d4_symsem_elseif: OK (symsem else-if=$n <= $want)"
