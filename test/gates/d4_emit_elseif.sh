#!/bin/sh
# SH-195 D4a Emit cluster: the if/else-if decision chains in emit/EmitWriters.h.ct
# are converted to `match` slices (D-136, source shape only; behavior unchanged).
#
# The claim (this slice): code `else if` occurrences remaining in
# EmitWriters.h.ct (comments and string/char literals stripped) are at most the
# threshold below. Each slice lowers it by up to 5 chain sites; the final slice
# is 0. Two raw hit lines are C string literals ("else if ("), not chains.
#
# Usage: sh test/gates/d4_emit_elseif.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want=111

cd "$root" || exit 1
f=selfhost/ct-ast/emit/EmitWriters.h.ct
[ -f "$f" ] || { echo "FAIL d4_emit_elseif: missing $f" >&2; exit 1; }
n=$(python3 - "$f" <<'PY'
import re, sys
s = open(sys.argv[1], encoding="utf-8").read()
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
print(len(re.findall(r"\belse\s+if\b", t)))
PY
)
if [ "$n" -gt "$want" ]; then
    echo "FAIL d4_emit_elseif: EmitWriters.h.ct else-if=$n (expected <= $want)" >&2
    exit 1
fi
echo "d4_emit_elseif: OK (EmitWriters.h.ct else-if=$n <= $want)"
