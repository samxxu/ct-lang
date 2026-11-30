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
#   J8  the 32 KB stack threshold (S1a): below `CT_STR_EMIT_STACK_CAP` the
#       receiver is a format string, at or above it the bytes are data and
#       `%s` is not parsed; 32767 / 32768 pin the exact boundary.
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

# ---- S2 prerequisite: `va_start(ap, self)` on a handle receiver ----------
# D-035 D3.3 allows an instance method with zero explicit named parameters;
# `self` is the `va_start` anchor. The SH-117 handle rule used to fire on the
# anchor when the receiver's static type is `Str` / `String`, which is exactly
# the shape LANG-35 needs. This fixture pins the exemption and the rule that
# every *other* handle actual still reports SH-117.
cat >"$work/s2a.ct" <<'CT'
#include <stdarg.h>

struct Str { char *ptr; int len; }

impl Str {
    int show(...) {
        va_list ap;
        int v;
        va_start(ap, self);
        v = va_arg(ap, int);
        va_end(ap);
        return v;
    }
}

int main(void) {
    struct Str s;
    printf("%d\n", s.show(42));
    return 0;
}
CT
mkdir -p "$work/empty"
if ! ( cd "$work" && CT_CORE_DIR="$work/empty" "$CT" compile s2a.ct -o s2a.c ) >"$work/s2a.log" 2>&1; then
    bad "S2 anchor: va_start(ap, self) on a handle receiver" "$(head -2 "$work/s2a.log")"
elif ! "$cc" -Wall -Wextra -std=c99 "$work/s2a.c" -o "$work/s2a.bin" 2>"$work/s2a.cc"; then
    bad "S2 anchor cc" "$(head -3 "$work/s2a.cc" | tr '\n' ' ')"
elif [ -s "$work/s2a.cc" ]; then
    bad "S2 anchor cc warning-free" "$(head -2 "$work/s2a.cc")"
elif ! "$work/s2a.bin" >"$work/s2a.out" 2>&1 || ! printf '42\n' | cmp -s - "$work/s2a.out"; then
    bad "S2 anchor run" "$(od -An -c "$work/s2a.out" 2>/dev/null | head -2 | tr '\n' ' ')"
elif grep -q 'va_start(ap, self)' "$work/s2a.c"; then
    ok "S2 anchor: va_start(ap, self) emits the C parameter on a handle receiver"
else
    bad "S2 anchor spelling" "$(grep -n 'va_start' "$work/s2a.c" | head -2 | tr '\n' ' ')"
fi

cat >"$work/s2a_neg.ct" <<'CT'
#include <stdarg.h>

struct Str { char *ptr; int len; }

int main(void) {
    struct Str s;
    printf("%s\n", s);
    return 0;
}
CT
if ( cd "$work" && CT_CORE_DIR="$work/empty" "$CT" compile s2a_neg.ct -o s2a_neg.c ) >"$work/s2a_neg.log" 2>&1; then
    bad "S2 anchor negative" "printf(\"%s\", s) was accepted"
elif grep -qF "cannot pass a 'Str' handle to C function 'printf': use cstr() at the C boundary" "$work/s2a_neg.log"; then
    ok "S2 anchor: SH-117 still rejects a non-anchor handle actual"
else
    bad "S2 anchor negative text" "$(head -2 "$work/s2a_neg.log")"
fi

# ---- S2: the three types are variadic and share the kernel ---------------
# Build mode is the multi-unit path: `Str` / `String` are `impl` methods,
# `CharStr` is the `.m.ct` recipe. All three take the same format string and
# the same actuals and must emit the same bytes.
cat >"$work/s2.ct" <<'CT'
import core::Str;
import core::String;
import core::CharStr;

int main(void) {
    Str s = "%s|%d|%ld|%%|h\303\251llo\342\206\222";
    String o = "%s|%d|%ld|%%|h\303\251llo\342\206\222";
    s.println("Tom", 31, 1234567890L);
    o.println("Tom", 31, 1234567890L);
    "%s|%d|%ld|%%|h\303\251llo\342\206\222".println("Tom", 31, 1234567890L);

    Str z = "zero";
    String zo = "zero";
    z.println();
    zo.println();
    "zero".println();
    return 0;
}
CT
rm -rf "$work/s2out"
mkdir -p "$work/s2out"
if ! ( cd "$work" && "$CT" build --emit-c -o s2out s2.ct ) >"$work/s2.log" 2>&1; then
    bad "S2 build" "$(head -3 "$work/s2.log" | tr '\n' ' ')"
else
    if grep -q 'Str_println(&s, "Tom", 31, 1234567890L)' "$work/s2out/s2.c" \
       && grep -q 'String_println(&o, "Tom", 31, 1234567890L)' "$work/s2out/s2.c" \
       && grep -q 'ct_str_emit_cstr(("%s|%d|%ld|%%|h' "$work/s2out/s2.c" \
       && grep -q 'Str_println(&z)' "$work/s2out/s2.c" \
       && grep -q 'String_println(&zo)' "$work/s2out/s2.c" \
       && grep -q 'ct_str_emit_cstr(("zero"), 1)' "$work/s2out/s2.c"; then
        ok "S2: Str/String carry ', ...'; CharStr forwards to ct_str_emit_cstr"
    else
        bad "S2 emitted shape" "$(grep -E 'Str_println|String_println|ct_str_emit_cstr' "$work/s2out/s2.c" | head -6 | tr '\n' ' ')"
    fi
fi
if ! ( cd "$work" && "$CT" build -o s2.bin s2.ct ) >"$work/s2b.log" 2>&1; then
    bad "S2 build+cc" "$(head -3 "$work/s2b.log" | tr '\n' ' ')"
elif ! "$work/s2.bin" >"$work/s2.out" 2>"$work/s2.err"; then
    bad "S2 run" "exit $? $(head -2 "$work/s2.err")"
else
    printf '%s\n' \
        'Tom|31|1234567890|%|héllo→' \
        'Tom|31|1234567890|%|héllo→' \
        'Tom|31|1234567890|%|héllo→' \
        'zero' 'zero' 'zero' >"$work/s2.expected"
    if cmp -s "$work/s2.expected" "$work/s2.out"; then
        ok "S2: same format + actuals give identical bytes; zero arguments print self"
    else
        bad "S2 bytes" "$(diff <(od -An -c "$work/s2.expected") <(od -An -c "$work/s2.out") | head -8 | tr '\n' ' ')"
    fi
fi

# ---- S3: full matrix, `%` interpretation, NUL truncation, one notice ------
# Compile mode (single C) keeps the fixture independent of import spelling and
# exercises the literal receiver path as well.
cat >"$work/s3.ct" <<'CT'
int main(void) {
    Str s = "%s|%d|%ld|%%|h\303\251llo\342\206\222";
    String o = "%s|%d|%ld|%%|h\303\251llo\342\206\222";
    s.println("Tom", 31, 1234567890L);
    o.println("Tom", 31, 1234567890L);
    "%s|%d|%ld|%%|h\303\251llo\342\206\222".println("Tom", 31, 1234567890L);

    Str z = "zero";
    String zo = "zero";
    z.println();
    zo.println();
    "zero".println();

    Str fa = "A%d";
    String fb = "B%d";
    fa.print(1);
    "|".print();
    fb.print(2);
    "|".print();
    "C%d".print(3);
    "\n".print();

    "100%%".println();
    "100%".println();

    Str nul = "a\0b";
    String onul = "a\0b";
    nul.println();
    onul.println();
    "a\0b".println();
    return 0;
}
CT
if ! ( cd "$work" && "$CT" compile s3.ct -o s3.c ) >"$work/s3.log" 2>&1; then
    bad "S3 compile" "$(head -3 "$work/s3.log" | tr '\n' ' ')"
elif ! "$cc" -std=c99 "$work/s3.c" -o "$work/s3.bin" 2>"$work/s3.cc"; then
    bad "S3 cc" "$(head -3 "$work/s3.cc" | tr '\n' ' ')"
elif ! "$work/s3.bin" >"$work/s3.out" 2>"$work/s3.err"; then
    bad "S3 run" "exit $? $(head -2 "$work/s3.err")"
else
    # C's own `printf("100%")` is the parity oracle for the bare percent.
    cat >"$work/pct.c" <<'C'
#include <stdio.h>
int main(void) { printf("100%"); return 0; }
C
    if ! "$cc" -std=c99 "$work/pct.c" -o "$work/pct.bin" 2>"$work/pct.cc" \
       || ! "$work/pct.bin" >"$work/pct.out" 2>&1; then
        bad "S3 percent oracle" "$(head -2 "$work/pct.cc" "$work/pct.out" 2>/dev/null | tr '\n' ' ')"
    else
        {
            printf '%s\n' \
                'Tom|31|1234567890|%|héllo→' \
                'Tom|31|1234567890|%|héllo→' \
                'Tom|31|1234567890|%|héllo→' \
                'zero' 'zero' 'zero' \
                'A1|B2|C3' \
                '100%'
            cat "$work/pct.out"
            printf '\n'
            printf 'a\na\na\n'
        } >"$work/s3.expected"
        if cmp -s "$work/s3.expected" "$work/s3.out"; then
            ok "S3: three types x zero/%s/%d/%%/mixed/UTF-8, % and NUL match C"
        else
            bad "S3 bytes" "$(diff <(od -An -c "$work/s3.expected") <(od -An -c "$work/s3.out") | head -10 | tr '\n' ' ')"
        fi
    fi
    nprint=$(grep -c "warning: the '\.\.\.' arguments of 'print' are passed through unchecked" "$work/s3.log" || true)
    nprintln=$(grep -c "warning: the '\.\.\.' arguments of 'println' are passed through unchecked" "$work/s3.log" || true)
    ntotal=$(grep -c "warning: the '\.\.\.' arguments of" "$work/s3.log" || true)
    if [ "$nprint" = "1" ] && [ "$nprintln" = "1" ] && [ "$ntotal" = "2" ]; then
        ok "S3: one D035-W1 notice per method (CharStr recipe stays silent)"
    else
        bad "S3 warning count" "print=$nprint println=$nprintln total=$ntotal (want 1/1/2)"
    fi
fi

# ---- F1: LANG-37 `.format()` writes raw bytes (no printf parsing) ----------
# LANG-37 moved the template entry to `.format()`: the result is a `String`
# whose bytes are data (appends are byte writes, never a format string), and
# `print_to` / `println_to` write those bytes without parsing `%`. Before
# LANG-35 F1 a `%` in template text or in a `Str` / `String` value could be
# read by `vfprintf` with no matching actual. §4.82 / §4.78 freeze the
# opposite: format bytes are data. The fixture pins both modes and the shape.
cat >"$work/f1.ct" <<'CT'
void show(String s) {
    s.println_to(ct_str_stdout());
}
int main(void) {
    int x = 1;
    Str name = "50%";
    String s = "50%";
    Str f = "%s";
    Str n = "%n";
    Str pc = "%";
    String sf = "%s";
    String a = "100% {x}".format(); show(a); a.release();
    String b = "Hi {name}".format(); show(b); b.release();
    String c = "Hi {s}".format(); show(c); c.release();
    String d = "{f}".format(); show(d); d.release();
    String e = "{n}".format(); show(e); e.release();
    String g = "{pc}".format(); show(g); g.release();
    String h = "{sf}".format(); show(h); h.release();
    String i = "raw %s %n {x}".format(); show(i); i.release();
    String j = "s=%s {f}".format(); j.print_to(ct_str_stdout()); j.release();
    printf("|");
    return 0;
}
CT
if ! ( cd "$work" && "$CT" compile f1.ct -o f1.c ) >"$work/f1.log" 2>&1; then
    bad "F1 compile" "$(head -3 "$work/f1.log" | tr '\n' ' ')"
elif ! "$cc" -Wall -Wextra -std=c99 "$work/f1.c" -o "$work/f1.bin" 2>"$work/f1.cc"; then
    bad "F1 compile cc" "$(head -3 "$work/f1.cc" | tr '\n' ' ')"
elif "$work/f1.bin" >"$work/f1.out" 2>"$work/f1.err"; then
    {
        printf '%s\n' \
            '100% 1' \
            'Hi 50%' \
            'Hi 50%' \
            '%s' \
            '%n' \
            '%' \
            '%s' \
            'raw %s %n 1'
        printf '%s' 's=%s %s|'
    } >"$work/f1.expected"
    if cmp -s "$work/f1.expected" "$work/f1.out"; then
        ok "F1 compile: format text/Str/String '%', '%s' and '%n' stay data"
    else
        bad "F1 compile bytes" "$(diff <(od -An -c "$work/f1.expected") <(od -An -c "$work/f1.out") | head -10 | tr '\n' ' ')"
    fi
    if grep -qF 'ct_str_alloc("100% ", ' "$work/f1.c" \
       && grep -qF 'ct_str_append_int(&' "$work/f1.c" \
       && grep -qF 'String_println_to(&s, ct_str_stdout())' "$work/f1.c" \
       && ! grep -Eq 'ct_str_emit_raw\([01],' "$work/f1.c"; then
        ok "F1 emitted: alloc + append_int sink, println_to writes raw bytes"
    else
        bad "F1 emitted shape" "$(grep -E 'ct_str_alloc|ct_str_append|String_println_to' "$work/f1.c" | head -6 | tr '\n' ' ')"
    fi
else
    bad "F1 compile run" "exit $? $(head -2 "$work/f1.err" | tr '\n' ' ')"
fi

cat >"$work/f1b.ct" <<'CT'
import core::Str;
import core::String;
void show(String s) {
    s.println_to(ct_str_stdout());
}
int main(void) {
    int x = 1;
    Str name = "50%";
    String s = "50%";
    Str f = "%s";
    String a = "100% {x}".format(); show(a); a.release();
    String b = "Hi {name}".format(); show(b); b.release();
    String c = "Hi {s}".format(); show(c); c.release();
    String d = "{f}".format(); show(d); d.release();
    return 0;
}
CT
rm -rf "$work/f1b.mod"
if ! ( cd "$work" && "$CT" build f1b.ct -o f1b.bin ) >"$work/f1b.log" 2>&1; then
    bad "F1 build" "$(head -3 "$work/f1b.log" | tr '\n' ' ')"
elif "$work/f1b.bin" >"$work/f1b.out" 2>"$work/f1b.err"; then
    printf '%s\n' '100% 1' 'Hi 50%' 'Hi 50%' '%s' >"$work/f1b.expected"
    if cmp -s "$work/f1b.expected" "$work/f1b.out"; then
        ok "F1 build: same format bytes as compile (multi-unit path)"
    else
        bad "F1 build bytes" "$(diff <(od -An -c "$work/f1b.expected") <(od -An -c "$work/f1b.out") | head -10 | tr '\n' ' ')"
    fi
else
    bad "F1 build run" "exit $? $(head -2 "$work/f1b.err" | tr '\n' ' ')"
fi

# ---- F9: `ct build` compiles templates with no Str / String placeholder ----
# REV F9 (rev2 §3): the F1 fix sends every literal segment through
# `ct_str_emit_raw`, a `static inline` declared in `Str.shim.h`. A template
# whose placeholders are only `int` / `char *` (or that has none at all) then
# references no `Str` / `String` unit, so the product used to call
# `ct_str_emit_raw` with no shim include and no core `-I`: `cc` rejected the
# undeclared function (build rc=1) while `ct check` and `build --emit-c`
# stayed green. These cases drive the real `ct build` (which runs cc), not
# only `--emit-c`.
f9_build() { # <tag> <body> <expected>
    tag=$1; body=$2; want=$3
    cat >"$work/$tag.ct" <<CT
int main(void) {
$body
    return 0;
}
CT
    if ! ( cd "$work" && "$CT" build "$tag.ct" -o "$tag.bin" ) >"$work/$tag.log" 2>&1; then
        bad "F9 $tag build" "$(head -4 "$work/$tag.log" | tr '\n' ' ')"
        return 1
    fi
    if ! "$work/$tag.bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "F9 $tag run" "exit $? $(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
    if ! printf '%s\n' "$want" | cmp -s - "$work/$tag.out"; then
        bad "F9 $tag bytes" "$(od -An -c "$work/$tag.out" | head -2 | tr '\n' ' ')"
        return 1
    fi
    ok "F9 $tag: ct build compiles and runs ($want)"
}
f9_build f9_lit '    String r = "{{}}".format();
    r.println_to(ct_str_stdout());
    r.release();' '{}'
f9_build f9_int '    int n = 1;
    String r = "x {n}".format();
    r.println_to(ct_str_stdout());
    r.release();' 'x 1'
f9_build f9_cptr '    char *who = "Ct";
    String r = "hi {who}".format();
    r.println_to(ct_str_stdout());
    r.release();' 'hi Ct'

# The product must carry the shim declaration (or the core include root): pin
# the include the fix adds, so a later emitter change cannot regress to a bare
# `ct_str_emit_raw` call hidden behind a green `--emit-c`.
if [ -f "$work/.ctbuild/f9_int.c" ] \
   && grep -q '#include "Str.shim.h"' "$work/.ctbuild/f9_int.c"; then
    ok "F9 emit: the int-only format unit includes Str.shim.h"
else
    bad "F9 emit" "no Str.shim.h include in $work/.ctbuild/f9_int.c"
fi

# ---- J8: the 32 KB stack threshold (S1a) ----------------------------------
# The kernel copies the format range onto the stack, so at and above
# `CT_STR_EMIT_STACK_CAP` (32768) the range is written as raw bytes and `%` is
# no longer a conversion. Pin the constant, both sides of the boundary, and the
# emitted shape, so a later "always vfprintf" change cannot silently reintroduce
# a full-string stack copy for a long message.
rep() { # <n> <char>
    head -c "$1" /dev/zero | tr '\0' "$2"
}
j8_case() { # <tag> <receiver-len>
    tag=$1; n=$2
    { printf 'int main(void)\n{\n    "'
      rep $((n - 2)) 'x'
      printf '%%s".println("Z");\n    return 0;\n}\n'
    } >"$work/$tag.ct"
    if ! ( cd "$work" && "$CT" build "$tag.ct" -o "$tag.bin" ) >"$work/$tag.log" 2>&1; then
        bad "J8 $tag build" "$(head -3 "$work/$tag.log" | tr '\n' ' ')"
        return 1
    fi
    if ! "$work/$tag.bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "J8 $tag run" "exit $? $(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
}
if grep -qE '^#define CT_STR_EMIT_STACK_CAP 32768$' "$shim"; then
    ok "J8: CT_STR_EMIT_STACK_CAP is 32768"
else
    bad "J8 constant" "$(grep -n 'CT_STR_EMIT_STACK_CAP' "$shim" | head -2 | tr '\n' ' ')"
fi
if grep -q 'fwrite(fmt, 1, (size_t)n, stdout)' "$shim"; then
    ok "J8: >= cap goes through a raw fwrite"
else
    bad "J8 raw path" "fwrite(fmt, 1, (size_t)n, stdout) is missing"
fi
if j8_case j8_low 32767; then
    got=$(wc -c <"$work/j8_low.out" | tr -d ' ')
    tail3=$(tail -c 3 "$work/j8_low.out" | od -An -c | tr -s ' ' ' ')
    if [ "$got" = "32767" ] && printf '%s' "$tail3" | grep -q 'x Z'; then
        ok "J8: 32767 bytes is a format string (\"%s\" -> Z, ${got} bytes)"
    else
        bad "J8 32767" "bytes=$got tail=$tail3"
    fi
fi
if j8_case j8_high 32768; then
    got=$(wc -c <"$work/j8_high.out" | tr -d ' ')
    tail3=$(tail -c 3 "$work/j8_high.out" | od -An -c | tr -s ' ' ' ')
    if [ "$got" = "32769" ] && printf '%s' "$tail3" | grep -q '% s'; then
        ok "J8: 32768 bytes is data (\"%s\" stays, ${got} bytes)"
    else
        bad "J8 32768" "bytes=$got tail=$tail3"
    fi
fi

[ "$fail" -eq 0 ] && echo "lang35_print: OK ($pass checks)"
exit "$fail"
