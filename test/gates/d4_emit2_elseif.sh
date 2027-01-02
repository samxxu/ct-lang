#!/bin/sh
# SH-195 D4a2 Emit-A cluster: the if/else-if decision chains in the first half
# of the remaining emit units (DeclWriter, EmitHeader, EmitInvariant, Emitter.h,
# EmitterCore, EmitterText, EmitterTry, Init) are converted to `match` slices
# (D-136 / D-131, source shape only; behavior unchanged).
#
# Counts code `else if` occurrences with comments and string/char literals
# stripped (non-chain hits are registered in the SH-195 card, not counted).
#
# Usage: sh test/gates/d4_emit2_elseif.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want=18

cd "$root" || exit 1
n=$(python3 - <<'PY'
import re
files = [
    "selfhost/ct-ast/emit/DeclWriter.type.ct",
    "selfhost/ct-ast/emit/EmitHeader.type.ct",
    "selfhost/ct-ast/emit/EmitInvariant.type.ct",
    "selfhost/ct-ast/emit/Emitter.h.ct",
    "selfhost/ct-ast/emit/EmitterCore.type.ct",
    "selfhost/ct-ast/emit/EmitterText.type.ct",
    "selfhost/ct-ast/emit/EmitterTry.type.ct",
    "selfhost/ct-ast/emit/Init.type.ct",
]
total = 0
for f in files:
    s = open(f, encoding="utf-8").read()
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
    t = "".join(out)
    total += len(re.findall(r"\belse\s+if\b", t))
print(total)
PY
)
if [ "$n" -gt "$want" ]; then
    echo "FAIL d4_emit2_elseif: emit-A else-if=$n (expected <= $want)" >&2
    exit 1
fi
echo "d4_emit2_elseif: OK (emit-A else-if=$n <= $want)"
