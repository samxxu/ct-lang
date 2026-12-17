#!/usr/bin/env bash
# LANG-30 / REQ-PRINT-1, updated by LANG-52 (1.3): `Str.print` / `println` and
# the `String` forwarding pair are data-only; `printf(...)` is the formatting
# exit. The fixture pins:
#   1. `ct compile` and `ct build` both accept the API;
#   2. output is byte-identical to the expected file: an empty view writes zero
#      bytes, `println` adds exactly one '\n', UTF-8 passes through unchanged,
#      and `%` / an embedded NUL are data (`"a\0b"` writes three bytes);
#   3. `ct_Str_print` / `ct_Str_println` lower to `fwrite` / `fputc`; the
#      formatting body `ct_Str_printf` still calls the shared `ct_str_emit`
#      kernel with `va_start(ap, self)`;
#   4. `String.print` / `String.println` are data-only too; `String.printf`
#      forwards through `as_str()` and `ct_str_emit`;
#   5. ASAN + LSan see no report from the fixture.
#
# `ct_str_emit_cstr` / `ct_str_write_cstr` are gone (the `char *` mapping now
# expands to `fprintf` / `fputs`); `ct_str_emit` remains as the one formatting
# kernel behind `printf`.
#
# Usage: bash test/ast/lang30_print.sh <ct-ast>
set -u
CT=${1:?usage: lang30_print.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
fixture="$root/test/ast/lang30_print"
export CT_CORE_DIR="$root/lib/core"
cc=${CC:-cc}
tmp=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang30.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang30: %s%s\n' "$1" "${2:+: $2}" >&2; }

extract_fn() { # file function -> body on stdout
    sed -n -E "/^[a-z].*[[:space:]]$2\(struct [A-Za-z_]+ \*self[,)].*\{$/,/^\}$/p" "$1"
}

no_alloc() {
    src=$1
    fn=$2
    body="$tmp/$fn.body"
    extract_fn "$src" "$fn" >"$body"
    if [ ! -s "$body" ]; then
        bad "$fn" "the emitted function is missing from $src"
        return 1
    fi
    if grep -Eq '(^|[^_a-zA-Z])malloc[[:space:]]*\(|(^|[^_a-zA-Z])free[[:space:]]*\(|cstr' "$body"; then
        bad "$fn" "the body allocates or calls cstr: $(tr '\n' ' ' <"$body")"
        return 1
    fi
    return 0
}

# ---- 1. compile mode -------------------------------------------------------
if ! "$CT" compile "$fixture/prog.ct" -o "$tmp/prog.c" >"$tmp/compile.log" 2>&1; then
    bad "ct compile" "$(sed -n '1,3p' "$tmp/compile.log")"
elif ! "$cc" -Wall -Wextra -std=c99 "$tmp/prog.c" -o "$tmp/prog.c.bin" 2>"$tmp/compile.cc"; then
    bad "cc (compile mode)" "$(sed -n '1,3p' "$tmp/compile.cc")"
elif [ -s "$tmp/compile.cc" ]; then
    bad "cc warning-free (compile mode)" "$(head -2 "$tmp/compile.cc")"
elif ! "$tmp/prog.c.bin" >"$tmp/compile.out" 2>"$tmp/compile.err"; then
    bad "compile-mode run" "exit $? (the fixture returns the live-String count) $(head -2 "$tmp/compile.err")"
elif ! cmp -s "$fixture/prog.expected.out" "$tmp/compile.out"; then
    bad "compile-mode output" "$(diff <(od -An -c "$fixture/prog.expected.out") <(od -An -c "$tmp/compile.out") | head -8 | tr '\n' ' ')"
else
    ok "ct compile + run (byte-identical output, 0 live String buffers)"
fi

# ---- 2. data-only bodies, formatting body, one shared kernel --------------
if no_alloc "$tmp/prog.c" ct_Str_print \
        && grep -q 'fwrite(_self->ptr, 1, (size_t)(_self->len), stdout)' "$tmp/ct_Str_print.body" \
        && ! grep -q 'ct_str_emit\|va_start\|fputc' "$tmp/ct_Str_print.body"; then
    ok "ct_Str_print: fwrite only, no format kernel"
else
    bad "ct_Str_print body" "expected a data-only fwrite and no ct_str_emit/va_start"
fi
if no_alloc "$tmp/prog.c" ct_Str_println \
        && grep -q 'fwrite(_self->ptr, 1, (size_t)(_self->len), stdout)' "$tmp/ct_Str_println.body" \
        && grep -q "fputc('\\\\n', stdout)" "$tmp/ct_Str_println.body" \
        && ! grep -q 'ct_str_emit\|va_start' "$tmp/ct_Str_println.body"; then
    ok "ct_Str_println: fwrite + fputc, no format kernel"
else
    bad "ct_Str_println body" "expected fwrite + fputc and no ct_str_emit/va_start"
fi
if no_alloc "$tmp/prog.c" ct_Str_printf \
        && grep -q 'fwrite(_self->ptr, 1, (size_t)(_self->len), stdout)' "$tmp/ct_Str_printf.body" \
        && grep -q 'a runtime string is not a format string' "$tmp/ct_Str_printf.body" \
        && grep -q 'va_start(ap, self)' "$tmp/ct_Str_printf.body" \
        && ! grep -q 'ct_str_emit\|vfprintf' "$tmp/ct_Str_printf.body"; then
    ok "ct_Str_printf: a runtime receiver is data, not a format (SH-165)"
else
    bad "ct_Str_printf body" "expected data-only fwrite + suppressed note, no ct_str_emit/vfprintf"
fi
if sed -n '/^static .*inline void ct_str_emit(/,/^\}$/p' "$tmp/prog.c" | grep -q 'vfprintf(stdout' \
   && [ "$(grep -c 'vfprintf(stdout' "$tmp/prog.c")" = "1" ] \
   && ! sed -n '/^static .*inline void ct_str_emit(/,/^\}$/p' "$tmp/prog.c" | grep -Eq 'malloc[[:space:]]*\(|free[[:space:]]*\('; then
    ok "shared kernel: one vfprintf, stack view, no heap allocator"
else
    bad "shared kernel definitions" "expected one vfprintf and no heap allocator in ct_str_emit"
fi
if grep -q 'ct_str_emit_cstr\|ct_str_write_cstr' "$tmp/prog.c"; then
    bad "retired adapters" "ct_str_emit_cstr / ct_str_write_cstr are still referenced"
else
    ok "retired char* / write_cstr adapters are gone"
fi

for fn in ct_String_print ct_String_println; do
    if no_alloc "$tmp/prog.c" "$fn" \
       && grep -q 'String_as_str' "$tmp/$fn.body" \
       && grep -q 'fwrite(v.ptr, 1, (size_t)(v.len), stdout)' "$tmp/$fn.body" \
       && ! grep -q 'ct_str_emit\|va_start' "$tmp/$fn.body"; then
        ok "$fn: as_str + data-only fwrite, no format kernel"
    else
        bad "$fn body" "expected String_as_str + fwrite and no ct_str_emit/va_start"
    fi
done
if no_alloc "$tmp/prog.c" ct_String_printf \
   && grep -q 'String_as_str' "$tmp/ct_String_printf.body" \
   && grep -q 'fwrite(v.ptr, 1, (size_t)(v.len), stdout)' "$tmp/ct_String_printf.body" \
   && grep -q 'a runtime string is not a format string' "$tmp/ct_String_printf.body" \
   && ! grep -q 'ct_str_emit\|vfprintf' "$tmp/ct_String_printf.body"; then
    ok "ct_String_printf: as_str() then data-only fwrite (SH-165)"
else
    bad "ct_String_printf body" "expected String_as_str + data-only fwrite, no ct_str_emit/vfprintf"
fi

# ---- 3. build mode ---------------------------------------------------------
if ! ( cd "$root" && "$CT" build "$fixture/prog.ct" -o "$tmp/prog.bin" ) \
        >"$tmp/build.log" 2>&1; then
    bad "ct build" "$(sed -n '1,4p' "$tmp/build.log")"
elif ! "$tmp/prog.bin" >"$tmp/build.out" 2>"$tmp/build.err"; then
    bad "build-mode run" "exit $? $(head -2 "$tmp/build.err")"
elif ! cmp -s "$fixture/prog.expected.out" "$tmp/build.out"; then
    bad "build-mode output" "$(diff "$fixture/prog.expected.out" "$tmp/build.out" | head -6 | tr '\n' ' ')"
else
    ok "ct build + run (byte-identical output, 0 live String buffers)"
fi

# ---- 4. ASAN + LSan --------------------------------------------------------
asan_run() {
    ASAN_OPTIONS="$1" UBSAN_OPTIONS="halt_on_error=1:print_stacktrace=1" \
        "$tmp/prog.asan" >"$tmp/asan.out" 2>"$tmp/asan.err"
}
if ! "$cc" -fsanitize=address,undefined -fno-omit-frame-pointer -g -std=c99 \
        "$tmp/prog.c" -o "$tmp/prog.asan" 2>"$tmp/asan.cc"; then
    bad "asan build" "$(sed -n '1,3p' "$tmp/asan.cc")"
else
    lsan=0
    asan_out=$fixture/prog.expected.out
    if [ "$(uname -s)" = "Linux" ]; then
        if asan_run "detect_leaks=1"; then
            lsan=1
        elif grep -q 'detect_leaks is not supported' "$tmp/asan.err"; then
            if ! asan_run "detect_leaks=0"; then
                bad "asan run" "exit $? $(head -3 "$tmp/asan.err")"
            fi
        else
            bad "asan run" "exit $? $(head -3 "$tmp/asan.err")"
        fi
    elif ! asan_run "detect_leaks=0"; then
        bad "asan run" "exit $? $(head -3 "$tmp/asan.err")"
    fi
    if grep -Eq 'AddressSanitizer|LeakSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
            "$tmp/asan.err" "$tmp/asan.out"; then
        bad "asan" "a sanitizer report is present: $(grep -E 'Sanitizer|runtime error:' "$tmp/asan.err" | head -2 | tr '\n' ' ')"
    elif ! cmp -s "$asan_out" "$tmp/asan.out"; then
        bad "asan output" "differs from the expected bytes"
    elif [ "$lsan" -eq 1 ]; then
        ok "ASAN + LSan clean, zero allocation on the data path"
    else
        ok "ASAN clean (LSan unsupported here; zero alloc via body scan + live count)"
    fi
fi

[ "$fail" -eq 0 ] && echo "lang30_print: OK"
exit "$fail"
