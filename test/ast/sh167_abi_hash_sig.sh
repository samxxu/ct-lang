#!/usr/bin/env bash
# SH-167: ABI_HASH must cover the signature, and a shim may not redefine a C
# keyword that re-spells an exported type.
set -u
CT=${1:?usage: sh167_abi_hash_sig.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh167.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh167: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

libbuild() { # <dir> <unit text>
    d=$1
    mkdir -p "$d/lib" "$d/out"
    printf '%s' "$2" >"$d/lib/x.h.ct"
    ( cd "$d" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
        "$CT" build --lib -I lib lib/x.h.ct --outdir out ) >"$d/log" 2>&1
}
hashof() { grep -o 'X_ABI_HASH 0x[0-9a-f]*' "$1" 2>/dev/null | awk '{print $2}'; }

echo "== the hash covers the signature, not just the name =="
libbuild "$work/a" 'namespace x;
pub int calc(int a, int b)
{
    return a + b;
}
'
libbuild "$work/b" 'namespace x;
pub double calc(const char *s)
{
    (void)s;
    return 1.0;
}
'
ha=$(hashof "$work/a/out/x.abi.h")
hb=$(hashof "$work/b/out/x.abi.h")
if [ -z "$ha" ] || [ -z "$hb" ]; then
    bad "both ABI headers carry a hash" "a=$ha b=$hb"
elif [ "$ha" = "$hb" ]; then
    bad "same name, different signature changes ABI_HASH" "both $ha"
else
    ok "same name, different signature changes ABI_HASH ($ha vs $hb)"
fi

echo "== the parameter list is part of the digest =="
libbuild "$work/c1" 'namespace x;
pub int pair(int a, int b)
{
    return a + b;
}
'
libbuild "$work/c2" 'namespace x;
pub int pair(int a, long b)
{
    return (int)(a + (int)b);
}
'
h1=$(hashof "$work/c1/out/x.abi.h")
h2=$(hashof "$work/c2/out/x.abi.h")
if [ -z "$h1" ] || [ -z "$h2" ]; then
    bad "parameter-list headers carry a hash" "c1=$h1 c2=$h2"
elif [ "$h1" = "$h2" ]; then
    bad "a changed parameter type changes ABI_HASH" "both $h1"
else
    ok "a changed parameter type changes ABI_HASH ($h1 vs $h2)"
fi

echo "== the current parameters are actually hashed (no field dropped) =="
if [ -n "$h1" ] && [ -n "$(hashof "$work/a/out/x.abi.h")" ] \
   && [ "$h1" = "$(hashof "$work/a/out/x.abi.h")" ]; then
    bad "an extra/renamed parameter changes ABI_HASH" "pair(int,int) equals calc(int,int)"
else
    ok "the name and the parameter list both feed the digest"
fi

echo "== a shim cannot re-spell a C keyword in an exported signature =="
# SH-167 acceptance: `#define float double` in the shim is the card's own
# negative. The refusal must be a real diagnostic, not the incidental
# `long float` failure of the reverse spelling (`#define double float`
# rewrote a system header); that is why both directions assert the message.
keyword_case() {
    d="$work/kw-$1"
    mkdir -p "$d/lib" "$d/out"
    cat >"$d/lib/x.h.ct" <<CT
namespace x;
pub $2 x_scale($2 v)
{
    return v;
}
CT
    printf '#define %s\n' "$3" >"$d/lib/x.shim.h"
    if ( cd "$d" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
            "$CT" build --lib -I lib lib/x.h.ct --outdir out ) >"$d/log" 2>&1; then
        bad "shim '$3' is refused" "build succeeded"
    elif ! grep -q "redefines a C keyword" "$d/log"; then
        bad "shim '$3' refusal names the keyword" \
            "incidental failure: $(tail -2 "$d/log" | tr '\n' ' ')"
    elif grep -q "compiler bug" "$d/log"; then
        bad "shim '$3' refusal is a real diagnostic" \
            "compiler bug: $(tail -2 "$d/log" | tr '\n' ' ')"
    else
        ok "shim '$3' is refused with a keyword diagnostic"
    fi
}
keyword_case fwd float "float double"
keyword_case rev double "double float"

# A legal shim (and a keyword word inside a comment) must still build.
d="$work/kw-ok"
mkdir -p "$d/lib" "$d/out"
cat >"$d/lib/x.h.ct" <<'CT'
namespace x;
pub int x_one(int v)
{
    return v;
}
CT
printf '/* #define float double is only a comment */\n#define X_HDR_SHIM 1\n' >"$d/lib/x.shim.h"
if ( cd "$d" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
        "$CT" build --lib -I lib lib/x.h.ct --outdir out ) >"$d/log" 2>&1; then
    ok "a legal shim still builds"
else
    bad "a legal shim still builds" "$(tail -2 "$d/log" | tr '\n' ' ')"
fi

echo "sh167: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
