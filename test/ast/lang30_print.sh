#!/usr/bin/env bash
# LANG-30 / REQ-PRINT-1: `Str.print()` / `Str.println()` and the `String`
# forwarding pair (v1.2, v1-PH-2 S8c), after LANG-35 made both variadic.
#
# The claims this fixture pins (card §4, LANG-35 S2/S3):
#   1. `ct compile` and `ct build` both accept the API;
#   2. output is byte-identical to the expected file: an empty view writes zero
#      bytes, `println` adds exactly one '\n', UTF-8 passes through unchanged,
#      and the format view truncates at the first NUL exactly like `char *`
#      (`"a\0b"` prints `a`, not three bytes) -- LANG-35 supersedes the
#      pre-format byte-range rule;
#   3. the emitted `ct_Str_print` / `ct_Str_println` body calls the shared
#      `ct_str_emit` kernel with `va_start(ap, self)` and the newline bit;
#      neither body names `fwrite`, `fputc`, `malloc`, `free` or `cstr` (the
#      kernel's view is a stack VLA, so the print path stays heap-free);
#   4. `String.print` / `String.println` forward to `as_str()` (same shape);
#   5. ASAN + LSan see no report from the fixture.
#
# `ct_str_write` / `ct_str_println` / `ct_str_print_cstr` /
# `ct_str_println_cstr` were deleted by LANG-35 S2 (no compatibility shell);
# the only print exports are `ct_str_emit` and the variadic `char *` adapter
# `ct_str_emit_cstr`.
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

# no-allocation <file> <c-function>: the definition body names no allocator.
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

# ---- 2. zero-allocation bodies and the one shared kernel ----------------
# D-036 D6 / LANG-35 S1: the `Str` bodies forward the va_list to the shared
# `ct_str_emit` kernel; its format view is a stack VLA, so the print path keeps
# the zero-heap-allocation claim and there is exactly one `vfprintf`.
if no_alloc "$tmp/prog.c" ct_Str_print \
        && grep -q 'ct_str_emit(_self->ptr, _self->len, ap, 0)' "$tmp/ct_Str_print.body" \
        && grep -q 'va_start(ap, self)' "$tmp/ct_Str_print.body" \
        && ! grep -q 'fwrite' "$tmp/ct_Str_print.body"; then
    ok "ct_Str_print: ct_str_emit(..., 0) with va_start(ap, self), no allocator"
else
    bad "ct_Str_print body" "expected ct_str_emit(..., 0) and no fwrite/allocator"
fi
if no_alloc "$tmp/prog.c" ct_Str_println \
        && grep -q 'ct_str_emit(_self->ptr, _self->len, ap, 1)' "$tmp/ct_Str_println.body" \
        && grep -q 'va_start(ap, self)' "$tmp/ct_Str_println.body" \
        && ! grep -q 'fputc' "$tmp/ct_Str_println.body"; then
    ok "ct_Str_println: ct_str_emit(..., 1) with va_start(ap, self), no allocator"
else
    bad "ct_Str_println body" "expected ct_str_emit(..., 1) and no fputc/allocator"
fi
if sed -n '/^static .*inline void ct_str_emit(/,/^\}$/p' "$tmp/prog.c" | grep -q 'vfprintf(stdout' \
   && [ "$(grep -c 'vfprintf(stdout' "$tmp/prog.c")" = "1" ] \
   && ! sed -n '/^static .*inline void ct_str_emit(/,/^\}$/p' "$tmp/prog.c" | grep -Eq 'malloc[[:space:]]*\(|free[[:space:]]*\('; then
    ok "shared kernel: one vfprintf, stack view, no heap allocator"
else
    bad "shared kernel definitions" "expected one vfprintf and no heap allocator in ct_str_emit (fwrite is the long-string path)"
fi
# LANG-37 reuses the name `ct_str_write` for the pure-write kernel
# (`void *out, const char *p, int n, int newline`, `Str.shim.h`); it is not the
# old deleted print export. The other three names must stay gone.
if grep -q 'ct_str_println\|ct_str_print_cstr\|ct_str_println_cstr' "$tmp/prog.c"; then
    bad "old print exports" "a deleted plain variant is still referenced"
else
    ok "old plain print exports are gone (no compatibility shell)"
fi

# The forwarding pair forwards to the borrowed view (the compiler renders the
# `Str *` view as a call to `String_as_str`) and adds no allocation.
for fn in ct_String_print ct_String_println; do
    if no_alloc "$tmp/prog.c" "$fn" && grep -q 'String_as_str' "$tmp/$fn.body" \
       && grep -q 'ct_str_emit(v.ptr, v.len, ap' "$tmp/$fn.body"; then
        ok "$fn: forwards to as_str(), no allocation"
    else
        bad "$fn body" "expected a String_as_str + ct_str_emit call and no allocator"
    fi
done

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
# LSan is not implemented on every platform (Apple clang reports
# "detect_leaks is not supported"); there the fixture's `ct_str_live_count()`
# exit code and the body scan above carry the zero-leak claim, and this step
# still judges ASAN/UBSAN. On Linux the LSan run is the stronger check.
asan_run() { # asan-options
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
        # LSan is implemented on Linux; ask for it and fall back only if the
        # runtime says the platform has no leak checker.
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
        ok "ASAN + LSan clean, zero allocation on the print path"
    else
        ok "ASAN clean (LSan unsupported here; zero alloc via body scan + live count)"
    fi
fi

[ "$fail" -eq 0 ] && echo "lang30_print: OK"
exit "$fail"
