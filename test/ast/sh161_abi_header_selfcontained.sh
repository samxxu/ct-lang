#!/usr/bin/env bash
# SH-161 (battle sh161-abi-surface, verdict C): the `.abi.h` surface must be
# self-contained -- it compiles alone under strict ISO C99 -- and must never
# carry a private type's layout.
set -u
CT=${1:?usage: sh161_abi_header_selfcontained.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh161h.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh161: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

build_lib() { # <dir> <unit text> ; prints ok on success
    d=$1
    mkdir -p "$d/lib" "$d/out"
    printf '%s' "$2" >"$d/lib/api.h.ct"
    ( cd "$d" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
        "$CT" build --lib -I lib lib/api.h.ct --outdir out ) >"$d/log" 2>&1
}

# A private struct used only through pointers, plus a size_t in the signature.
build_lib "$work/a" 'struct Secret
{
    int x;
}
pub struct Secret *secret_new(int n)
{
    return (struct Secret *)0;
}
pub int secret_size(struct Secret *s)
{
    (void)s;
    return 1;
}
'
if [ -f "$work/a/out/api.abi.h" ]; then
    ok "the ABI header is produced"
else
    bad "the ABI header is produced" "$(head -n 2 "$work/a/log" | tr '\n' ' ')"
fi

hdr="$work/a/out/api.abi.h"
# 1. compiles alone: no dependencies on its own .c, no missing includes.
if [ -f "$hdr" ] && printf '#include "%s"\nint main(void) { return 0; }\n' "$hdr" >"$work/a/t.c" \
   && cc -std=c99 -pedantic-errors -I "$work/a/out" "$work/a/t.c" -o "$work/a/t" 2>"$work/a/cc.log"; then
    ok "the ABI header compiles standalone under -std=c99 -pedantic-errors"
else
    bad "the ABI header compiles standalone under -std=c99 -pedantic-errors" \
        "$(grep -m2 'error:' "$work/a/cc.log" 2>/dev/null | tr '\n' ' ')"
fi

# 2. every struct tag it names is declared in the header itself.
if [ -f "$hdr" ]; then
    missing=""
    for tag in $(grep -oE 'struct [A-Za-z_][A-Za-z0-9_]*' "$hdr" | awk '{print $2}' | sort -u); do
        if ! grep -qE "struct $tag \*?;|struct $tag \{" "$hdr"; then
            missing="$missing $tag"
        fi
    done
    if [ -z "$missing" ]; then
        ok "every named struct tag is declared in the header"
    else
        bad "every named struct tag is declared in the header" "$missing"
    fi
fi

# 3. no private layout: the private struct's members must not appear.
if [ -f "$hdr" ] && grep -qE 'struct Secret \{' "$hdr"; then
    bad "a private type's layout stays out of the ABI header" "found 'struct Secret {'"
else
    ok "a private type's layout stays out of the ABI header"
fi

echo "sh161: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
