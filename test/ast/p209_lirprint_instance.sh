#!/bin/sh
# SH-209 DG-09 (4th slice): the LIR printer owns the range-initialiser cursor.
#
# `emit/LirPrint.type.ct` used to keep the range-initialiser's current slot
# index in a file-scope mutable global (`static int g_lir_range_k;`), written
# once per element by `LirExprLeaf::expr_10` and read by the `$` placeholder
# (`LE_RANGEK`). The slice moves the cursor to `LirPrinter.k` (the printer is
# already a caller-owned stack value, so no `get()` accessor is needed) and both
# ends reach it as `self->p->k` -- pure instance state, no `static` entry
# (D-116: no `static` method called through an instance handle).
#
# The probe has two halves:
#   * the static shape (tools/lirprint_instance_check.py): no `g_*` file-scope
#     data global in the unit, the retired name only in comments, an int cursor
#     on `struct LirPrinter`, and the writer/reader arms reaching it;
#   * the behaviour the cursor drives: every range-initialiser fixture in
#     `test/ast` and `test/cases` emits byte-identical C to the frozen seed's
#     compiler (the slice is a data-move, not a re-spelling), the emitted
#     programme still runs to its pinned output, and the compiler's own emitted
#     `LirPrint.c` carries the field instead of the global.
#
# `check-ast.sh` runs it after the compiler it just built (gate 8).
#
# Usage: sh test/ast/p209_lirprint_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209lirprint.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/lirprint_instance: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/lirprint_instance_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (global, prefixed reach, missing field, lost writer, lost reader)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/lirprint_instance_check.py --check >"$work/check.out" 2>&1; then
    ok "LirPrinter range cursor ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "LirPrinter range cursor" "$(sed -n '1,8p' "$work/check.out")"
fi

# --- the emitted compiler: the cursor is a field, the global is gone ---------
src="$root/bootstrap/ct-ast/LirPrint.c"
hdr="$root/bootstrap/ct-ast/LirPrint.h"
if [ ! -f "$src" ] || [ ! -f "$hdr" ]; then
    bad "emitted printer unit" "bootstrap/ct-ast/LirPrint.{c,h} is missing"
elif grep -q 'g_lir_range_k' "$src" "$hdr"; then
    bad "emitted printer unit" "$(grep -n 'g_lir_range_k' "$src" "$hdr" | head -3)"
elif ! grep -q 'int k;' "$hdr"; then
    bad "emitted printer unit" "$(grep -n 'struct ct_emit_LirPrinter {\|int k;' "$hdr" | head -3)"
elif ! grep -q '\->_p->k = k;\|_self->p->k' "$src"; then
    bad "emitted printer unit" \
        "$(grep -n '_self->p->k\|\->_p->k = k' "$src" | head -3)"
else
    ok 'emitted printer unit: int k on the printer, self->p->k at both ends, no global'
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_lirprint_instance: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# The oracle is the frozen seed's compiler: the slice moves data, it must not
# move a byte of any programme that uses a range initialiser.
seedct="$work/seed-ct-ast"
if sh selfhost/seed-ct.sh build "$seedct" >"$work/seedct.out" 2>&1; then
    same=0
    diffn=0
    # `test/cases` is the C-interop corpus; test/run.sh opens the boundary for
    # it through the same allow the gates use.
    for f in test/ast/109_range_init_basic/*.ct \
             test/ast/11[0-9]_*/*.ct; do
        [ -f "$f" ] || continue
        b=$(echo "$f" | tr '/ ' '__')
        "$ct" --emit-c "$f" -o "$work/$b.c" >"$work/$b.out" 2>&1 || {
            bad "range fixture emits" "$f: $(head -2 "$work/$b.out")"; continue; }
        "$seedct" --emit-c "$f" -o "$work/$b.seed.c" >"$work/$b.seed.out" 2>&1 || {
            bad "range fixture emits (seed)" "$f: $(head -2 "$work/$b.seed.out")"; continue; }
        if cmp -s "$work/$b.c" "$work/$b.seed.c"; then
            same=$((same + 1))
        else
            diffn=$((diffn + 1))
            bad "range fixture bytes" "$f: emitted C differs from the seed compiler"
        fi
    done
    n=0
    diffc=0
    for f in test/cases/*.ct; do
        CT_C_BOUNDARY=allow "$ct" --emit-c "$f" -o "$work/case.c" \
            >"$work/case.out" 2>&1 || {
            bad "test/cases emits" "$f: $(head -2 "$work/case.out")"; continue; }
        CT_C_BOUNDARY=allow "$seedct" --emit-c "$f" -o "$work/case.seed.c" \
            >"$work/case.seed.out" 2>&1 || {
            bad "test/cases emits (seed)" "$f: $(head -2 "$work/case.seed.out")"; continue; }
        if cmp -s "$work/case.c" "$work/case.seed.c"; then
            n=$((n + 1))
        else
            diffc=$((diffc + 1))
            bad "test/cases bytes" "$f: emitted C differs from the seed compiler"
        fi
    done
    [ "$diffc" -eq 0 ] && ok "test/cases byte-identical to the seed compiler ($n files)"
    [ "$diffn" -eq 0 ] && ok "range fixtures byte-identical to the seed compiler ($same files)"
else
    bad "building the oracle ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seedct.out")"
fi

# The 109 fixture end to end: the expansion prints its pinned table.
if "$ct" --emit-c test/ast/109_range_init_basic/prog.ct -o "$work/r109.c" >"$work/r109.out" 2>&1 \
   && cc -std=c99 -o "$work/r109" "$work/r109.c" >"$work/r109.cc" 2>&1 \
   && "$work/r109" >"$work/r109.run" 2>&1 \
   && cmp -s "$work/r109.run" test/ast/109_range_init_basic/prog.expected.out; then
    ok "109 range initialiser runs to its pinned output (13 elements, \$ per slot)"
else
    bad "109 range initialiser" "$(sed -n '1,6p' "$work/r109.cc" "$work/r109.run" 2>/dev/null)"
fi

# Two initialisers in one body: the cursor is per walk, not sticky.
cat >"$work/two.ct" <<'CT'
int main(void)
{
    int a[] = 0..3($ * 10);
    int b[] = 1..4($);
    printf("%d %d %d / %d %d %d\n", a[0], a[1], a[2], b[0], b[1], b[2]);
    return 0;
}
CT
if "$ct" --emit-c "$work/two.ct" -o "$work/two.c" >"$work/two.out" 2>&1 \
   && grep -Fq '{ (((int)0) * 10), (((int)1) * 10), (((int)2) * 10) }' "$work/two.c" \
   && grep -Fq '{ ((int)1), ((int)2), ((int)3) }' "$work/two.c" \
   && cc -std=c99 -o "$work/two" "$work/two.c" >"$work/two.cc" 2>&1 \
   && [ "$("$work/two")" = "0 10 20 / 1 2 3" ]; then
    ok "two range initialisers in one body (each walk numbers its own slots)"
else
    bad "two range initialisers" "$(sed -n '1,6p' "$work/two.out" "$work/two.cc" 2>/dev/null)"
fi

[ "$fail" -eq 0 ] && echo "p209_lirprint_instance: OK"
exit "$fail"
