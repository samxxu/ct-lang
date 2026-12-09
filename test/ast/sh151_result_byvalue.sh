#!/bin/sh
#
# SH-151: a static generic factory's by-value payload parameter.
#
# `Result<T, E>::ok` / `err` are `Type<Args>::factory(...)` calls. The payload
# parameter used to stay an untracked shallow C copy: the factory never
# retained / released it, so `ok(local_vec)` leaked the container (2 mallocs),
# `ok(J.JStr(...))` leaked the ADT's String, and `ok("x".to_string())` leaked
# the argument temporary. The fix reads the formal through the instance
# substitution and puts the static generic call on the ordinary owning-argument
# path (caller keeps its reference; the callee retains at entry and releases at
# exit; a fresh actual is materialised into `_ct_argtmpN` and released after).
#
# The probe makes five claims:
#   1. shape: ok / err for the Vec, String and ADT payloads carry the entry
#      retain and the exit release of the payload parameter;
#   2. caller: a `local_vec` actual keeps its scope release, and a fresh
#      String / ADT actual is materialised into `_ct_argtmpN` and released;
#   3. move regression: `set_ok` keeps the move shape (no entry retain, no
#      caller release) -- it is not a static factory;
#   4. behaviour: the reference-count trace matches prog.expected.out;
#   5. leak / sanitizer: the built binary passes leaks(1), or LeakSanitizer
#      when the host has no leaks(1), and ASan/UBSan report nothing.
#
# Usage: sh test/ast/sh151_result_byvalue.sh <ct-ast>

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh151: usage: sh test/ast/sh151_result_byvalue.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/330_result_byvalue/prog.ct"
expected="$root/test/ast/330_result_byvalue/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh151.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh151: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   sh151: $1"; }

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
    check_body() { # function needle label
        b=$(body "$work/prog.c" "$1")
        case "$b" in
            ""|MISSING*) bad "$3: the emitted $1 body is missing"; return ;;
        esac
        case "$b" in
            *"$2"*) ok "$3" ;;
            *) bad "$3" "no '$2' in the $1 body" ;;
        esac
    }
    check_body ct_Result_Vec__int_int_ok 'ct_Vec_int_retain(&v)' 'shape: Vec ok retains its payload at entry'
    check_body ct_Result_Vec__int_int_ok 'ct_Vec_int_release(&v)' 'shape: Vec ok releases its payload at exit'
    check_body ct_Result_String_int_ok 'ct_String_retain(&v)' 'shape: String ok retains its payload at entry'
    check_body ct_Result_String_int_ok 'ct_String_release(&v)' 'shape: String ok releases its payload at exit'
    check_body ct_Result_J_J_ok 'ct_J_retain(&v)' 'shape: ADT ok retains its payload at entry'
    check_body ct_Result_J_J_ok 'ct_J_release(&v)' 'shape: ADT ok releases its payload at exit'
    check_body ct_Result_J_J_err 'ct_J_retain(&e)' 'shape: ADT err retains its payload at entry'
    check_body ct_Result_J_J_err 'ct_J_release(&e)' 'shape: ADT err releases its payload at exit'
    check_body ct_Result_int_Vec__int_err 'ct_Vec_int_retain(&e)' 'shape: Vec err retains its payload at entry'
    check_body ct_Result_int_Vec__int_err 'ct_Vec_int_release(&e)' 'shape: Vec err releases its payload at exit'

    # ---- 2. caller side ----------------------------------------------------
    main=$(body "$work/prog.c" main)
    case "$main" in
        *'ct_Vec_int_release(&v)'*) ok 'caller: a local Vec actual keeps its scope release' ;;
        *) bad 'caller: a local Vec actual keeps its scope release' ;;
    esac
    hits=$(printf '%s\n' "$main" | grep -cE '_ct_argtmp[0-9]+' || true)
    rels=$(printf '%s\n' "$main" | grep -cE '(ct_String_release|ct_J_release)\(&_ct_argtmp[0-9]+\)' || true)
    if [ "$hits" -ge 3 ] && [ "$rels" -ge 3 ]; then
        ok "caller: fresh owning actuals get an _ct_argtmp and are released ($hits decls / $rels releases)"
    else
        bad "caller: fresh owning actuals get an _ct_argtmp and are released" "decls=$hits releases=$rels"
    fi

    # ---- 3. move regression ------------------------------------------------
    b=$(body "$work/prog.c" ct_Result_Vec__int_int_set_ok)
    case "$b" in
        *'ct_Vec_int_retain(&v)'*) bad 'move: set_ok keeps the move shape' 'set_ok now retains its payload' ;;
        *'ct_Vec_int_release(&v)'*) bad 'move: set_ok keeps the move shape' 'set_ok now releases its payload' ;;
        *) ok 'move: set_ok keeps the move shape (no entry retain / exit release)' ;;
    esac
fi

# ---- 4. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if "$cc" -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE "$work/prog.c" -o "$work/prog" \
            >"$work/cc.log" 2>&1; then
        if "$work/prog" >"$work/actual.out" 2>"$work/prog.err"; then
            if diff -u "$expected" "$work/actual.out" >"$work/diff.log" 2>&1; then
                ok "behaviour: the reference-count trace matches"
            else
                bad "behaviour: the trace differs" "$(sed -n '1,8p' "$work/diff.log")"
            fi
        else
            bad "behaviour: the built binary failed" "$(sed -n '1,4p' "$work/prog.err")"
        fi
    else
        bad "the emitted C does not build warning-free" "$(sed -n '1,6p' "$work/cc.log")"
    fi
fi

# ---- 5. leak / sanitizer ---------------------------------------------------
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
        echo "skip sh151: no leaks(1) and no LeakSanitizer on this host"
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
    echo "FAIL sh151 (Result by-value payload ownership)" >&2
    exit 1
fi
echo "OK sh151 (Result by-value payload ownership, four payloads, leak / sanitizer)"
exit 0
