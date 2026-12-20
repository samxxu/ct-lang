#!/usr/bin/env bash
# SH-187: PkgStore copy loop must surface a source read error (ferror).
# Usage: bash test/ast/sh187_pkgstore_ferror.sh <ct-ast>
set -u
CT=${1:?usage: sh187_pkgstore_ferror.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh187.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/gen" "$work/srcdir"
: > "$work/srcdir/file"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$work/gen" >"$work/emit.log" 2>&1; then
    echo "FAIL sh187: cannot emit compiler C" >&2; sed -n '1,3p' "$work/emit.log" >&2; exit 1
fi
cat > "$work/probe.c" <<'C'
#include <stdio.h>
#include <unistd.h>
#include "PkgStore.h"

int main(int argc, char **argv)
{
    int rc;
    if (argc < 3) return 2;
    rc = ct_pkg_PkgStoreNs_pkgo_copy_file(0, argv[1], argv[2]);
    if (rc == 0) { fprintf(stderr, "FAIL sh187: read error reported as success\n"); return 1; }
    if (access(argv[2], F_OK) == 0) { fprintf(stderr, "FAIL sh187: truncated destination remains\n"); return 1; }
    puts("ok   sh187 read error returns non-zero and leaves no destination");
    return 0;
}
C
# Link the generated compiler units except its entry point.
cc -std=c99 -D_DEFAULT_SOURCE -I "$work/gen" -I lib/core "$work/probe.c" \
   $(find "$work/gen" -name '*.c' ! -name main.c | sort) \
   -o "$work/probe" >"$work/cc.log" 2>&1 || {
    echo "FAIL sh187: probe compile failed" >&2; sed -n '1,5p' "$work/cc.log" >&2; exit 1; }
"$work/probe" "$work/srcdir" "$work/dst"
