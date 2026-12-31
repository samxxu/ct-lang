#!/usr/bin/env bash
#
# check-abi-quality.sh - ABI-AUDIT A3 (gate 17).
#
# Audits only --lib ABI products (*.abi.c / *.abi.h / archive), separate from
# the ordinary generated-C gate (D-077/D-080):
#   1. .abi.h declarations only, no private layout/vtable/iface;
#   2. wrapper ownership/error paths (D-055, helper static checks);
#   3. archive/undefined symbols against exact allowlist (D-081/D-082);
#   4. C99 GCC + Clang -Wall -Wextra -Werror compile of consumers;
#   5. C consumer link + run;
#   6. ABI pub emits no .abi.c;
#   7. two-implementation B dispatch (ct_StepObj);
#   8. cross-unit bridge;
#   9. .abi.h/.abi.c determinism (two builds byte-identical);
#  10. scan-refused negative writes no .abi.h/.abi.c/archive.
#
# Usage: bash selfhost/check-abi-quality.sh [ct-ast]
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

ct="${1:-}"
CC="${CC:-cc}"
NM="${NM:-nm}"
allowlist="$root/tools/gates/abi-symbol-allowlist.tsv"
baseline="$root/tools/gates/abi-quality-baseline.tsv"
exceptions="$root/tools/gates/abi-exceptions.tsv"
fixtures="$root/test/ast/abi_adapter"

work="$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ctabq.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }

export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow

if [ -z "$ct" ]; then
    ct="$work/ct-ast"
    if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
            sh "$root/selfhost/seed-ct.sh" build "$ct" >"$work/build.log" 2>&1; then
        echo "check-abi-quality: FAIL (frozen seed did not build)" >&2
        sed 's/^/    /' "$work/build.log" >&2
        exit 2
    fi
else
    case "$ct" in
        /*) ;;
        *) ct="$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct")" ;;
    esac
fi
[ -x "$ct" ] || { echo "check-abi-quality: FAIL (not executable: $ct)" >&2; exit 2; }

cc_family() {
    v="$("$1" --version 2>&1 || true)"
    case "$v" in
        *clang*|*Clang*) echo clang ;;
        *GCC*|*gcc*|*"Free Software Foundation"*) echo gcc ;;
        *) echo unknown ;;
    esac
}

primary_family="$(cc_family "$CC")"
compilers=("$CC:$primary_family")
find_other_cc() {
    want="$1"
    for d in $(printf '%s' "${PATH:-/usr/bin:/bin}" | tr ':' ' '); do
        [ -d "$d" ] || continue
        for cand in "$d/$want" "$d/$want"-[0-9]*; do
            [ -f "$cand" ] && [ -x "$cand" ] || continue
            fam="$(cc_family "$cand")"
            if [ "$fam" = "$want" ]; then
                printf '%s' "$cand"
                return 0
            fi
        done
    done
    return 1
}
if [ "$primary_family" = clang ]; then
    other_want=gcc
elif [ "$primary_family" = gcc ]; then
    other_want=clang
else
    other_want=""
fi
if [ -n "$other_want" ]; then
    other_cc="$(find_other_cc "$other_want" || true)"
    if [ -n "$other_cc" ]; then
        compilers+=("$other_cc:$other_want")
    fi
fi

build_fixture() { # <name> <outdir>
    mkdir -p "$2" || return 1
    ( cd "$fixtures/$1" && "$ct" build --lib -I lib lib/x.h.ct \
        --outdir "$2" ) >"$work/build-$1.log" 2>&1
}

echo "== build ABI fixtures =="
for f in a b only pub xunit; do
    if build_fixture "$f" "$work/$f"; then
        ok "$f: --lib build"
    else
        bad "$f: --lib build" "$(tail -n 2 "$work/build-$f.log" | tr '\n' ' ')"
    fi
done

echo
echo "== static ABI assertions (allowlist/ownership/header/archive) =="
for f in a b only pub xunit; do
    extra=""
    [ "$f" = pub ] && extra="--expect-no-source"
    if python3 tools/gates/abi-quality-check.py --fixture "$f" \
            --outdir "$work/$f" --allowlist "$allowlist" \
            --baseline "$baseline" --exceptions "$exceptions" $extra \
            >"$work/check-$f.log" 2>&1; then
        ok "$f: abi-quality-check"
    else
        bad "$f: abi-quality-check" \
            "$(grep -m2 '^FAIL' "$work/check-$f.log" | tr '\n' ' ')"
    fi
done

echo
echo "== C99 GCC/Clang -Wall -Wextra -Werror + C consumers =="
for entry in "${compilers[@]}"; do
    ccc="${entry%%:*}"
    fam="${entry##*:}"
    for f in a b only pub xunit; do
        if [ ! -f "$work/$f/x.abi.h" ]; then
            bad "$fam/$f: .abi.h present" "missing"
            continue
        fi
        if [ -f "$work/$f/x.abi.c" ]; then
            if "$ccc" -std=c99 -Wall -Wextra -Werror -I "$work/$f" \
                    -c "$work/$f/x.abi.c" -o "$work/$f/abi-check.o" \
                    >"$work/cc-$fam-$f.log" 2>&1; then
                ok "$fam/$f: .abi.c compiles -Wall -Wextra -Werror"
            else
                bad "$fam/$f: .abi.c compiles -Wall -Wextra -Werror" \
                    "$(head -n 2 "$work/cc-$fam-$f.log" | tr '\n' ' ')"
            fi
        fi
        if "$ccc" -std=c99 -Wall -Wextra -Werror -I "$work/$f" \
                "$fixtures/$f/consumer.c" "$work/$f/libx.a" \
                -o "$work/$f/consumer-$fam" >"$work/consumer-cc-$fam-$f.log" 2>&1; then
            ok "$fam/$f: C consumer compiles/links"
        else
            bad "$fam/$f: C consumer compiles/links" \
                "$(head -n 2 "$work/consumer-cc-$fam-$f.log" | tr '\n' ' ')"
            continue
        fi
        case "$f" in
            a|only) want="12" ;;
            b) want="12 15" ;;
            pub) want="9" ;;
            xunit) want="4" ;;
        esac
        got="$("$work/$f/consumer-$fam" 2>"$work/run-$fam-$f.err")"
        if [ "$got" = "$want" ]; then
            ok "$fam/$f: C consumer runs ($got)"
        else
            bad "$fam/$f: C consumer runs" "expected '$want', got '$got'"
        fi
    done
done

echo
echo "== determinism + cross-unit bridge + ABI-pub =="
if build_fixture a "$work/a2" && \
   cmp -s "$work/a/x.abi.h" "$work/a2/x.abi.h" && \
   cmp -s "$work/a/x.abi.c" "$work/a2/x.abi.c"; then
    ok "a: two builds byte-identical (.abi.h/.abi.c)"
else
    bad "a: two builds byte-identical" "differs"
fi
if [ -f "$work/xunit/impl.c" ] && \
   grep -q 'ct_abi_bridge_C_get' "$work/xunit/impl.c" && \
   grep -q 'ct_abi_bridge_C_get' "$work/xunit/x.abi.c"; then
    ok "xunit: bridge defined in implementation unit and extern in .abi.c"
else
    bad "xunit: bridge lives in the implementation unit" "missing"
fi
if [ ! -f "$work/pub/x.abi.c" ]; then
    ok "pub: ABI pub fixture emits no .abi.c"
else
    bad "pub: ABI pub fixture emits no .abi.c" "x.abi.c present"
fi

echo
echo "== negative: scan refusal writes no ABI products =="
neg_case() { # <name> <want> <source>
    name=$1; want=$2; src=$3
    d="$work/neg-$name"
    mkdir -p "$d/lib"
    printf '%s\n' "$src" >"$d/lib/x.h.ct"
    if ( cd "$d" && "$ct" build --lib -I lib lib/x.h.ct --outdir "$d/out" ) \
            >"$d/log" 2>&1; then
        bad "neg-$name: refused" "unexpected success"
    elif grep -qF "$want" "$d/log"; then
        if find "$d" \( -name '*.abi.h' -o -name '*.abi.c' -o -name '*.a' \) \
                | grep -q .; then
            bad "neg-$name: no product before scan succeeds" "leftover artifact"
        else
            ok "neg-$name: refused and wrote no .abi.h/.abi.c/archive"
        fi
    else
        bad "neg-$name: expected '$want'" \
            "$(grep 'error:' "$d/log" | head -n 2 | tr '\n' ' ')"
    fi
}
neg_case iface "trait value" 'pub trait T { int m(int n); }
pub struct S { pub int n; }
impl T for S { int m(int n) { return n; } }
impl S { ABI int bad(T t) { return 0; } }
pub int answer(void) { return 0; }'
neg_case byval "by-value struct" 'pub struct B { pub int n; }
pub struct C { pub int n; }
impl B { ABI int bad(C c) { return 0; } }
pub int answer(void) { return 0; }'

echo
if [ "$fail" -eq 0 ]; then
    printf 'abi-quality: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'abi-quality: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
