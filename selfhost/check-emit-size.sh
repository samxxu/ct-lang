#!/usr/bin/env bash
#
# check-emit-size.sh - TEST-31: generated-C size and reachability budgets (G5).
#
# Three fixtures under test/ast/emit_size/ pin the `--emit-c` product to the
# runtime it actually reaches:
#
#   hello_str   String literal -> println() + release(); the owning-handle path
#   hello_lit   a borrowed Str view of a literal; the runtime floor
#   trait_vtbl  a two-method trait where one struct dispatches one slot and a
#               second struct is never adopted by a value
#
# Every fixture is emitted twice (multi and single), measured in physical lines,
# checked for the dead/live runtime symbols SH-133 names, compiled and run, and
# emitted a second time into another directory to prove determinism.
#
# The budgets are the TEST-31 values after SH-133; they may only go down. A
# budget increase is its own commit with a REV sign-off (TEST-31 §1.3). The
# 2026-12-04 measurement (126 / 28 / 91 / 20 / 3) is pinned in the G5 rows of
# test/codegen-baseline.tsv and these heads leave a small margin above it.
#
# Usage: bash selfhost/check-emit-size.sh [--soft] [outdir] [ct-ast]
#   --soft    report every failure but exit 0 (check-all integration)
#   outdir    work directory (default: a fresh mktemp dir; kept only on failure)
#   ct-ast    compiler binary (default: build the frozen seed)
#
# `--soft` exists for `selfhost/check-all.sh` while the baseline beds in; the
# macOS CI job runs the same script without `--soft`, so a regression there is
# hard.
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

soft=0
work=""
ct=""
for arg in "$@"; do
    case "$arg" in
        --soft) soft=1 ;;
        -*)
            echo "check-emit-size: unknown option: $arg" >&2
            exit 2
            ;;
        *)
            # One positional may be either the work directory or the compiler
            # binary (`check-all` passes only the gate-8 binary). A regular
            # executable file is the compiler; anything else is the work dir.
            if [ -f "$arg" ] && [ -x "$arg" ] && [ -z "$ct" ]; then
                ct="$arg"
            elif [ -z "$work" ]; then
                work="$arg"
            elif [ -z "$ct" ]; then
                ct="$arg"
            else
                echo "check-emit-size: too many arguments: $arg" >&2
                exit 2
            fi
            ;;
    esac
done

CC="${CC:-cc}"
fixtures="$root/test/ast/emit_size"
budget_single_str=140
budget_multi_user=40
budget_multi_rt=110
budget_single_lit=25
budget_multi_lit_rt=10

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() {
    printf 'FAIL %s\n' "$1"
    [ $# -gt 1 ] && printf '     %s\n' "$2"
    fail=$((fail + 1))
}

cleanup=0
if [ -z "$work" ]; then
    work="$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ctemitsize.XXXXXX")" || exit 1
    cleanup=1
fi
mkdir -p "$work" || exit 1

if [ -z "$ct" ]; then
    ct="$work/ct"
    if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
            sh "$root/selfhost/seed-ct.sh" build "$ct" >"$work/build.log" 2>&1; then
        echo "check-emit-size: FAIL (the frozen seed did not build)" >&2
        sed 's/^/    /' "$work/build.log" >&2
        exit 2
    fi
    # The seed is the previous release; a tree that changes the emitter must be
    # judged by a compiler built from the tree, so `check-all` passes the gate-8
    # binary. A direct run still gets a usable compiler.
fi
[ -x "$ct" ] || { echo "check-emit-size: FAIL (not executable: $ct)" >&2; exit 2; }

emit() { # <shape> <fixture> <dirname>
    shape=$1
    src=$2
    dir=$3
    mkdir -p "$dir"
    "$ct" build --emit-c="$shape" "$src" -o "$dir" >"$dir/emit.log" 2>&1
}

lines_of() { wc -l <"$1" | tr -d ' '; }
count_re() { grep -cE "$1" "$2" 2>/dev/null || true; }

# The runtime text of a product: the multi runtime pair, or the single product
# (the user part of a single product cannot carry a `ct_` runtime helper).
runtime_text() { # <shape> <fixture> <dir> <outfile>
    shape=$1; src=$2; dir=$3; out=$4
    base=$(basename "$src" .ct)
    if [ "$shape" = "multi" ]; then
        cat "$dir/ct_runtime.c" >"$out"
    else
        cat "$dir/$base.c" >"$out"
    fi
}

# ---------------------------------------------------------------- emit + size
echo "== emit =="
for f in hello_str hello_lit trait_vtbl; do
    src="$fixtures/$f.ct"
    if [ ! -f "$src" ]; then
        bad "fixture $f" "missing $src"
        continue
    fi
    for shape in multi single; do
        dir="$work/$f-$shape"
        if ! emit "$shape" "$src" "$dir"; then
            bad "emit $f/$shape" "$(tail -n 2 "$dir/emit.log" | tr '\n' ' ')"
        else
            ok "emit $f/$shape"
        fi
    done
done

if [ ! -f "$work/hello_str-single/hello_str.c" ]; then
    printf 'check-emit-size: FAIL (no product to measure)\n' >&2
    [ "$cleanup" = 1 ] && printf 'work: %s\n' "$work" >&2
    exit 1
fi

single_str="$work/hello_str-single/hello_str.c"
multi_user="$work/hello_str-multi/hello_str.c"
multi_rt="$work/hello_str-multi/ct_runtime.c"
single_lit="$work/hello_lit-single/hello_lit.c"
multi_lit_rt="$work/hello_lit-multi/ct_runtime.c"

n=$(lines_of "$single_str")
if [ "$n" -le "$budget_single_str" ]; then
    ok "single hello_str lines <= $budget_single_str ($n)"
else
    bad "single hello_str lines <= $budget_single_str" "$n lines"
fi
n=$(lines_of "$multi_user")
if [ "$n" -le "$budget_multi_user" ]; then
    ok "multi hello_str user <= $budget_multi_user ($n)"
else
    bad "multi hello_str user <= $budget_multi_user" "$n lines"
fi
n=$(lines_of "$multi_rt")
if [ "$n" -le "$budget_multi_rt" ]; then
    ok "multi hello_str runtime <= $budget_multi_rt ($n)"
else
    bad "multi hello_str runtime <= $budget_multi_rt" "$n lines"
fi
n=$(lines_of "$single_lit")
if [ "$n" -le "$budget_single_lit" ]; then
    ok "single hello_lit lines <= $budget_single_lit ($n)"
else
    bad "single hello_lit lines <= $budget_single_lit" "$n lines"
fi
n=$(lines_of "$multi_lit_rt")
if [ "$n" -le "$budget_multi_lit_rt" ]; then
    ok "multi hello_lit runtime <= $budget_multi_lit_rt ($n)"
else
    bad "multi hello_lit runtime <= $budget_multi_lit_rt" "$n lines"
fi

# ---------------------------------------------------------------- symbols
echo
echo "== symbols (hello_str runtime) =="
runtime_text single "$fixtures/hello_str.ct" "$work/hello_str-single" "$work/rt-single.c"
runtime_text multi "$fixtures/hello_str.ct" "$work/hello_str-multi" "$work/rt-multi.c"

# A definition or prototype of a dead helper; the shape is the emitter's.
dead_re='^(static )?(struct (String|Str)|int|void|char \*) ct_String_(len|slice|copy|concat)\('
dead_str='^(static )?(struct (String|Str)|int|void|char \*) ct_Str_byte_index_of\('
for shape in multi single; do
    f="$work/rt-$shape.c"
    n=$(count_re "$dead_re" "$f")
    if [ "$n" -eq 0 ]; then
        ok "$shape dead ct_String_* definitions: 0"
    else
        bad "$shape dead ct_String_* definitions: 0" "$n match(es)"
    fi
    n=$(count_re "$dead_str" "$f")
    if [ "$n" -eq 0 ]; then
        ok "$shape dead ct_Str_byte_index_of: 0"
    else
        bad "$shape dead ct_Str_byte_index_of: 0" "$n match(es)"
    fi
    for sym in ct_String_println ct_String_release ct_String_as_str; do
        n=$(count_re "(^|[^A-Za-z0-9_])$sym\(" "$f")
        if [ "$n" -gt 0 ]; then
            ok "$shape $sym present"
        else
            bad "$shape $sym present" "not found in the runtime"
        fi
    done
done

# ---------------------------------------------------------------- vtable
echo
echo "== vtable (trait_vtbl) =="
tv_single="$work/trait_vtbl-single/trait_vtbl.c"
tv_multi="$work/trait_vtbl-multi/trait_vtbl.c"
if [ ! -f "$tv_single" ] || [ ! -f "$tv_multi" ]; then
    bad "trait_vtbl product" "single or multi product missing"
else
    for f in "$tv_single" "$tv_multi"; do
        label=$([ "$f" = "$tv_single" ] && echo single || echo multi)
        # B is never adopted by a value: its table has no reference and must
        # not be emitted (neither the forward declaration nor the initialiser).
        n=$(grep -c 'ct_B_Animal_vtable' "$f" || true)
        if [ "$n" -eq 0 ]; then
            ok "$label no-dispatch vtable B absent"
        else
            bad "$label no-dispatch vtable B absent" "$n reference(s)"
        fi
        # A dispatches only `speak`; the emitted initialiser may carry that
        # slot and must not carry the undispatched `eat` slot.
        block=$(sed -n '/ct_A_Animal_vtable __attribute__((unused)) = {/,/};/p' "$f")
        if [ -z "$block" ]; then
            bad "$label partial vtable A present" "initialiser not found"
        else
            if printf '%s\n' "$block" | grep -q '\.speak'; then
                ok "$label partial vtable A has the dispatched slot"
            else
                bad "$label partial vtable A has the dispatched slot"
            fi
            if printf '%s\n' "$block" | grep -q '\.eat'; then
                bad "$label partial vtable A omits the undispatched slot"
            else
                ok "$label partial vtable A omits the undispatched slot"
            fi
        fi
    done
fi

# ---------------------------------------------------------------- behaviour
echo
echo "== behaviour =="
run_case() { # <label> <dir> <source> <expected> <shape>
    local label=$1 dir=$2 src=$3 want=$4 shape=$5 base bin got rc
    base=$(basename "$src" .ct)
    bin="$dir/$base.bin"
    if [ "$shape" = "multi" ]; then
        if ! "$CC" -std=c99 -I "$dir" "$dir/$base.c" "$dir/ct_runtime.c" \
                -o "$bin" >"$dir/cc.log" 2>&1; then
            bad "$label: generated C builds" "$(tail -n 3 "$dir/cc.log" | tr '\n' ' ')"
            return
        fi
    else
        if ! "$CC" -std=c99 -I "$dir" "$dir/$base.c" -o "$bin" \
                >"$dir/cc.log" 2>&1; then
            bad "$label: generated C builds" "$(tail -n 3 "$dir/cc.log" | tr '\n' ' ')"
            return
        fi
    fi
    got=$("$bin"); rc=$?
    if [ "$rc" -ne 0 ]; then
        bad "$label: exits 0" "exit $rc"
    elif [ "$got" = "$want" ]; then
        ok "$label: output '$want'"
    else
        bad "$label: output" "want '$want', got '$got'"
    fi
}

for shape in multi single; do
    run_case "hello_str/$shape" "$work/hello_str-$shape" "$fixtures/hello_str.ct" "Hello, Ct!" "$shape"
    run_case "hello_lit/$shape" "$work/hello_lit-$shape" "$fixtures/hello_lit.ct" "hello" "$shape"
done

# ---------------------------------------------------------------- determinism
echo
echo "== determinism =="
det_case() { # <shape> <fixture>
    local shape=$1 src=$2 base a b f name bad_files
    base=$(basename "$src" .ct)
    a="$work/det-a-$base-$shape"; b="$work/det-b-$base-$shape"
    mkdir -p "$a" "$b"
    if ! emit "$shape" "$src" "$a" >/dev/null 2>&1 \
       || ! emit "$shape" "$src" "$b" >/dev/null 2>&1; then
        bad "determinism $base/$shape" "an emission failed"
        return
    fi
    bad_files=0
    for f in "$a"/*; do
        [ -f "$f" ] || continue
        name=$(basename "$f")
        [ -f "$b/$name" ] || { bad "determinism $base/$shape" "missing $name"; bad_files=1; continue; }
        sed -e "s|$a|<OUT>|g" -e "s|$b|<OUT>|g" -e "s|$root|<ROOT>|g" "$f" >"$a/$name.norm"
        sed -e "s|$a|<OUT>|g" -e "s|$b|<OUT>|g" -e "s|$root|<ROOT>|g" "$b/$name" >"$b/$name.norm"
        if ! cmp -s "$a/$name.norm" "$b/$name.norm"; then
            bad "determinism $base/$shape" "$name differs between two directories"
            bad_files=1
        fi
    done
    [ "$bad_files" -eq 0 ] && ok "determinism $base/$shape"
}
for f in hello_str hello_lit trait_vtbl; do
    for shape in multi single; do
        det_case "$shape" "$fixtures/$f.ct"
    done
done

# ---------------------------------------------------------------- verdict
echo
if [ "$fail" -eq 0 ]; then
    printf 'check-emit-size: OK (%d checks)\n' "$pass"
    [ "$cleanup" = 1 ] && rm -rf "$work"
    exit 0
fi
printf 'check-emit-size: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
[ "$cleanup" = 1 ] && printf 'work kept: %s\n' "$work"
if [ "$soft" -eq 1 ]; then
    exit 0
fi
exit 1
