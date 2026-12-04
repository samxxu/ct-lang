#!/usr/bin/env bash
# LANG-53 S3 / E3-11: user-unit DCE in the self-consumption products.
#
# The fixture (`test/ast/lang53_dce/prog.ct`) has one helper per root kind:
#
#   live_private   called by main                 -> kept
#   ptr_target     address taken by main          -> kept
#   pub_entry      non-static (pub) surface       -> kept
#   raw_live /
#   raw_dead       copied C inside a raw block    -> kept (opaque to the trim)
#   Widget.live    dispatched method              -> kept
#   dead_private   static, never named            -> dropped
#   Widget.dead    static method, never named     -> dropped
#
# The trim runs on both `--emit-c` shapes and on the default `ct build`
# product: a private function survives only when a kept item names it. The
# checks are per shape:
#
#   A4a  dead_private / Widget.dead are absent from the generated user C;
#   A4b  live_private / ptr_target / pub_entry / raw_live / raw_dead /
#        Widget.live are present;
#   A4c  the product builds warning-free and prints the expected line;
#   A4d  a second build into the same outdir is byte-identical (the per-unit
#        cache makes the pass idempotent);
#   A4e  the internal `/*@ct-keep*/` raw-block tags never reach the product:
#        they are trim metadata, not user-visible C.
#
# Usage: bash test/ast/lang53_dce.sh <ct-ast>
set -u
ctast=${1:?usage: lang53_dce.sh <ct-ast>}
case "$ctast" in /*) ;; *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang53dce.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cc=${CC:-cc}
src="$root/test/ast/lang53_dce/prog.ct"
want="5 2 7 4"
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang53-dce: %s%s\n' "$1" "${2:+: $2}" >&2; }

# check_symbols <label> <product.c>
check_symbols() {
    label=$1
    f=$2
    missing=
    for sym in ct_live_private ct_ptr_target ct_pub_entry ct_Widget_live raw_live raw_dead; do
        grep -q "\b$sym\b" "$f" || missing="$missing $sym"
    done
    if [ -z "$missing" ]; then
        ok "A4b $label: kept roots present"
    else
        bad "A4b $label: kept roots present" "missing:$missing"
    fi
    dead=
    for sym in ct_dead_private ct_Widget_dead; do
        grep -q "\b$sym\b" "$f" && dead="$dead $sym"
    done
    if [ -z "$dead" ]; then
        ok "A4a $label: unreachable private functions/methods dropped"
    else
        bad "A4a $label: unreachable private functions/methods dropped" "still:$dead"
    fi
    if grep -q '@ct-keep' "$f" || grep -q '@ct-endkeep' "$f"; then
        bad "A4e $label: internal keep tags stripped from the product" \
            "$(grep -c '@ct-keep' "$f") tag line(s)"
    else
        ok "A4e $label: internal keep tags stripped from the product"
    fi
}

# compile_and_run <label> <dir> <product.c>
compile_and_run() {
    label=$1
    dir=$2
    f=$3
    if ! "$cc" -std=c99 -Wall -Wextra -I "$root/lib/core" -I "$dir" \
            "$f" -o "$dir/prog.bin" >"$dir/cc.log" 2>&1; then
        # a single product carries its runtime; multi needs ct_runtime.c
        if ! "$cc" -std=c99 -Wall -Wextra -I "$root/lib/core" -I "$dir" \
                "$f" "$dir/ct_runtime.c" -o "$dir/prog.bin" >"$dir/cc.log" 2>&1; then
            bad "A4c $label: product builds warning-free" \
                "$(head -n 3 "$dir/cc.log" | tr '\n' ' ')"
            return
        fi
    fi
    if ! "$dir/prog.bin" >"$dir/out" 2>"$dir/err"; then
        bad "A4c $label: product exits 0" "exit $?"
    elif [ "$(cat "$dir/out")" = "$want" ]; then
        ok "A4c $label: product prints '$want'"
    else
        bad "A4c $label: product output" "got '$(cat "$dir/out")'"
    fi
}

# ---- both --emit-c shapes -------------------------------------------------
for shape in multi single; do
    dir="$work/$shape"
    mkdir -p "$dir"
    if ! "$ctast" build --emit-c="$shape" "$src" -o "$dir" >"$dir/emit.log" 2>&1; then
        bad "A4 $shape emits" "$(tail -n 2 "$dir/emit.log" | tr '\n' ' ')"
        continue
    fi
    check_symbols "$shape" "$dir/prog.c"
    compile_and_run "$shape" "$dir" "$dir/prog.c"
    # A4d: the same outdir again (cache hit) must not change the product.
    cp "$dir/prog.c" "$dir/first.c"
    if "$ctast" build --emit-c="$shape" "$src" -o "$dir" >"$dir/emit2.log" 2>&1 \
       && cmp -s "$dir/first.c" "$dir/prog.c"; then
        ok "A4d $shape: second build is byte-identical"
    else
        bad "A4d $shape: second build is byte-identical" \
            "$(tail -n 1 "$dir/emit2.log" 2>/dev/null)"
    fi
done

# ---- the default `ct build` product --------------------------------------
mkdir -p "$work/default"
if ! "$ctast" build --outdir "$work/default" "$src" -o "$work/default/prog" \
        >"$work/default/emit.log" 2>&1; then
    bad "A4 default build emits" "$(tail -n 2 "$work/default/emit.log" | tr '\n' ' ')"
else
    check_symbols "default" "$work/default/prog.c"
    if "$work/default/prog" >"$work/default/out" 2>"$work/default/err"; then
        if [ "$(cat "$work/default/out")" = "$want" ]; then
            ok "A4c default: executable prints '$want'"
        else
            bad "A4c default: executable output" "got '$(cat "$work/default/out")'"
        fi
    else
        bad "A4c default: executable exits 0" "exit $?"
    fi
    cp "$work/default/prog.c" "$work/default/first.c"
    if "$ctast" build --outdir "$work/default" "$src" -o "$work/default/prog" \
            >"$work/default/emit2.log" 2>&1 \
       && cmp -s "$work/default/first.c" "$work/default/prog.c"; then
        ok "A4d default: second build is byte-identical"
    else
        bad "A4d default: second build is byte-identical"
    fi
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'lang53-dce: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'lang53-dce: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
