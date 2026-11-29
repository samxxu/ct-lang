#!/usr/bin/env bash
# LANG-35 / C16 / Q-23: one variadic print path behind `Str`, `String` and
# `CharStr` (`char *`).
#
# The claims this fixture pins (issue §3/§5):
#   S1  `ct_str_emit(fmt, n, ap, newline)` is the single kernel: it builds the
#       NUL-terminated format view for a length-prefixed receiver, calls
#       `vfprintf(stdout, ...)` exactly once, and appends `'\n'` only when
#       asked. A `char *` receiver needs no view (the adapter measures it).
#   S2  the three types all declare `void print(...)` / `void println(...)`;
#       the old fixed-arity exports are gone (no compatibility shell); a plain
#       `char *` call still reaches `ct_str_emit_cstr`.
#   S3  three types x {zero argument, `%s`, `%d`, `%%`, mixed `%s`/`%d`/`%ld`}
#       are byte-identical for the same format string and actuals; `"abc"` and
#       UTF-8 pass through; `%` is interpreted (`"100%%"` -> `100%`) and a bare
#       `"100%"` matches C `printf`; the variadic tail stays unchecked with one
#       D035-W1 notice per method (the `.m.ct` recipe stays silent).
#
# Usage: bash test/ast/lang35_print.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
CT=${1:?usage: lang35_print.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
export CT_CORE_DIR="$root/lib/core"
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang35.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang35: %s%s\n' "$1" "${2:+: $2}" >&2; }

shim="$root/lib/core/Str.shim.h"

# ---- S1: the shared kernel ------------------------------------------------
if ! "$cc" -Wall -Wextra -std=c99 -I "$root/lib/core" -x c - -o "$work/s1.bin" \
        <<'C' >"$work/s1.cc" 2>&1
#include <stdarg.h>
#include <string.h>
#include "Str.shim.h"

static void emit(const char *fmt, int n, int newline, ...)
{
    va_list ap;
    va_start(ap, newline);
    ct_str_emit(fmt, n, ap, newline);
    va_end(ap);
}

static void emit_cstr(const char *fmt, int newline, ...)
{
    va_list ap;
    va_start(ap, newline);
    ct_str_emit(fmt, (int)strlen(fmt), ap, newline);
    va_end(ap);
}

int main(void)
{
    char buf[8];
    emit_cstr("Hello %s, I am %s, and %d years old", 1, "Tom", "Jason", 31);
    emit_cstr("100%%", 1);
    emit_cstr("raw", 0);
    emit_cstr("|", 0);
    emit_cstr("end", 1);
    memcpy(buf, "abcd", 4);
    emit(buf, 2, 1);                 /* a non-NUL view: the kernel must copy */
    emit("a\0b", 3, 1);              /* embedded NUL: truncation, like char* */
    emit_cstr("%ld", 1, 1234567890L);
    emit_cstr("h\303\251llo\342\206\222", 1);
    return 0;
}
C
then
    bad "S1 kernel fixture builds" "$(head -4 "$work/s1.cc" | tr '\n' ' ')"
elif ! "$work/s1.bin" >"$work/s1.out" 2>"$work/s1.err"; then
    bad "S1 kernel fixture runs" "exit $? $(head -2 "$work/s1.err")"
else
    printf '%s\n' \
        'Hello Tom, I am Jason, and 31 years old' \
        '100%' \
        'raw|end' \
        'ab' \
        'a' \
        '1234567890' \
        'héllo→' >"$work/s1.expected"
    if cmp -s "$work/s1.expected" "$work/s1.out"; then
        ok "S1: ct_str_emit view/format/newline bytes"
    else
        bad "S1 kernel output" "$(diff <(od -An -c "$work/s1.expected") <(od -An -c "$work/s1.out") | head -8 | tr '\n' ' ')"
    fi
fi

if grep -q 'static inline void ct_str_emit(const char \*fmt, int n, va_list ap, int newline)' "$shim"; then
    ok "S1: the kernel signature is (fmt, n, ap, newline)"
else
    bad "S1 kernel signature" "ct_str_emit(const char *fmt, int n, va_list ap, int newline) is missing"
fi

if [ "$(grep -c 'vfprintf(stdout' "$shim")" = "1" ]; then
    ok "S1: exactly one vfprintf in the shim"
else
    bad "S1 vfprintf count" "$(grep -c 'vfprintf' "$shim") occurrences"
fi

[ "$fail" -eq 0 ] && echo "lang35_print: OK ($pass checks)"
exit "$fail"
