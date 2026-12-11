#!/bin/sh
#
# TEST-35: the local release of an owning `Result` must survive a scalar-valued
# compound call argument.
#
# `examples/46_result_try` releases `Result<long, Str> bad` but not `ok`; the
# audit could not decide whether that is a leak because the payload is an
# immortal `Str` literal. The fixture gives the payload a heap `String`:
#
#   Result<long, String> bad = ...;   printf("...", bad.ok ? 1 : 0);
#   Result<String, long> ok  = ...;   printf("...", ok.value.len() + 1);
#
# The ownership planner used to treat an unresolved-type *compound* call
# argument (N_TERN / N_BIN / N_CAST / N_COMPOUND / N_CLOSURE) as a possible
# handle handoff and clear the auto-drop row of every owning local the
# expression named. A scalar expression (`ok.ok ? 1 : 0`, `x.len() + 1`) reads
# the local, it does not hand it to the callee, so the local leaked.
#
# The probe makes four independent claims:
#   1. shape: each helper emits exactly one `ct_Result_..._release(&local)`;
#   2. behaviour: the deterministic `ct_str_live_count()` trace is 0 after
#      every helper (the primary evidence: a dead stack slot can hide a leak
#      from leaks(1));
#   3. leak: leaks(1) reports nothing (or LeakSanitizer when available);
#   4. sanitizer: an ASan/UBSan build runs clean (no UAF / double free).
#
# Usage: sh test/ast/test35_result_local_release.sh <ct-ast>

set -u
# the fixture uses printf / ct_str_live_count through the C boundary
export CT_C_BOUNDARY=allow

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL test35: usage: sh test/ast/test35_result_local_release.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/331_result_local_release/prog.ct"
expected="$root/test/ast/331_result_local_release/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-test35.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL test35: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   test35: $1"; }

body() {
    python3 - "$1" "$2" <<'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
name = re.escape(sys.argv[2])
m = re.search(r"\b" + name + r"\s*\([^;{]*\)\s*\{", text)
if not m:
    print("MISSING", end="")
    sys.exit(0)
i = text.index("{", m.start())
depth = 0
j = i
while j < len(text):
    if text[j] == "{":
        depth += 1
    elif text[j] == "}":
        depth -= 1
        if depth == 0:
            break
    j += 1
print(text[i:j + 1], end="")
PY
}

# ---- 1. emitted shape ------------------------------------------------------
if ! "$ct" "$fixture" -o "$work/prog.c" >"$work/emit.log" 2>&1; then
    bad "ct-ast could not emit the fixture" "$(sed -n '1,6p' "$work/emit.log")"
else
    check_release() { # function type label
        b=$(body "$work/prog.c" "$1")
        case "$b" in
            ""|MISSING*) bad "$3: the emitted $1 body is missing"; return ;;
        esac
        n=$(printf '%s\n' "$b" | grep -c "ct_$2_release(&")
        if [ "$n" -eq 1 ]; then
            ok "$3: $1 releases its owning Result once"
        else
            bad "$3: $1 release count is $n, expected 1" \
                "$(printf '%s\n' "$b" | grep 'release(&' | head -3)"
        fi
    }
    check_release ct_bad_ternary Result_long_String  "shape: scalar ternary argument"
    check_release ct_bad_binary  Result_long_String  "shape: scalar binary argument"
    check_release ct_ok_binary   Result_String_long  "shape: scalar binary argument (ok payload)"
    check_release ct_ok_ternary  Result_String_long  "shape: scalar ternary argument (ok payload)"
    check_release ct_plain_bad   Result_long_String  "shape: plain argument control"
    check_release ct_plain_ok    Result_String_long  "shape: plain local control"
fi

# ---- 2. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if "$cc" -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE "$work/prog.c" -o "$work/prog" \
            >"$work/cc.log" 2>&1; then
        if "$work/prog" >"$work/actual.out" 2>"$work/prog.err"; then
            if diff -u "$expected" "$work/actual.out" >"$work/diff.log" 2>&1; then
                ok "behaviour: the live-count trace is 0 after every helper"
            else
                bad "behaviour: the live-count trace differs" "$(sed -n '1,12p' "$work/diff.log")"
            fi
        else
            bad "behaviour: the built binary failed" "$(sed -n '1,4p' "$work/prog.err")"
        fi
    else
        bad "the emitted C does not build warning-free" "$(sed -n '1,6p' "$work/cc.log")"
    fi
fi

# ---- 3. leak / sanitizer ---------------------------------------------------
if [ -f "$work/prog" ]; then
    if command -v leaks >/dev/null 2>&1; then
        leaks --atExit -- "$work/prog" >"$work/leaks.log" 2>&1 || true
        if grep -q '0 leaks for 0 total leaked bytes' "$work/leaks.log"; then
            ok "leak check: leaks --atExit reports 0 leaked bytes"
        else
            bad "leak check: leaks --atExit found a leak" "$(grep -E 'leaks for|ROOT LEAK' "$work/leaks.log" | head -4)"
        fi
    elif "$cc" -fsanitize=address -g -std=c99 -D_DEFAULT_SOURCE "$work/prog.c" -o "$work/prog_lsan" >"$work/lsan.log" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=1 "$work/prog_lsan" >/dev/null 2>"$work/lsan.err"; then
            ok "leak check: LeakSanitizer reports 0 leaks"
        else
            bad "leak check: LeakSanitizer found a leak" "$(grep -E 'Direct leak|Indirect leak|SUMMARY' "$work/lsan.err" | head -4)"
        fi
    else
        echo "skip test35: no leaks(1) and no LeakSanitizer on this host"
    fi
    if "$cc" -fsanitize=address,undefined -fno-omit-frame-pointer -g -std=c99 -D_DEFAULT_SOURCE \
            "$work/prog.c" -o "$work/prog_san" >"$work/san.log" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 "$work/prog_san" \
                >/dev/null 2>"$work/san.err"; then
            ok "sanitizer: ASan/UBSan report nothing"
        else
            bad "sanitizer: ASan/UBSan reported a problem" "$(grep -E 'ERROR: AddressSanitizer|runtime error|SUMMARY' "$work/san.err" | head -4)"
        fi
    else
        bad "the sanitizer build failed" "$(sed -n '1,4p' "$work/san.log")"
    fi
fi

if [ "$fail" -ne 0 ]; then
    echo "FAIL test35 (Result local auto-release with a scalar compound argument)" >&2
    exit 1
fi
echo "OK test35 (Result local auto-release with a scalar compound argument, zero live, ASan)"
exit 0
