#!/usr/bin/env bash
#
# check-c-quality.sh - BOOT-C-QUALITY B1/B2/B3 + CQ-1 (gate 16).
#
# Scope (D-077): ordinary generated C under bootstrap/ct-ast/**.c|.h,
# excluding *.abi.* and *.shim.* (those belong to check-abi-quality.sh).
#
# Hard:
#   * C99, -Wall -Wextra -Werror compile (C99 is also the frozen seed build);
#   * forbidden APIs (D-085) + strict warning baseline only-down
#     (tools/gates/c-quality-baseline.tsv, keyed file + compiler family + rule);
#   * ASan + UBSan (and LSan where the host supports it) on a generated sample;
#   * CQ-1 soft metrics are reported and ratcheted, never block (D-084).
#
# Usage: bash selfhost/check-c-quality.sh [--report DIR] [ct-ast]
#        bash selfhost/check-c-quality.sh --soft [...]
# The --soft flag only affects CQ-1 warnings (already non-blocking); kept for
# symmetry with the other quality scripts.
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

soft=0
strict_cq=0
report_dir=""
ct=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --soft) soft=1 ;;
        --strict-cq) strict_cq=1 ;;
        --report)
            shift
            report_dir="${1:-}"
            [ -n "$report_dir" ] || { echo "check-c-quality: --report needs DIR" >&2; exit 2; }
            ;;
        --report=*) report_dir="${1#--report=}" ;;
        -*)
            echo "check-c-quality: unknown option: $1" >&2
            exit 2
            ;;
        *) ct="$1" ;;
    esac
    shift
done

CC="${CC:-cc}"
baseline="$root/tools/gates/c-quality-baseline.tsv"
work="$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ctcquality.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }
pass=0

if [ -z "$ct" ]; then
    ct="$work/ct-ast"
    if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
            sh "$root/selfhost/seed-ct.sh" build "$ct" >"$work/build.log" 2>&1; then
        echo "check-c-quality: FAIL (frozen seed did not build)" >&2
        sed 's/^/    /' "$work/build.log" >&2
        exit 2
    fi
fi
[ -x "$ct" ] || { echo "check-c-quality: FAIL (not executable: $ct)" >&2; exit 2; }

# Collect ordinary generated C/H (D-077 §1).
c_files=()
h_files=()
for f in bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h; do
    [ -f "$f" ] || continue
    case "$f" in
        *.abi.c|*.abi.h|*.shim.c|*.shim.h) continue ;;
    esac
    case "$f" in
        *.c) c_files+=("$f") ;;
        *.h) h_files+=("$f") ;;
    esac
done
if [ "${#c_files[@]}" -eq 0 ]; then
    echo "check-c-quality: FAIL (no ordinary generated C found)" >&2
    exit 2
fi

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
# Add one compiler from the other family when available on the host (including
# version-suffixed names such as gcc-16 / clang-18).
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

echo "== C99 -Wall -Wextra -Werror on ordinary generated C =="
for entry in "${compilers[@]}"; do
    cc="${entry%%:*}"
    fam="${entry##*:}"
    if "$cc" -std=c99 -D_DEFAULT_SOURCE -I bootstrap/ct-ast \
            -Wall -Wextra -Werror -fsyntax-only "${c_files[@]}" \
            >"$work/werror-$fam.log" 2>&1; then
        ok "$fam: bootstrap generated C compiles C99 -Wall -Wextra -Werror"
    else
        bad "$fam: bootstrap generated C compiles C99 -Wall -Wextra -Werror" \
            "$(grep -m2 -E 'error:|warning:' "$work/werror-$fam.log" | tr '\n' ' ')"
    fi
done

echo
echo "== forbidden APIs + strict-warning baseline + CQ-1 metrics =="
scan_rc=0
: >"$work/cq.log"
for entry in "${compilers[@]}"; do
    cc="${entry%%:*}"
    fam="${entry##*:}"
    scan_args=(--root "$root" --baseline "$baseline" --cc "$cc" --family "$fam")
    if [ -n "$report_dir" ] && [ "$fam" = "$primary_family" ]; then
        scan_args+=(--report "$report_dir")
    fi
    if [ "$strict_cq" -eq 1 ]; then
        scan_args+=(--strict-cq)
    fi
    if python3 tools/gates/c-quality-scan.py "${scan_args[@]}" \
            >"$work/cq-$fam.log" 2>&1; then
        :
    else
        scan_rc=1
    fi
    cat "$work/cq-$fam.log" >>"$work/cq.log"
done
if [ "$scan_rc" -eq 0 ]; then
    ok "static scan: forbidden API / strict-warning baseline"
else
    bad "static scan: forbidden API / strict-warning baseline" \
        "$(grep -m3 -E 'FAIL|warn' "$work/cq.log" | tr '\n' ' ')"
fi
grep -E 'c-quality-scan:|FAIL |warn ' "$work/cq.log" | head -n 16 | sed 's/^/    /'

echo
echo "== generated C ASan/UBSan sample =="
if "$ct" --c-boundary=allow --emit-c=single examples/01_greeter/greeter.ct \
        -o "$work/greeter.c" >"$work/emit.log" 2>&1; then
    san_flags="-fsanitize=address,undefined -fno-omit-frame-pointer"
    if "$CC" -std=c99 -D_DEFAULT_SOURCE $san_flags "$work/greeter.c" \
            -o "$work/greeter" >"$work/sancc.log" 2>&1; then
        asan_opts="detect_leaks=1"
        if [ "$(uname -s 2>/dev/null || echo unknown)" = "Darwin" ]; then
            # Apple ASan does not implement LSan; nightly `leaks` covers Darwin.
            asan_opts="detect_leaks=0"
        fi
        if ASAN_OPTIONS="$asan_opts" UBSAN_OPTIONS="halt_on_error=1:print_stacktrace=1" \
                "$work/greeter" >"$work/san.out" 2>"$work/san.err"; then
            ok "generated sample runs clean under ASan/UBSan"
        else
            bad "generated sample runs clean under ASan/UBSan" \
                "$(head -n 2 "$work/san.err" | tr '\n' ' ')"
        fi
    else
        bad "generated sample compiles with ASan/UBSan" \
            "$(head -n 2 "$work/sancc.log" | tr '\n' ' ')"
    fi
else
    bad "emit greeter for sanitizer sample" \
        "$(head -n 2 "$work/emit.log" | tr '\n' ' ')"
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'c-quality: OK (%d checks; CQ-1 soft)\n' "$pass"
    exit 0
fi
printf 'c-quality: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
