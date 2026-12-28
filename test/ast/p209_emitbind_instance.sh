#!/bin/sh
# SH-209 DG-09 (5th slice): the slice-use flag is `EmitModes.slice_used`.
#
# `emit/Emitter.h.ct` used to keep the parser's slice-use flag in a file-scope
# mutable global (`static int *g_slice_used;`, L1 closure note "DG-09 余量收口口径"
# -- one of the five files still holding real state). `EmitBind::bind_flags`
# copied the pointer it was handed into that global, `EmitCfg::shell_ctx_init`
# copied it back out into `WriterContext.slice_used`, and `EmitOps for Emitter`
# read it once more to decide whether the `_ct_slice_*` runtime helpers get
# printed. The value is an option-pointer scalar like every other bound flag, so
# the slice parks it on the existing `EmitModes` group -- the group `bind_flags`
# already writes for `freestanding`, whose `alloc_map` sibling lives in
# `EmitAlloc`. No new type, no new struct, no `get()` accessor, no new
# file-scope global.
#
# The probe has two halves:
#   * the static shape (tools/emitbind_instance_check.py): no `g_*` file-scope
#     data in the unit besides `g_emit` itself, the retired name only in
#     comments, `int *slice_used;` on `struct EmitModes`, and all three ends
#     (bind, writer-context injection, `_ct_slice_*` decision) reaching it;
#   * the behaviour the flag drives: a slice programme still gets the
#     `_ct_slice_*` helpers and runs to its pinned output, the same programme
#     emits byte-identical C to the frozen seed's compiler, a programme without
#     slices still gets no helpers, and the compiler's own emitted `Emitter.c`
#     carries no `emit_g_slice_used`.
#
# `check-ast.sh` runs it after the compiler it just built (gate 9).
#
# Usage: sh test/ast/p209_emitbind_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209emitbind.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/emitbind_instance: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/emitbind_instance_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (field on EmitModes; global, prefixed reach, missing field, lost bind, lost injection, lost decision)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/emitbind_instance_check.py --check >"$work/check.out" 2>&1; then
    ok "slice-use flag on EmitModes ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "slice-use flag on EmitModes" "$(sed -n '1,8p' "$work/check.out")"
fi

# --- the emitted compiler: the flag is a field, the global is gone -----------
src="$root/bootstrap/ct-ast/Emitter.c"
hdr="$root/bootstrap/ct-ast/Emitter.h"
coreh="$root/bootstrap/ct-ast/EmitterCore.h"
if [ ! -f "$src" ] || [ ! -f "$hdr" ] || [ ! -f "$coreh" ]; then
    bad "emitted emitter unit" "bootstrap/ct-ast/Emitter.{c,h} or EmitterCore.h is missing"
elif grep -q 'emit_g_slice_used\|_g_slice_used' "$src" "$hdr" "$coreh"; then
    bad "emitted emitter unit" \
        "$(grep -n 'emit_g_slice_used\|_g_slice_used' "$src" "$hdr" "$coreh" | head -3)"
elif ! grep -q 'slice_used' "$coreh"; then
    bad "emitted emitter unit" \
        "$(grep -n 'struct ct_emit_EmitModes {\|slice_used' "$coreh" | head -3)"
elif ! grep -q 'modes.slice_used = slice_used' "$src"; then
    bad "emitted emitter unit" "$(grep -n 'slice_used' "$src" | head -5)"
else
    ok 'emitted emitter unit: slice_used on EmitModes, bound through g_emit, no global'
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_emitbind_instance: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# The oracle is the frozen seed's compiler: the slice moves a pointer from one
# struct to another, it must not move a byte of emitted C.
seedct="$work/seed-ct-ast"
have_seed=0
if sh selfhost/seed-ct.sh build "$seedct" >"$work/seedct.out" 2>&1; then
    have_seed=1
else
    bad "building the oracle ct-ast from the frozen seed" \
        "$(sed -n '1,4p' "$work/seedct.out")"
fi

# --- the flag is actually set: a slice programme gets the runtime helpers -----
# `T[]` plus an `a[lo..hi]` sub-slice is the one spelling that reaches
# `ps_note_slice`, which is what flips the flag the bind hands over.
cat >"$work/slice.ct" <<'CT'
int main(void)
{
    int a[5] = { 1, 2, 3, 4, 5 };
    int[] s = a[1..4];
    int i;
    for (i = 0; i < s.len; i++) printf("%d\n", s[i]);
    return 0;
}
CT
if "$ct" --emit-c "$work/slice.ct" -o "$work/slice.c" >"$work/slice.out" 2>&1; then
    if grep -q '_ct_slice_range\|struct _ct_slice' "$work/slice.c"; then
        ok "a slice programme still gets the _ct_slice_* runtime helpers"
    else
        bad "slice helpers emitted" "the flag never reached the decision"
    fi
    if cc -std=c99 -o "$work/slice" "$work/slice.c" >"$work/slice.cc" 2>&1 \
       && [ "$("$work/slice" 2>&1)" = "2
3
4" ]; then
        ok "the slice programme runs to its pinned output (2 3 4)"
    else
        bad "slice programme runs" \
            "$(sed -n '1,6p' "$work/slice.cc" 2>/dev/null)"
    fi
else
    bad "slice programme emits" "$(sed -n '1,4p' "$work/slice.out")"
fi

# --- the flag stays clear: no slices, no helpers ------------------------------
cat >"$work/noslice.ct" <<'CT'
int main(void)
{
    int a[3] = { 7, 8, 9 };
    printf("%d\n", a[1]);
    return 0;
}
CT
if "$ct" --emit-c "$work/noslice.ct" -o "$work/noslice.c" >"$work/noslice.out" 2>&1; then
    if grep -q '_ct_slice' "$work/noslice.c"; then
        bad "no-slice programme" "the runtime helpers were printed anyway"
    elif cc -std=c99 -o "$work/noslice" "$work/noslice.c" >"$work/noslice.cc" 2>&1 \
         && [ "$("$work/noslice")" = "8" ]; then
        ok "a programme without slices prints no helpers and still runs (8)"
    else
        bad "no-slice programme runs" "$(sed -n '1,6p' "$work/noslice.cc")"
    fi
else
    bad "no-slice programme emits" "$(sed -n '1,4p' "$work/noslice.out")"
fi

# --- byte-identical to the seed compiler, with and without slices ------------
if [ "$have_seed" -eq 1 ]; then
    same=0
    diffn=0
    for f in "$work/slice.ct" "$work/noslice.ct" test/ast/109_range_init_basic/prog.ct; do
        [ -f "$f" ] || continue
        b=$(echo "$f" | tr '/ ' '__')
        if ! "$ct" --emit-c "$f" -o "$work/$b.c" >"$work/$b.out" 2>&1; then
            bad "fixture emits" "$f: $(head -2 "$work/$b.out")"; continue
        fi
        if ! "$seedct" --emit-c "$f" -o "$work/$b.seed.c" >"$work/$b.seed.out" 2>&1; then
            bad "fixture emits (seed)" "$f: $(head -2 "$work/$b.seed.out")"; continue
        fi
        if cmp -s "$work/$b.c" "$work/$b.seed.c"; then
            same=$((same + 1))
        else
            diffn=$((diffn + 1))
            bad "slice fixture bytes" "$f: emitted C differs from the seed compiler"
        fi
    done
    [ "$diffn" -eq 0 ] && ok "slice / no-slice / range fixtures byte-identical to the seed compiler ($same files)"

    # The whole ast corpus, so a flag that leaked across units would show.
    n=0
    diffc=0
    for f in test/ast/*/prog.ct; do
        [ -f "$f" ] || continue
        b=$(echo "$f" | tr '/ ' '__')
        if ! "$ct" --emit-c "$f" -o "$work/$b.c" >"$work/$b.out" 2>&1; then
            continue    # fixtures that need a boundary / extra flag are covered elsewhere
        fi
        if ! "$seedct" --emit-c "$f" -o "$work/$b.seed.c" >"$work/$b.seed.out" 2>&1; then
            continue
        fi
        if cmp -s "$work/$b.c" "$work/$b.seed.c"; then
            n=$((n + 1))
        else
            diffc=$((diffc + 1))
            bad "test/ast bytes" "$f: emitted C differs from the seed compiler"
        fi
    done
    [ "$diffc" -eq 0 ] && ok "test/ast corpus byte-identical to the seed compiler ($n fixtures)"
fi

[ "$fail" -eq 0 ] && echo "p209_emitbind_instance: OK"
exit "$fail"
