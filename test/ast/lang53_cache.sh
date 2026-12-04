#!/usr/bin/env bash
# LANG-53 S4 / E3-12: the keep-set digest belongs in the cache key.
#
# Both `--emit-c` shapes and the default build now prune a product against a
# keep set (`/*@ct-lib*/` tags for the compile-mode single product, the static
# function closure for a user unit). A cached unit therefore may not be reused
# when the run's shape or the whole user source closure changed: the product
# bytes are a function of both.
#
# The fixture is a two-unit project (`main.ct` imports `util.h.ct`). The matrix:
#
#   A5a  add a `println` call to main -> the incremental default build (util is
#        a cache hit) is byte-identical to a clean build; both print the new
#        line and the util unit is not rebuilt (its product is unchanged);
#   A5b  remove it again -> incremental and clean agree again (no stale dead
#        code is reused);
#   A5c  the same matrix for `--emit-c=single` (the shape S2 trims);
#   A5d  the cache key of a unit differs between a default build and an
#        `--emit-c` build in the same outdir: the keep-set digest is part of
#        `cache_key_of`, so the two products cannot be served to each other;
#   A5e  a default build that rewrites a user unit (the S3 private-function
#        trim) stores the trimmed bytes, so the next build is a cache hit:
#        the product's mtime does not move and the dead helper stays gone.
#
# Usage: bash test/ast/lang53_cache.sh <ct-ast>
set -u
ctast=${1:?usage: lang53_cache.sh <ct-ast>}
case "$ctast" in /*) ;; *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang53cache.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang53-cache: %s%s\n' "$1" "${2:+: $2}" >&2; }

proj="$work/proj"
mkdir -p "$proj" || exit 1
cat >"$proj/util.h.ct" <<'CT'
pub int util_value(void);

int util_value(void)
{
    return 7;
}
CT
main_one() {
    cat >"$proj/main.ct" <<'CT'
import util;

int main(void)
{
    "one".println();
    printf("%d\n", util_value());
    return 0;
}
CT
}
main_two() {
    cat >"$proj/main.ct" <<'CT'
import util;

int main(void)
{
    "one".println();
    "two".println();
    printf("%d\n", util_value());
    return 0;
}
CT
}
main_one

# compare_products <dirA> <dirB>: every .c/.h/.shim.h must match.
compare_products() {
    a=$1
    b=$2
    diffn=0
    for f in "$a"/*.c "$a"/*.h; do
        [ -f "$f" ] || continue
        base=$(basename "$f")
        if [ ! -f "$b/$base" ]; then
            bad "products: $base missing from the clean build"
            diffn=1
            continue
        fi
        if ! cmp -s "$f" "$b/$base"; then
            bad "products: $base differs (incremental vs clean)"
            diffn=1
        fi
    done
    [ "$diffn" -eq 0 ] && return 0
    return 1
}

# ---- A5a/A5b: default build matrix --------------------------------------
inc="$work/default-inc"
clean="$work/default-clean"
mkdir -p "$inc" "$clean"
"$ctast" build --outdir "$inc" -I "$proj" "$proj/main.ct" -o "$inc/prog" \
    >"$work/default0.log" 2>&1 || bad "A5 default first build" "$(tail -n 2 "$work/default0.log")"
main_two
"$ctast" build --outdir "$inc" -I "$proj" "$proj/main.ct" -o "$inc/prog" \
    >"$work/default1.log" 2>&1 || bad "A5a default incremental build" "$(tail -n 2 "$work/default1.log")"
"$ctast" build --outdir "$clean" -I "$proj" "$proj/main.ct" -o "$clean/prog" \
    >"$work/default2.log" 2>&1 || bad "A5a default clean build" "$(tail -n 2 "$work/default2.log")"
if compare_products "$inc" "$clean"; then
    ok "A5a default: adding a println keeps incremental == clean"
fi
got=$("$inc/prog" 2>&1)
if [ "$got" = "$(printf 'one\ntwo\n7')" ]; then
    ok "A5a default: the changed program prints the new line"
else
    bad "A5a default: the changed program prints the new line" "got '$got'"
fi
main_one
"$ctast" build --outdir "$inc" -I "$proj" "$proj/main.ct" -o "$inc/prog" \
    >"$work/default3.log" 2>&1 || bad "A5b default incremental build" "$(tail -n 2 "$work/default3.log")"
rm -rf "$clean"; mkdir -p "$clean"
"$ctast" build --outdir "$clean" -I "$proj" "$proj/main.ct" -o "$clean/prog" \
    >"$work/default4.log" 2>&1 || bad "A5b default clean build" "$(tail -n 2 "$work/default4.log")"
if compare_products "$inc" "$clean"; then
    ok "A5b default: removing the println keeps incremental == clean"
fi

# ---- A5c: --emit-c=single matrix ----------------------------------------
einc="$work/ec-inc"
eclean="$work/ec-clean"
mkdir -p "$einc" "$eclean"
main_one
"$ctast" build --emit-c=single -I "$proj" "$proj/main.ct" -o "$einc" \
    >"$work/ec0.log" 2>&1 || bad "A5c single first build" "$(tail -n 2 "$work/ec0.log")"
main_two
"$ctast" build --emit-c=single -I "$proj" "$proj/main.ct" -o "$einc" \
    >"$work/ec1.log" 2>&1 || bad "A5c single incremental build" "$(tail -n 2 "$work/ec1.log")"
"$ctast" build --emit-c=single -I "$proj" "$proj/main.ct" -o "$eclean" \
    >"$work/ec2.log" 2>&1 || bad "A5c single clean build" "$(tail -n 2 "$work/ec2.log")"
if cmp -s "$einc/main.c" "$eclean/main.c"; then
    ok "A5c single: adding a println keeps incremental == clean"
else
    bad "A5c single: adding a println keeps incremental == clean"
fi
main_one
"$ctast" build --emit-c=single -I "$proj" "$proj/main.ct" -o "$einc" \
    >"$work/ec3.log" 2>&1 || bad "A5c single incremental build" "$(tail -n 2 "$work/ec3.log")"
rm -rf "$eclean"; mkdir -p "$eclean"
"$ctast" build --emit-c=single -I "$proj" "$proj/main.ct" -o "$eclean" \
    >"$work/ec4.log" 2>&1 || bad "A5c single clean build" "$(tail -n 2 "$work/ec4.log")"
if cmp -s "$einc/main.c" "$eclean/main.c"; then
    ok "A5c single: removing the println keeps incremental == clean"
else
    bad "A5c single: removing the println keeps incremental == clean"
fi

# ---- A5d: the shape's keep-set digest is in the key ----------------------
mode="$work/mode"
mkdir -p "$mode"
"$ctast" build --outdir "$mode" -I "$proj" "$proj/main.ct" -o "$mode/prog" \
    >"$work/mode0.log" 2>&1 || bad "A5d default build" "$(tail -n 2 "$work/mode0.log")"
k_default=$(head -n 1 "$mode/.ctcache/main.c.key" 2>/dev/null)
"$ctast" build --emit-c=multi -I "$proj" "$proj/main.ct" -o "$mode" \
    >"$work/mode1.log" 2>&1 || bad "A5d --emit-c build" "$(tail -n 2 "$work/mode1.log")"
k_emit=$(head -n 1 "$mode/.ctcache/main.c.key" 2>/dev/null)
if [ -z "$k_default" ] || [ -z "$k_emit" ]; then
    bad "A5d cache key is readable" "a .key file is missing"
elif [ "$k_default" = "$k_emit" ]; then
    bad "A5d keep-set digest separates the two shapes" \
        "the default and --emit-c builds share one key"
else
    ok "A5d keep-set digest separates the two shapes"
fi

# ---- A5e: the trimmed unit is a cache hit on the next build --------------
# The S3 trim rewrites a user unit in place. If the key file still records the
# pre-trim bytes, every build misses and rewrites the product. Pin the product
# to a fixed old mtime: a hit leaves it alone, a miss moves it.
hit="$work/hit-inc"
mkdir -p "$hit"
cat >"$proj/util.h.ct" <<'CT'
pub int util_value(void);

static int util_dead(void)
{
    return 99;
}

int util_value(void)
{
    return 7;
}
CT
main_one
if ! "$ctast" build --outdir "$hit" -I "$proj" "$proj/main.ct" -o "$hit/prog" \
        >"$work/hit0.log" 2>&1; then
    bad "A5e default first build" "$(tail -n 2 "$work/hit0.log")"
else
    if grep -q '\butil_dead\b' "$hit/util.c"; then
        bad "A5e the dead private helper is trimmed" "util_dead still in util.c"
    else
        ok "A5e the dead private helper is trimmed"
    fi
    mtime_of() {
        if stat -c %Y "$1" 2>/dev/null; then :
        else stat -f %m "$1" 2>/dev/null || echo 0; fi
    }
    touch -t 200001010000 "$hit/util.c"
    before=$(mtime_of "$hit/util.c")
    if ! "$ctast" build --outdir "$hit" -I "$proj" "$proj/main.ct" -o "$hit/prog" \
            >"$work/hit1.log" 2>&1; then
        bad "A5e default warm build" "$(tail -n 2 "$work/hit1.log")"
    elif [ "$(mtime_of "$hit/util.c")" = "$before" ]; then
        ok "A5e the trimmed unit is a cache hit on the next build"
    else
        bad "A5e the trimmed unit is a cache hit on the next build" \
            "util.c was rewritten (key/digest mismatch)"
    fi
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'lang53-cache: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'lang53-cache: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
