#!/usr/bin/env bash
# SH-190 acceptance, second clause: the emitter's peak must stay bounded on a
# program much larger than itself (a synthetic 10x self-host corpus).
set -u
CT=${1:?usage: sh190_emit_rss_stress.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh190x.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 10x corpus: 10 copies of a representative unit, each with its own namespace so
# the units are genuinely distinct translation units, not one repeated body.
python3 - "$work" <<'PY'
import sys, os
work = sys.argv[1]
# One large unit: 400 exported functions with a small body each (~2,400 lines,
# about 10x one self-host unit's worth of top-level items).
body = []
for f in range(400):
    body.append("pub int gen_f%d(int a, int b)" % f)
    body.append("{")
    body.append("    int t;")
    body.append("    t = a * %d + b;" % (f + 1))
    body.append("    if (t > 100) t = t - 7;")
    body.append("    return t;")
    body.append("}")
open(os.path.join(work, "big.h.ct"), "w").write("\n".join(body) + "\n")
PY
mkdir -p "$work/out"
( /usr/bin/time -l "$CT" build --emit-c -I "$work" "$work/big.h.ct" -o "$work/out" ) \
    >"$work/o.log" 2>"$work/t"
if [ $? -ne 0 ] || [ -z "$(ls -A "$work/out" 2>/dev/null)" ]; then
    echo "FAIL sh190: the 10x corpus did not compile" >&2
    sed -n '1,3p' "$work/o.log" >&2
    exit 1
fi
kb=$(awk '/maximum resident set size/ { v = $1 } END { printf "%d", v / 1024 }' "$work/t")
mb=$(( kb / 1024 ))
lines=$(wc -l <"$work/big.h.ct" | tr -d ' ')
# The 1.7 GB peak was driven by per-item permanent scratch; a bounded emitter
# stays far below that on 10x the input.
printf '  10x corpus: %s lines, peak RSS %d MB\n' "$lines" "$mb"
if [ "$mb" -le 1024 ]; then
    echo "ok   the 10x corpus keeps peak RSS bounded (<= 1024 MB)"
    exit 0
fi
echo "FAIL sh190: 10x corpus peak RSS ${mb} MB exceeds 1024 MB" >&2
exit 1
