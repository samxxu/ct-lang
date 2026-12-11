#!/bin/sh
#
# SH-156: a plain local `use Drop` struct releases its owning fields.
#
# The bug: `v1.7.0` generated the field glue for a `use Drop` host but never
# registered a by-value local as an AutoDrop owner, so `Person p` / `Holder h`
# on the stack kept their `String` / `Vec` / `Result` fields alive after the
# scope closed. The AST writer tracked `String`, local containers and
# `Option`/`Result` values, but not a user struct that adopts `Drop`.
#
# The probe makes these independent claims:
#   1. shape: the generated `ct_<S>_Drop_drop` bodies release every owning
#      field (String, Vec, nested `use Drop` struct, Result payload), and a
#      block tail calls `ct_<S>_Drop_drop(&local)` -- never `free(&local)`;
#   2. move: a function that returns its local by value does not drop the
#      moved-out local (the caller's copy is the one owner);
#   3. behaviour: the fixture's `ct_str_live_count()` reads 0 after every
#      scope close, early return, `?` error edge and loop break/continue;
#   4. no double-free: the fixture runs every exit path repeatedly and the
#      process exits 0; an ASan build is clean when ASan is available.
#
# The live counter is the primary evidence: a leaked buffer that is still
# reachable from a dead stack slot is invisible to leaks(1), so a quiet leak
# checker alone is not accepted.
#
# Usage: sh test/ast/sh156_struct_value_drop.sh <ct-ast>

set -u
# the fixture uses printf / ct_str_live_count through the C boundary
export CT_C_BOUNDARY=allow

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh156: usage: sh test/ast/sh156_struct_value_drop.sh <ct-ast>" >&2
    exit 1
fi
fixture="$root/test/ast/329_struct_value_drop/prog.ct"
expected="$root/test/ast/329_struct_value_drop/prog.expected.out"
cc=${CC:-cc}

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh156.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh156: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
ok() { echo "ok   sh156: $1"; }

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
if ! ( cd "$root" && CT_CORE_DIR="$root/lib/core" "$ct" "$fixture" -o "$work/prog.c" ) \
        >"$work/emit.log" 2>&1; then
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
    check_body ct_Person_Drop_drop 'ct_String_Drop_drop(&_self->name);' \
        "Person's String field is released by the glue"
    check_body ct_Inner_Drop_drop 'ct_String_Drop_drop(&_self->tag);' \
        "nested struct's String field is released by the glue"
    check_body ct_Holder_Drop_drop 'ct_String_Drop_drop(&_self->name);' \
        "Holder's String field is released by the glue"
    check_body ct_Holder_Drop_drop 'ct_Vec_String_release(&_self->nums);' \
        "Holder's Vec field is released by the glue"
    check_body ct_Holder_Drop_drop 'ct_Inner_Drop_drop(&_self->inner);' \
        "Holder's nested use-Drop field is cascaded"
    check_body ct_Holder_Drop_drop 'ct_Result_String_int_Drop_drop(&_self->slot);' \
        "Holder's Result field is cascaded"

    b=$(body "$work/prog.c" ct_make_person)
    case "$b" in
        ""|MISSING*) bad "ct_make_person is missing" ;;
        *ct_Person_Drop_drop*) bad "move: the returned local is dropped inside the callee" ;;
        *) ok "move: returning a local by value does not drop the moved-out slot" ;;
    esac

    b=$(body "$work/prog.c" main)
    case "$b" in
        *'ct_Person_Drop_drop(&p);'*) ok "scope exit: the Person local is dropped" ;;
        *) bad "scope exit: no ct_Person_Drop_drop(&p) after the local's block" ;;
    esac
    case "$b" in
        *'ct_Holder_Drop_drop(&h);'*) ok "scope exit: the Holder local is dropped" ;;
        *) bad "scope exit: no ct_Holder_Drop_drop(&h) after the local's block" ;;
    esac
    if grep -Eq 'free[[:space:]]*\([[:space:]]*&(p|h|m|q)\b' "$work/prog.c"; then
        bad "a by-value local is passed to free() (the slot is not heap storage)"
    else
        ok "no free(&local): a value local is dropped in place"
    fi
fi

# ---- 2. behaviour ----------------------------------------------------------
if [ -f "$work/prog.c" ]; then
    if ! "$cc" -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog" 2>"$work/cc.log"; then
        bad "generated C did not build warning-free" "$(sed -n '1,8p' "$work/cc.log")"
    elif ! "$work/prog" >"$work/prog.out" 2>"$work/prog.err"; then
        bad "the fixture exited non-zero (double free / abort?)" "$(sed -n '1,8p' "$work/prog.err")"
    elif ! cmp -s "$work/prog.out" "$expected"; then
        bad "program output differs (live counter not 0 on an exit path)" \
            "$(diff -u "$expected" "$work/prog.out" | sed -n '1,14p')"
    else
        ok "behaviour: live count is 0 after scope, early return, ? error and loop jumps"
    fi
fi

# ---- 3. sanitizer ----------------------------------------------------------
if [ -f "$work/prog.c" ] && "$cc" -fsanitize=address -g -std=c99 "$work/prog.c" -o "$work/prog.san" 2>"$work/san.cc"; then
    # LeakSanitizer is Linux-only; on macOS ask ASan for the memory-error
    # checks only. The zero-live-count comparison above is the leak evidence.
    ASAN_OPTIONS=halt_on_error=1 "$work/prog.san" >"$work/san.out" 2>"$work/san.err"
    if [ $? -ne 0 ] || grep -qE 'AddressSanitizer|double-free|heap-use-after-free|use-after-free' "$work/san.err"; then
        bad "ASan reported a memory error (double free / UAF)" \
            "$(grep -m3 -A2 -E 'AddressSanitizer|double-free|use-after-free' "$work/san.err" | tr '\n' ' ')"
    else
        ok "ASan: clean (no double free / UAF)"
    fi
else
    echo "skip sh156: an ASan build is not available"
fi

[ "$fail" -eq 0 ] && echo "OK sh156 (field glue, local auto-drop, move, zero live, ASan)" \
                  && exit 0
exit 1
