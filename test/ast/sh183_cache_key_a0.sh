#!/usr/bin/env bash
# SH-183: the cache key must not be truncated at a path containing " A0".
# Usage: bash test/ast/sh183_cache_key_a0.sh <ct-ast>
set -u
CT=${1:?usage: sh183_cache_key_a0.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh183.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh183: cannot emit compiler C" >&2
    sed -n '1,3p' "$work/emit.log" >&2
    exit 1
fi
mkdir -p "$work/proj A0"
: > "$work/proj A0/app.ct"
cat > "$work/probe.c" <<'C'
#include <stdio.h>
#include <string.h>
#include "Cache.h"

int main(int argc, char **argv)
{
    const char *path = argc > 1 ? argv[1] : "";
    struct build_Cache *c = ct_build_Cache_get();
    char *key = 0;
    int cap = 0;
    int rc;
    if (!c) { fprintf(stderr, "FAIL sh183: cache singleton missing\n"); return 1; }
    rc = c->__build_cacheops_vptr->key(c, path, "imports",
            42ul, 0, 0, 0, "/ns", 0ul, &key, &cap);
    if (rc != 0 || !key) { fprintf(stderr, "FAIL sh183: key rc=%d\n", rc); return 1; }
    if (!strstr(key, "P") || !strstr(key, "proj A0/app.ct S")) {
        fprintf(stderr, "FAIL sh183: path truncated: %.80s\n", key);
        return 1;
    }
    if (!strstr(key, " I") || !strstr(key, " K42")) {
        fprintf(stderr, "FAIL sh183: key suffix lost: %.80s\n", key);
        return 1;
    }
    free(key);
    puts("ok   sh183 cache key keeps path with A0 and all fields");
    return 0;
}
C
cc -std=c99 -D_DEFAULT_SOURCE -I "$work/gen" "$work/probe.c" \
   "$work/gen/Cache.c" "$work/gen/BuildApi.c" "$work/gen/Intern.c" \
   "$work/gen/Pos.c" "$work/gen/Sh.c" "$work/gen/ct_runtime.c" \
   -o "$work/probe" >"$work/cc.log" 2>&1 || {
    echo "FAIL sh183: probe compile failed" >&2; sed -n '1,5p' "$work/cc.log" >&2; exit 1; }
"$work/probe" "$work/proj A0/app.ct"
