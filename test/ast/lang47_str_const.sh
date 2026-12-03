#!/bin/sh
#
# lang47_str_const.sh - LANG-47: `Str.ptr` is `const char *` (CQ-11).
#
# The borrowed UTF-8 view is read-only end to end:
#   * emitted `struct Str` has `const char * ptr`, `struct String` keeps
#     `char * ptr` (the owner still writes and frees it);
#   * `ct_str_view` takes `const char *`, so every `String -> Str` view is an
#     explicit narrowing at the call site instead of an implicit writable alias;
#   * a `Str` literal emits no `(char *)` cast, so the generated C is clean
#     under `-Wcast-qual` and `-Wwrite-strings` (the `-Wdiscarded-qualifiers`
#     family on GCC/clang);
#   * the LP64 layout stays 16 bytes (`_Static_assert` in the fixture).
#
# Usage: sh test/ast/lang47_str_const.sh <ct-ast>
set -u

CT="${1:?usage: lang47_str_const.sh <ct-ast>}"
[ -x "$CT" ] || { echo "FAIL: not executable: $CT" >&2; exit 1; }
case "$CT" in
    /*) ;;
    *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang47.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
cc=${CC:-cc}
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s%s\n' "$1" "${2:+: $2}"; fail=$((fail + 1)); }

cd "$root" || exit 1

# struct_body <name> <file>: the emitted `struct <name> { ... };` block.
struct_body() {
    awk -v head="struct $1 {" '
        index($0, head) == 1 { f = 1 }
        f { print }
        f && /^};$/ { exit }
    ' "$2"
}

# --- 1. the ABI fixture: emit and inspect the two handle declarations --------
if ! "$CT" --allow-c-boundary test/ast/p80_layout/abi.ct -o "$work/abi.c" \
        >"$work/abi.log" 2>&1; then
    bad "abi emit" "$(sed -n '1,4p' "$work/abi.log")"
else
    str=$(struct_body Str "$work/abi.c")
    string=$(struct_body String "$work/abi.c")
    case "$str" in
        *"const char * ptr;"*) ok "struct Str.ptr is const char *" ;;
        *) bad "struct Str.ptr is not const char *" "$str" ;;
    esac
    case "$string" in
        *"const char * ptr;"*)
            bad "struct String.ptr became const" "$string" ;;
        *"char * ptr;"*) ok "struct String.ptr stays char * (owner)" ;;
        *) bad "struct String has no char * ptr" "$string" ;;
    esac
    if grep -Eq 'struct Str ct_str_view\(const char \* ?, int\);' "$work/abi.c"; then
        ok "ct_str_view takes const char *"
    else
        bad "ct_str_view prototype is not const" \
            "$(grep -m1 'ct_str_view' "$work/abi.c" | sed 's/^ *//')"
    fi
fi

# --- 2. a Str literal emits no const-dropping cast and compiles clean --------
if ! "$CT" --allow-c-boundary test/ast/lang47_str_const/str_lit.ct -o "$work/str_lit.c" \
        >"$work/str_lit.log" 2>&1; then
    bad "literal emit" "$(sed -n '1,4p' "$work/str_lit.log")"
else
    if grep -Fq '(char *)"hello"' "$work/str_lit.c"; then
        bad "a Str literal still carries the writable (char *) cast"
    else
        ok "Str literals carry no (char *) cast"
    fi
    # `-Wcast-qual` + `-Wwrite-strings` is the clang spelling of the two
    # categories LANG-47 accepts as zero; GCC reports the same drop as
    # -Wdiscarded-qualifiers, which is on by default with -Wall.
    if "$cc" -std=c11 -Wall -Wextra -Wpedantic -Wcast-qual -Wwrite-strings \
            -c "$work/str_lit.c" -o "$work/str_lit.o" 2>"$work/str_lit.warn"; then
        if [ -s "$work/str_lit.warn" ]; then
            bad "generated C warns under -Wcast-qual/-Wwrite-strings" \
                "$(head -4 "$work/str_lit.warn")"
        else
            ok "generated C is clean under -Wcast-qual/-Wwrite-strings"
        fi
    else
        bad "generated C does not compile" "$(head -4 "$work/str_lit.warn")"
    fi
    if "$cc" -std=c11 "$work/str_lit.c" -o "$work/str_lit" 2>"$work/str_lit.cc"; then
        if [ "$("$work/str_lit")" = "8 16" ]; then
            ok "layout is still 16 bytes (sizeof(Str)=16, sizeof(String)=16)"
        else
            bad "layout output differs" "$("$work/str_lit")"
        fi
    else
        bad "layout fixture does not link" "$(head -4 "$work/str_lit.cc")"
    fi
fi

[ "$fail" -eq 0 ] && echo "lang47_str_const: OK"
exit "$fail"
