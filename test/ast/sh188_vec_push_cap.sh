#!/usr/bin/env bash
# SH-188: Vec::push at cap 2^30 must return 0, not double past INT_MAX.
# Usage: bash test/ast/sh188_vec_push_cap.sh <ct-ast>
set -u
CT=${1:?usage: sh188_vec_push_cap.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh188.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh188: cannot emit compiler C" >&2; sed -n '1,3p' "$work/emit.log" >&2; exit 1
fi
cat > "$work/probe.c" <<'C'
#include <stdio.h>
#include <stdlib.h>
#include "ct_runtime.h"

int main(void)
{
    struct Vec_int v;
    struct Buf b;
    int *data = (int *)malloc(sizeof(int));
    int rc;
    if (!data) return 2;
    data[0] = 1;
    b.refs = 1;
    b.len = 1073741824;
    b.cap = 1073741824;
    b.data = data;
    v.h = &b;
    rc = ct_Vec_int_push(&v, 7);
    if (rc != 0) {
        fprintf(stderr, "FAIL sh188: push at cap 2^30 returned %d\n", rc);
        return 1;
    }
    if (b.cap != 1073741824 || b.len != 1073741824) {
        fprintf(stderr, "FAIL sh188: oversized push mutated the vector\n");
        return 1;
    }
    free(data);
    puts("ok   sh188 Vec::push refuses cap 2^30");
    return 0;
}
C
cc -std=c99 -D_DEFAULT_SOURCE -I "$work/gen" "$work/probe.c" "$work/gen/ct_runtime.c" \
   -o "$work/probe" >"$work/cc.log" 2>&1 || {
    echo "FAIL sh188: probe compile failed" >&2; sed -n '1,5p' "$work/cc.log" >&2; exit 1; }
"$work/probe"
