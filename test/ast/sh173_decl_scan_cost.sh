#!/usr/bin/env bash
# SH-173: many local declarations must not cost super-linear time (the leak
# pass scanned the whole local list per declaration).
set -u
CT=${1:?usage: sh173_decl_scan_cost.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
work=$(mktemp -d "${TMPDIR:-/tmp}/sh173.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh173: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

gen() { # <n> <file>
    python3 - "$1" "$2" <<'PY'
import sys
n, path = int(sys.argv[1]), sys.argv[2]
out = ["int main(void)", "{"]
for i in range(n):
    out.append("    int v%d = %d;" % (i, i))
out += ["    return 0;", "}"]
open(path, "w").write("\n".join(out) + "\n")
PY
}

now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }

gen 10000 "$work/small.ct"
gen 20000 "$work/big.ct"
t0=$(now_ms)
if ! "$CT" "$work/small.ct" -o "$work/small.c" >"$work/small.log" 2>&1; then
    bad "the 10k-declaration program compiles" "$(head -n 1 "$work/small.log")"
    echo "sh173: $pass passed, $fail failed"; exit 1
fi
t1=$(now_ms)
if ! "$CT" "$work/big.ct" -o "$work/big.c" >"$work/big.log" 2>&1; then
    bad "the 20k-declaration program compiles" "$(head -n 1 "$work/big.log")"
    echo "sh173: $pass passed, $fail failed"; exit 1
fi
t2=$(now_ms)
small=$((t1 - t0))
big=$((t2 - t1))
printf '  10k decls: %d ms; 20k decls: %d ms\n' "$small" "$big"

limit=$(( small * 3 ))
[ "$limit" -lt 1500 ] && limit=1500
if [ "$big" -le "$limit" ]; then
    ok "doubling the declarations stays near-linear (${big}ms <= ${limit}ms)"
else
    bad "doubling the declarations stays near-linear" "${big}ms > ${limit}ms (base ${small}ms)"
fi

if [ "$big" -le 15000 ]; then
    ok "20k declarations finish within 15s"
else
    bad "20k declarations finish within 15s" "${big}ms"
fi

echo "sh173: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
