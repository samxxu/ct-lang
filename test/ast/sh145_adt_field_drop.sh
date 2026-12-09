#!/bin/sh
#
# SH-145 (P-4 R3): a `use Drop` host releases a by-value ADT field.
#
# The glue classified a field as a built-in container (LANG-27), a
# `uses_drop` struct (recursed), or "author's explicit impl". A user ADT
# (`enum`) is none of those -- it has its own `<ADT>_release` -- so the field
# was skipped and the host's body stayed empty. The probe makes four claims:
#   1. shape: each owning shape reaches its own call in the glue --
#      `ct_J_release(&_self->root)` for the direct ADT field, the nested
#      `uses_drop` host recursed, the `Option<J>` instance glue released, and
#      the container of ADT kept its LANG-27 element release;
#   2. negatives: a host with an explicit `impl Drop` owns its body (no
#      generated release), and a struct without `use Drop` gets no glue;
#   3. behaviour: the fixture's `ct_str_live_count()` trace ends at 0 after
#      every `delete` (including a zero-valued host, which must not abort);
#   4. leak: the built binary passes leaks(1), or LeakSanitizer when the host
#      has no leaks(1).
#
# Usage: sh test/ast/sh145_adt_field_drop.sh <ct-ast>

set -u
# the fixture is a C-interop one (`calloc` / `delete`); the registered row in
# test/c-boundary-allow.tsv covers the harness, this covers a direct run
export CT_C_BOUNDARY=allow

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh145: usage: sh test/ast/sh145_adt_field_drop.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/328_use_drop_adt_field/prog.ct"
expected="$root/test/ast/328_use_drop_adt_field/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh145.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh145: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   sh145: $1"; }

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
            ""|MISSING*) bad "$3: the emitted $1 body is missing" ; return ;;
        esac
        case "$b" in
            *"$2"*) ok "$3" ;;
            *) bad "$3" "no '$2' in the glue" ;;
        esac
    }
    check_body ct_Tree_Drop_drop 'ct_J_release(&_self->root);' \
        "direct ADT field releases through the ADT glue"
    check_body ct_Grove_Drop_drop 'ct_Tree_Drop_drop(&_self->tree);' \
        "nested use-Drop host recurses"
    check_body ct_Option_J_Drop_drop 'ct_J_release(&_self->value);' \
        "Option<J> instance glue releases its ADT payload"
    check_body ct_Result_J_J_Drop_drop 'ct_J_release(&_self->value);' \
        "Result<J,J> instance glue releases its ok payload"
    check_body ct_Result_J_J_Drop_drop 'ct_J_release(&_self->err);' \
        "Result<J,J> instance glue releases its err payload"
    check_body ct_Bag_Drop_drop 'ct_Vec_J_release(&_self->items);' \
        "container of ADT keeps the LANG-27 element release"

    b=$(body "$work/prog.c" ct_Manual_Drop_drop)
    case "$b" in
        *'manual drop'*'ct_J_release('*) bad "explicit impl Drop generated field glue too" ;;
        *'manual drop'*) ok "negative: explicit impl Drop owns its body" ;;
        *) bad "explicit impl Drop body is missing" "$b" ;;
    esac
    if grep -q 'ct_Plain_Drop_drop' "$work/prog.c"; then
        bad "negative: a struct without use Drop generated glue"
    else
        ok "negative: no use Drop -> no glue"
    fi
fi

# ---- 2. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if ! "$cc" -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog" 2>"$work/cc.log"; then
        bad "generated C did not build warning-free" "$(sed -n '1,8p' "$work/cc.log")"
    elif ! "$work/prog" >"$work/prog.out" 2>"$work/prog.err"; then
        bad "the fixture exited non-zero" "$(sed -n '1,6p' "$work/prog.err")"
    elif ! cmp -s "$work/prog.out" "$expected"; then
        bad "program output differs" "$(diff -u "$expected" "$work/prog.out" | sed -n '1,14p')"
    else
        ok "behaviour: every delete ends at 0 live buffers (zero host included)"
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
        echo "skip sh145: neither leaks(1) nor an ASan build is available"
    fi
fi

[ "$fail" -eq 0 ] && echo "OK sh145 (ADT field cascade, explicit/no-Drop negatives, leaks)" \
                  && exit 0
exit 1
