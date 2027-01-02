#!/bin/sh
# SH-195 D4a2 tir+lir cluster: the remaining if/else-if decision chains in
# selfhost/ct-ast/tir/** and selfhost/ct-ast/lir/** are converted to `match`
# slices (D-136 / D-131, source shape only; behavior unchanged).
#
# Counts code `else if` occurrences with comments and string/char literals
# stripped.
#
# Usage: sh test/gates/d4_ir_elseif.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
want_tir=0
want_lir=29

cd "$root" || exit 1
python3 - "$want_tir" "$want_lir" <<'PY'
import glob
import re
import sys

want_tir = int(sys.argv[1])
want_lir = int(sys.argv[2])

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

def count(pattern):
    total = 0
    for f in sorted(glob.glob(pattern)):
        s = open(f, encoding="utf-8").read()
        total += len(re.findall(r"\belse\s+if\b", strip(s)))
    return total

tir = count("selfhost/ct-ast/tir/*.ct")
lir = count("selfhost/ct-ast/lir/*.ct")
if tir > want_tir or lir > want_lir:
    print("FAIL d4_ir_elseif: tir else-if=%d (expected <= %d); lir else-if=%d (expected <= %d)"
          % (tir, want_tir, lir, want_lir), file=sys.stderr)
    sys.exit(1)
print("d4_ir_elseif: OK (tir else-if=%d <= %d; lir else-if=%d <= %d)"
      % (tir, want_tir, lir, want_lir))
PY
