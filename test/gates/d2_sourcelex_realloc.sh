#!/bin/sh
# SH-195 D2 slice ②: the source/lex text-buffer tables become core `Vec<T>`.
#
# The claim (SH-195 验收 D2, 按批切片):
#   the clean `realloc(` count (Mode 3: comments and literals stripped) in the
#   source domain is <= 3 and in the lex domain is 0. This slice moves
#   `LineIndex.starts` onto `Vec<int>` and the two `tok_cstr` scratch buffers
#   (`Lexer.cbuf`, `TokenStream.cbuf`) onto `Vec<char>`; the three remaining
#   source sites are `Sh.h.ct`'s variadic formatters (a later slice).
#
# Usage: sh test/gates/d2_sourcelex_realloc.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
out=$(python3 - <<'PY'
import os, re, sys
sys.path.insert(0, os.path.join("tools"))
from dogfood_metrics import strip_comments_and_literals

rx = re.compile(r"\brealloc\s*\(")
for dom in ("source", "lex"):
    n = 0
    for dp, _d, fs in os.walk(os.path.join("selfhost", "ct-ast", dom)):
        for f in sorted(fs):
            if f.endswith(".ct"):
                with open(os.path.join(dp, f), encoding="utf-8") as fh:
                    n += len(rx.findall(strip_comments_and_literals(fh.read())))
    print(dom, n)
PY
) || { echo "FAIL d2_sourcelex_realloc: cannot count" >&2; exit 1; }
src=$(printf '%s\n' "$out" | awk '$1 == "source" { print $2 }')
lex=$(printf '%s\n' "$out" | awk '$1 == "lex" { print $2 }')
case "$src$lex" in
    ''|*[!0-9]*) echo "FAIL d2_sourcelex_realloc: bad counts: $out" >&2; exit 1 ;;
esac
if [ "$src" -gt 3 ] || [ "$lex" -ne 0 ]; then
    echo "FAIL d2_sourcelex_realloc: source realloc=$src (expected <= 3), lex realloc=$lex (expected 0)" >&2
    exit 1
fi
echo "d2_sourcelex_realloc: OK (source realloc=$src, lex realloc=$lex)"
exit 0
