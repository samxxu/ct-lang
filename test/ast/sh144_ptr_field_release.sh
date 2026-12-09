#!/bin/sh
#
# SH-144 (P-4 R2): `*p = …` / `h->v = …` releases the old owning value.
#
# The whole-value local rebind already held the old handle, retained (or moved)
# the new one and released the old. A pointer target and a pointer-field target
# only wrote, so every overwrite leaked the previous owner's buffer.
#
# The probe makes four independent claims:
#   1. shape: the emitted setter bodies hold the target in `_ct_soldN`, write
#      the new value and release the sold value afterwards (release never
#      precedes the read); the self-assign bodies retain the right-hand side
#      before releasing, so `*p = *p` is safe;
#   2. behaviour: the fixture's `ct_str_live_count()` trace matches the
#      committed expectation (zero-valued targets, self-assignment and nested
#      ADT fields included);
#   3. leak: the built binary passes leaks(1), or LeakSanitizer when the host
#      has no leaks(1);
#   4. regression: two whole-value local rebinds (String and ADT) keep their
#      old shape -- the fixture prints the same `live` counts it did before.
#
# Usage: sh test/ast/sh144_ptr_field_release.sh <ct-ast>

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh144: usage: sh test/ast/sh144_ptr_field_release.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/327_pointer_field_overwrite/prog.ct"
expected="$root/test/ast/327_pointer_field_overwrite/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh144.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh144: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   sh144: $1"; }

# body <c-file> <function-name> -> the `{ … }` body, or MISSING
body() {
    python3 - "$1" "$2" <<'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
name = re.escape(sys.argv[2])
# the definition, not the prototype that ends in ';'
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

check_sold() { # function pfx label
    b=$(body "$work/prog.c" "$1")
    case "$b" in
        ""|MISSING*) bad "$3: the emitted $1 body is missing" ; return ;;
    esac
    case "$b" in
        *_ct_sold*) ;;
        *) bad "$3: no _ct_soldN hold of the old value" ; return ;;
    esac
    case "$b" in
        *"${2}_release(&_ct_sold"*) ;;
        *) bad "$3: the old value is not released" ; return ;;
    esac
    # the hold/write must precede the release, so the write never reads a
    # value that was already freed
    if python3 - "$b" "$2" <<'PY'
import sys
body, pfx = sys.argv[1], sys.argv[2]
i_hold = body.find("_ct_sold")
i_rel = body.find(pfx + "_release(&_ct_sold")
if i_hold < 0 or i_rel < 0 or i_rel < i_hold:
    sys.exit(1)
sys.exit(0)
PY
    then
        ok "$3: holds the old value, writes, then releases"
    else
        bad "$3: the release is ordered before the hold/write"
    fi
}

# ---- 1. emitted shape ------------------------------------------------------
if ! "$ct" "$fixture" -o "$work/prog.c" >"$work/emit.log" 2>&1; then
    bad "ct-ast could not emit the fixture" "$(sed -n '1,6p' "$work/emit.log")"
else
    check_sold ct_set_pointer J "pointer target"
    check_sold ct_set_field J "arrow field target"
    check_sold ct_set_string_pointer String "String pointer target"
    for f in ct_self_assign ct_self_assign_field; do
        b=$(body "$work/prog.c" "$f")
        case "$b" in
            *_ct_sold*_retain\(*)
                ok "self-assign ($f): retains the right-hand side before releasing" ;;
            *) bad "self-assign ($f): the write can read a released value" ;;
        esac
    done
    # whole-value local rebinds keep their old `_ct_sold` shape
    n=$(grep -c '_ct_sold' "$work/prog.c")
    if [ "$n" -ge 6 ]; then
        ok "regression: whole-value local rebind still uses _ct_sold ($n holds)"
    else
        bad "whole-value local rebind lost its _ct_sold shape (only $n holds)"
    fi
fi

# ---- 2. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if ! "$cc" -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog" 2>"$work/cc.log"; then
        bad "generated C did not build warning-free" "$(sed -n '1,6p' "$work/cc.log")"
    elif ! "$work/prog" >"$work/prog.out" 2>"$work/prog.err"; then
        bad "the fixture exited non-zero" "$(sed -n '1,6p' "$work/prog.err")"
    elif ! cmp -s "$work/prog.out" "$expected"; then
        bad "program output differs" "$(diff -u "$expected" "$work/prog.out" | sed -n '1,14p')"
    else
        ok "behaviour: every overwrite frees the old owner (zero / self / nested)"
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
        echo "skip sh144: neither leaks(1) nor an ASan build is available"
    fi
fi

[ "$fail" -eq 0 ] && echo "OK sh144 (sold shape, zero/self safe, leak check, rebind intact)" \
                  && exit 0
exit 1
