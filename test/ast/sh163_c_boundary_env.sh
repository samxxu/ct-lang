#!/usr/bin/env bash
# SH-163: an explicit `c-boundary = strict` in ct.pkg must not be weakened by
# CT_C_BOUNDARY=allow, and a parent package's `allow` must not leak into a
# child directory that has no manifest of its own.
set -u
CT=${1:?usage: sh163_c_boundary_env.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh163.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh163: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

# A unit that calls libc directly: it is only legal under `allow`.
prog() { # <dir>
    mkdir -p "$1"
    cat >"$1/main.ct" <<'CT'
#include <stdio.h>
#include <math.h>
int main(void)
{
    double d = pow(2.0, 3.0);
    printf("%d\n", (int)d);
    return 0;
}
CT
}

echo "== an explicit strict package is not weakened by the environment =="
p="$work/strict"
prog "$p"
printf 'name = strictpkg\npublisher = ct\nversion = 0.1.0\nns-root = .\nc-boundary = strict\n' >"$p/ct.pkg"
if ( cd "$p" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
        "$CT" build -I . main.ct -o "$work/strict.bin" --cflags -lm ) >"$work/strict.log" 2>&1; then
    bad "CT_C_BOUNDARY=allow cannot weaken an explicit strict manifest"
else
    ok "CT_C_BOUNDARY=allow cannot weaken an explicit strict manifest"
fi

echo "== without a manifest the environment still applies =="
p2="$work/nomanifest"
prog "$p2"
if ( cd "$p2" && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
        "$CT" build -I . main.ct -o "$work/nm.bin" --cflags -lm ) >"$work/nm.log" 2>&1; then
    ok "the environment allows a manifest-less build"
else
    bad "the environment allows a manifest-less build" "$(tail -n 2 "$work/nm.log" | tr '\n' ' ')"
fi

echo "== a parent package's allow does not reach a child without a manifest =="
parent="$work/parent"
prog "$parent"
printf 'name = parentpkg\npublisher = ct\nversion = 0.1.0\nns-root = .\nc-boundary = allow\n' >"$parent/ct.pkg"
child="$parent/sub"
prog "$child"
if ( cd "$child" && CT_CORE_DIR="$root/lib/core" \
        "$CT" build -I "$child" main.ct -o "$work/child.bin" --cflags -lm ) >"$work/child.log" 2>&1; then
    bad "a child outside the parent root stays strict" "build succeeded"
else
    ok "a child outside the parent root stays strict"
fi

echo "sh163: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
