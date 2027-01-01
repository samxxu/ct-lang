#!/usr/bin/env bash
# SH-192: the Pkg SHA-256 rotate is a private static inline helper, not the
# CT_ROR macro.  The old macro double-evaluated its argument and shifted by 32
# at n == 0.  The helper lives in PkgStore.type.ct (a shim function would trip
# free_fn_check); this probe checks the emitted C helper too.
#
# Usage: bash test/ast/p192_ct_ror.sh <ct-ast>
set -u
CT=${1:?usage: p192_ct_ror.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/p192ctror.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CC=${CC:-cc}
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL p192: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

# The semantics are run with UBSan when the compiler supports it.  The
# side-effect counter still catches the old double evaluation without it.
SAN=
printf 'int main(void) { return 0; }\n' >"$work/san.c"
if "$CC" -fsanitize=undefined "$work/san.c" -o "$work/san" >"$work/san.log" 2>&1; then
    SAN="-fsanitize=undefined -fno-sanitize-recover=all"
    ok "undefined-behaviour sanitizer available"
else
    echo "note: $CC cannot link -fsanitize=undefined; the n == 0 UB is not instrumented" >&2
fi

if python3 tools/ct_ror_check.py --selftest >"$work/selftest.out" 2>"$work/selftest.err"; then
    ok "checker selftest (macro, old call, count, missing/non-inline helper)"
else
    bad "checker selftest" "$(sed -n '1,4p' "$work/selftest.err")"
fi

if python3 tools/ct_ror_check.py --check --root "$root" >"$work/check.out" 2>"$work/check.err"; then
    ok "$(cat "$work/check.out")"
else
    bad "Pkg rotate source shape" "$(sed -n '1,4p' "$work/check.err")"
fi

# Pre-fix negative fixture: while the macro is present, run the two defects it
# has.  A red run here is the SH-192 baseline evidence; the branch is skipped
# once the macro is removed.
if grep -q 'CT_ROR' selfhost/ct-ast/pkg/Pkg.shim.h; then
    if "$CC" -std=c99 -Wall -Wextra -Werror $SAN -I selfhost/ct-ast/pkg \
            test/ast/p192_ct_ror_probe.c -o "$work/macroprobe" \
            >"$work/macro.cc.log" 2>&1; then
        "$work/macroprobe" >"$work/macro.eval.out" 2>&1
        rc=$?
        bad "CT_ROR is still a macro; double-evaluation probe exit $rc" \
            "$(tail -n 1 "$work/macro.eval.out")"
        "$work/macroprobe" z >"$work/macro.zero.out" 2>&1
        rc=$?
        bad "CT_ROR(x, 0) is still undefined behaviour; probe exit $rc" \
            "$(tail -n 1 "$work/macro.zero.out")"
    else
        bad "the old CT_ROR macro probe did not compile" \
            "$(sed -n '1,3p' "$work/macro.cc.log")"
    fi
fi

mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct \
        -o "$work/gen" >"$work/emit.log" 2>&1; then
    bad "cannot emit the compiler C" "$(sed -n '1,3p' "$work/emit.log")"
    echo "p192_ct_ror: FAIL ($fail failure(s))"
    exit 1
fi
if grep -rq 'CT_ROR' "$work/gen"; then
    bad "the generated C still mentions CT_ROR" \
        "$(grep -rn 'CT_ROR' "$work/gen" | head -n 1)"
else
    ok "no CT_ROR in the emitted compiler C"
fi

helper=$(python3 tools/ct_ror_check.py --extract "$work/gen/PkgStore.c" \
    "$work/helper.inc" 2>"$work/extract.err")
extract_rc=$?
if [ "$extract_rc" -ne 0 ] || [ ! -s "$work/helper.inc" ]; then
    bad "PkgStore.c has no emitted static inline rotate helper" \
        "$(sed -n '1,3p' "$work/extract.err")"
else
    ok "emitted helper: $helper"
    n=$(grep -o "$helper(" "$work/gen/PkgStore.c" | wc -l | tr -d ' ')
    # One definition, one forward prototype (LANG-80 merged block order), ten call sites.
    if [ "$n" -eq 12 ]; then
        ok "ten call sites use $helper (definition + prototype + 10 calls)"
    else
        bad "emitted PkgStore.c has $n $helper(...) occurrences, want 12"
    fi
fi

if [ -s "$work/helper.inc" ]; then
    if "$CC" -std=c99 -Wall -Wextra -Werror $SAN -include "$work/helper.inc" \
            -I selfhost/ct-ast/pkg test/ast/p192_ct_ror_probe.c \
            -o "$work/helperprobe" >"$work/helper.cc.log" 2>&1; then
        if "$work/helperprobe" >"$work/helper.out" 2>&1; then
            ok "$(tail -n 1 "$work/helper.out")"
        else
            bad "helper semantics" "$(tail -n 3 "$work/helper.out")"
        fi
    else
        bad "helper probe did not compile" "$(sed -n '1,4p' "$work/helper.cc.log")"
    fi
fi

if [ "$fail" -eq 0 ]; then
    echo "p192_ct_ror: OK"
    exit 0
fi
echo "p192_ct_ror: FAIL ($fail failure(s))"
exit 1
