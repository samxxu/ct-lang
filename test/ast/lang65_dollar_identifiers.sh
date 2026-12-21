#!/usr/bin/env bash
# LANG-65: overloaded method names must be standard C identifiers ($ is not).
set -u
CT=${1:?usage: lang65_dollar_identifiers.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang65.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang65: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

# An overloaded `pub` method keeps one C symbol per overload; each must be a
# standard identifier so `-std=c99 -pedantic-errors` accepts the product.
mkdir -p "$work/lib" "$work/out"
cat >"$work/lib/g.h.ct" <<'CT'
pub int g_scale(int v)
{
    return v * 2;
}
pub struct Grid
{
    pub int n;
}
impl Grid {
    pub int get(int i)
    {
        return i;
    }
    pub int get_int(int i)
    {
        return i;
    }
    pub char *get(char *s)
    {
        return s;
    }
}
CT
if ( cd "$work" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
        "$CT" build --lib -I lib lib/g.h.ct --outdir out ) >"$work/log" 2>&1; then
    ok "the library builds"
else
    bad "the library builds" "$(head -n 2 "$work/log" | tr '\n' ' ')"
fi

if grep -rhoIE '[A-Za-z_][A-Za-z0-9_]*\$[A-Za-z0-9_$]*' "$work/out"/*.h "$work/out"/*.c 2>/dev/null | head -n 1 | grep -q .; then
    bad "no generated identifier contains '\$'" "$(grep -rhoIE '[A-Za-z_][A-Za-z0-9_]*\$[A-Za-z0-9_$]*' "$work/out"/*.h "$work/out"/*.c | head -n 3 | tr '\n' ' ')"
else
    ok "no generated identifier contains '\$'"
fi

# The product must compile under strict ISO C99.
if [ -f "$work/out/g.abi.h" ] && cc -std=c99 -pedantic-errors -fsyntax-only \
      -I "$work/out" -I "$root/lib/core" "$work/out"/*.c >"$work/cc.log" 2>&1; then
    ok "the product passes -std=c99 -pedantic-errors"
else
    bad "the product passes -std=c99 -pedantic-errors" "$(grep -m2 'error:' "$work/cc.log" | tr '\n' ' ')"
fi

echo "lang65: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
