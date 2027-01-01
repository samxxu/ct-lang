#!/bin/sh
# LANG-77 / D-104 M3: `struct lir_Lstmt` is the flagship payload ADT
# (`LStmtBody`); target <= 136 B (from 248 B). The frozen seed header is the
# shipped layout, so measuring it pins the A2 assertion.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang77size.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cat >"$work/size.c" <<'C'
#include <stdio.h>
#include "LModuleTypes.h"
int main(void)
{
    printf("%zu %zu\n", sizeof(struct lir_Lstmt), sizeof(struct lir_LDeclData));
    return 0;
}
C
if ! "${CC:-cc}" -std=c99 -I "$root/bootstrap/ct-ast" "$work/size.c" -o "$work/size" >"$work/cc.log" 2>&1; then
    echo "FAIL lang77/lstmt-size: probe build: $(head -2 "$work/cc.log" | tr '\n' ' ')" >&2
    exit 1
fi
set -- $("$work/size")
stmt=$1; decl=$2
if [ "$stmt" -le 136 ]; then
    echo "OK lang77/lstmt-size (Lstmt=$stmt <= 136, LDeclData=$decl)"
    exit 0
fi
echo "FAIL lang77/lstmt-size: Lstmt=$stmt > 136" >&2
exit 1
