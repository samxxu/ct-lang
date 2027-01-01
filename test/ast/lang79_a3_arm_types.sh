#!/usr/bin/env bash
# LANG-79 A3: expression-match arm type unification.
#
# An integer literal arm follows the type established by the other arms, and a
# ternary arm is inferable when its branches differ only by an integer literal
# (`c ? long_var : 2`). A genuinely conflicting type (char * vs int) still keeps
# the old `match arm yields ...` diagnostic.
#
# Usage: bash test/ast/lang79_a3_arm_types.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
CT=${1:?usage: lang79_a3_arm_types.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
CC=${CC:-cc}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
core="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang79a3.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang79/a3: $1${2:+: $2}" >&2; }

cat >"$tmp/a3.ct" <<'CT'
#include <stdio.h>
#include <stdlib.h>
enum N { A(int v), B(int v) }

long lit_then_long(N n)
{
    return match (n) {
        N.A(v) => 1L,
        N.B(v) => 2,
    };
}

long int_then_var(N n, long w)
{
    return match (n) {
        N.A(v) => 1,
        N.B(v) => w,
    };
}

long var_then_int(N n, long w)
{
    return match (n) {
        N.A(v) => w,
        N.B(v) => 2,
    };
}

long ternary_arm(N n, int c, long w)
{
    return match (n) {
        N.A(v) => c ? w : 2,
        N.B(v) => 3,
    };
}

int main(void)
{
    N a = N.A(1);
    N b = N.B(2);
    printf("%ld %ld %ld\n", lit_then_long(a), lit_then_long(b), int_then_var(b, 9));
    printf("%ld %ld %ld\n", var_then_int(a, 8), ternary_arm(a, 1, 7), ternary_arm(b, 1, 7));
    return 0;
}
CT
if CT_CORE_DIR="$core" "$CT" "$tmp/a3.ct" -o "$tmp/a3.c" >"$tmp/a3.log" 2>&1; then
    if "$CC" -Wall -Wextra -std=c99 "$tmp/a3.c" -o "$tmp/a3.bin" >"$tmp/cc.log" 2>&1 \
       && [ "$("$tmp/a3.bin")" = "1 2 9
8 7 3" ]; then
        ok "integer literal arms and ternary arms unify"
    else
        bad "A3 run" "$(head -4 "$tmp/cc.log" | tr '\n' ' ')$("$tmp/a3.bin" 2>&1 | tr '\n' ' ')"
    fi
else
    bad "A3 compile" "$(head -4 "$tmp/a3.log" | tr '\n' ' ')"
fi

cat >"$tmp/neg.ct" <<'CT'
enum N { A(int v), B(int v) }
int f(N n)
{
    int r = match (n) {
        N.A(v) => v,
        N.B(v) => "x",
    };
    return r;
}
int main(void) { return f(N.A(1)); }
CT
if CT_CORE_DIR="$core" "$CT" "$tmp/neg.ct" -o "$tmp/neg.c" >"$tmp/neg.log" 2>&1; then
    bad "A3 negative" "char * vs int was accepted"
elif grep -qF "match arm yields 'char *', but an earlier arm yields 'int'" "$tmp/neg.log"; then
    ok "a real arm type conflict keeps its diagnostic"
else
    bad "A3 negative text" "$(head -2 "$tmp/neg.log" | tr '\n' ' ')"
fi

echo "lang79_a3: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
