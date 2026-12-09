#!/bin/sh
#
# SH-143 (D-056, P-4 R1): `return J.JArr(v)` moves a local owning container.
#
# The old shape stored `ct_Vec_J_retain(&v)` in the returned variant and then
# suppressed the local's scope release (the return edge already adopts the
# value), so the container and its elements leaked. D-056 freezes the semantics
# as **move**: no extra retain, the returned value takes the container over.
#
# The probe makes four independent claims:
#   1. shape: the emitted `ct_arr_direct` body neither retains nor releases
#      the local container it hands back;
#   2. behaviour: the fixture's `ct_str_live_count()` lines read 0 (portable
#      zero-leak evidence -- a leaked element keeps its buffer live);
#   3. leak: the built binary passes leaks(1), or LeakSanitizer when the host
#      has no leaks(1);
#   4. regression: the LANG-27 container-cascade suite stays green (the field
#      shape this fix must not disturb).
#
# Usage: sh test/ast/sh143_return_move.sh <ct-ast>
#
# A host with neither leak checker still checks 1, 2 and 4 and prints a skip
# for 3, exactly like test/ast/sh140_impl_match_leak.sh.

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh143: usage: sh test/ast/sh143_return_move.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/326_return_local_container/prog.ct"
expected="$root/test/ast/326_return_local_container/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh143.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh143: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   sh143: $1"; }

# ---- 1. emitted shape ------------------------------------------------------
if ! "$ct" "$fixture" -o "$work/prog.c" >"$work/emit.log" 2>&1; then
    bad "ct-ast could not emit the fixture" "$(sed -n '1,6p' "$work/emit.log")"
else
    body=$(python3 - "$work/prog.c" <<'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"ct_arr_direct\s*\([^;{]*\)\s*\{", text)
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
)
    case "$body" in
        ""|MISSING*) bad "the emitted ct_arr_direct body is missing" ;;
        *)
            case "$body" in
                *'Vec_J_retain(&v)'*) bad "the returned local container is retained (D-056 says move)" ;;
                *'Vec_J_release(&v)'*) bad "the returned local container is released (its ownership moved)" ;;
                *) ok "shape: returned local container is neither retained nor released" ;;
            esac
            ;;
    esac
fi

# ---- 2. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if ! "$cc" -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog" 2>"$work/cc.log"; then
        bad "generated C did not build warning-free" "$(sed -n '1,6p' "$work/cc.log")"
    elif ! "$work/prog" >"$work/prog.out" 2>"$work/prog.err"; then
        bad "the fixture exited non-zero" "$(sed -n '1,6p' "$work/prog.err")"
    elif ! cmp -s "$work/prog.out" "$expected"; then
        bad "program output differs" "$(diff -u "$expected" "$work/prog.out" | sed -n '1,12p')"
    else
        ok "behaviour: arr_direct / arr_staged both end at 0 live buffers"
    fi
fi

# ---- 3. leak check ---------------------------------------------------------
if [ -x "$work/prog" ]; then
    if command -v leaks >/dev/null 2>&1; then
        leaks --atExit -- "$work/prog" >"$work/leaks.log" 2>&1
        if [ $? -eq 0 ] && grep -q '0 leaks for 0 total leaked bytes' "$work/leaks.log"; then
            ok "leak check: leaks --atExit reports 0 leaked bytes"
        else
            bad "leaks --atExit found a leak" "$(grep -E 'leaks for|ROOT LEAK' "$work/leaks.log" | head -4)"
        fi
    elif "$cc" -fsanitize=address -g -std=c99 "$work/prog.c" -o "$work/prog.san" 2>/dev/null; then
        ASAN_OPTIONS=detect_leaks=1:halt_on_error=0 "$work/prog.san" >"$work/san.out" 2>"$work/san.err"
        if grep -q 'LeakSanitizer' "$work/san.err"; then
            bad "LeakSanitizer found a leak" "$(grep -m3 -A2 'LeakSanitizer' "$work/san.err" | tr '\n' ' ')"
        else
            ok "leak check: LeakSanitizer clean"
        fi
    else
        echo "skip sh143: neither leaks(1) nor an ASan build is available"
    fi
fi

# ---- 4. cascade regression -------------------------------------------------
if ( cd "$root" && TMPDIR="$work" sh test/ast/p_lang27_cascade.sh "$ct" ) \
        >"$work/cascade.log" 2>&1; then
    ok "regression: LANG-27 container cascade suite stays green"
else
    bad "the LANG-27 container cascade suite regressed" \
        "$(grep -m3 'FAIL' "$work/cascade.log" | tr '\n' ' ')"
fi

[ "$fail" -eq 0 ] && echo "OK sh143 (move shape, zero-live behaviour, leak check, cascade)" \
                  && exit 0
exit 1
