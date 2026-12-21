#!/usr/bin/env bash
# SH-171: a long member-pointer chain must not cost super-linear CPU.
set -u
CT=${1:?usage: sh171_chain_type_cost.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
work=$(mktemp -d "${TMPDIR:-/tmp}/sh171.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh171: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

gen() { # <n> <file>
    python3 - "$1" "$2" <<'PY'
import sys
n, path = int(sys.argv[1]), sys.argv[2]
lines = ["struct N { struct N *p; int v; };", "int main(void)", "{",
         "    struct N a;", "    struct N *q = &a;"]
lines.append("    return q" + "->p" * n + "->v;")
lines.append("}")
open(path, "w").write("\n".join(lines) + "\n")
PY
}

now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }

gen 600 "$work/small.ct"
gen 1200 "$work/big.ct"
t0=$(now_ms)
if ! "$CT" "$work/small.ct" -o "$work/small.c" >"$work/small.log" 2>&1; then
    bad "the 600-link chain compiles" "$(head -n 1 "$work/small.log")"
    echo "sh171: $pass passed, $fail failed"; exit 1
fi
t1=$(now_ms)
if ! "$CT" "$work/big.ct" -o "$work/big.c" >"$work/big.log" 2>&1; then
    bad "the 1200-link chain compiles" "$(head -n 1 "$work/big.log")"
    echo "sh171: $pass passed, $fail failed"; exit 1
fi
t2=$(now_ms)
small=$((t1 - t0))
big=$((t2 - t1))
printf '  chain 600: %d ms; chain 1200: %d ms\n' "$small" "$big"

# Doubling the chain must stay near-linear: allow 3x (quadratic would be ~4x,
# cubic ~8x). A 500 ms floor keeps timer noise out of the small case.
limit=$(( small * 3 ))
[ "$limit" -lt 500 ] && limit=500
if [ "$big" -le "$limit" ]; then
    ok "doubling the chain stays near-linear (${big}ms <= ${limit}ms)"
else
    bad "doubling the chain stays near-linear" "${big}ms > ${limit}ms (base ${small}ms)"
fi

# battle sh171-chain-fix (verdict: iterate first, depth limit as fallback):
# an over-limit chain must be refused with a diagnostic instead of costing
# super-linear time, so "fast because it gave up" is a valid, checked answer.
if grep -qE 'member chain is too long|too deep' "$work/big.log"; then
    ok "the 1200-link chain is refused with a clear diagnostic"
else
    bad "the 1200-link chain is refused with a clear diagnostic" \
        "$(head -n 1 "$work/big.log")"
fi

# An absolute budget for the adversarial input keeps the gate meaningful when
# the machine is slow but the growth is not quadratic.
if [ "$big" -le 8000 ]; then
    ok "1200-link chain within 8s"
else
    bad "1200-link chain within 8s" "${big}ms"
fi

echo "sh171: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
