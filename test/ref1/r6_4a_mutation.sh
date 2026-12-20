#!/bin/sh
# test/ref1/r6_4a_mutation.sh - D-047 §4 A5 mutation probe (R6-4a).
#
# The single-decision claim is only real if one edit to the *shared* table
# changes both C-production paths. The probe mutates one arm of
# `own_ret_place_decide` (`OWN_PK_PLACE` 1 -> 0), rebuilds the compiler from
# the mutated source, and runs the same unsafe-return fixture twice:
#
#   * `--ir=off`: the AST emit path must reject it;
#   * default (`--ir=on` in compile mode): the LIR seam must reject it too.
#
# Clean compiler: both reject. Mutated compiler: both accept (the mutation is
# observable on both sides, so neither path keeps a private decision table).
#
# Usage: sh test/ref1/r6_4a_mutation.sh [ct-ast-binary]
# Exit: 0 the mutation shows on both paths, 1 any expected difference missing, 2 setup.
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
TMPDIR="${TMPDIR:-$root/.temp/tmp}"
mkdir -p "$TMPDIR" || exit 1
export TMPDIR
export CT_CORE_DIR="$root/lib/core"

work=$(mktemp -d "$TMPDIR/r64a-mut.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s%s\n' "$1" "${2:+: $2}" >&2; }

fixture=test/ast/lang36/ret_deref_copy.ct
[ -f "$fixture" ] || { echo "r6_4a_mutation: missing $fixture" >&2; exit 2; }

if [ -n "${1:-}" ]; then
    clean=$1
    [ -x "$clean" ] || { echo "r6_4a_mutation: not executable: $clean" >&2; exit 2; }
else
    sh selfhost/seed-ct.sh build "$work/clean" || exit 2
    clean="$work/clean"
fi

# 1. clean compiler rejects on both paths.
if "$clean" compile --ir=off "$fixture" -o "$work/ast.c" >"$work/ast.log" 2>&1; then
    bad "clean --ir=off rejects the stored-place return"
else
    ok "clean --ir=off rejects the stored-place return"
fi
if "$clean" compile --ir=on "$fixture" -o "$work/lir.c" >"$work/lir.log" 2>&1; then
    bad "clean --ir=on rejects the stored-place return"
else
    ok "clean --ir=on rejects the stored-place return"
fi

# 2. mutate the shared arm and rebuild.
cp -R selfhost/ct-ast "$work/src" || exit 2
python3 - "$work/src/semantics/OwnershipPlanner.type.ct" <<'PY' || exit 2
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = "OwnPlaceKind.OWN_PK_PLACE() => { return 1; }"
new = "OwnPlaceKind.OWN_PK_PLACE() => { return 0; }"
if old not in s:
    print("r6_4a_mutation: shared arm not found", file=sys.stderr)
    sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PY
sh selfhost/seed-ct.sh build "$work/seed" || exit 2
mkdir -p "$work/out"
if ! "$work/seed" build --emit-c -I "$work/src" "$work/src/main.ct" -o "$work/out" \
        >"$work/emit.log" 2>&1; then
    echo "r6_4a_mutation: the mutated compiler did not emit" >&2
    exit 2
fi
if ! cc -std=c99 -D_DEFAULT_SOURCE "$work"/out/*.c -o "$work/mut" 2>"$work/cc.log"; then
    echo "r6_4a_mutation: the mutated compiler did not build" >&2
    exit 2
fi

if "$work/mut" compile --ir=off "$fixture" -o "$work/ast-mut.c" >"$work/ast-mut.log" 2>&1; then
    ok "mutated --ir=off accepts (AST decision changed)"
else
    bad "mutated --ir=off accepts (AST decision changed)" "$(head -1 "$work/ast-mut.log")"
fi
if "$work/mut" compile --ir=on "$fixture" -o "$work/lir-mut.c" >"$work/lir-mut.log" 2>&1; then
    ok "mutated --ir=on accepts (LIR decision changed)"
else
    bad "mutated --ir=on accepts (LIR decision changed)" "$(head -1 "$work/lir-mut.log")"
fi

printf '\nr6_4a_mutation: %s\n' "$([ "$fail" -eq 0 ] && echo OK || echo FAIL)"
[ "$fail" -eq 0 ]
