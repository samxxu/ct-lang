#!/usr/bin/env bash
# CORE-STR / SH-150: the `Str` factories and the `ct_str_view` withdrawal.
#
# Claims:
#   A. `Str::from_char_str(const char *)` answers a borrowed view of a
#      NUL-terminated source and `Str::from_bytes(const char *, int)` a view of
#      exactly `len` bytes (an embedded `\0` is data);
#   B. NULL and `len < 0` normalise to `{ptr=0,len=0}`, never a crash;
#   C. `char *.to_str()` is the same factory (identical bytes and length), and
#      the view BORROWS: mutating the source is visible through the view and
#      the emitted factory body contains no allocation/copy;
#   D. an owning `String` is not accepted as a C string (the factory cannot
#      silently hold an untracked owner), and SH-106's tracked-owner escape
#      lint still fires for `String.as_str()` -- the new entry points do not
#      weaken the lifetime check;
#   E. the borrow is real: under ASan a view that outlives its local source is
#      a stack-use-after-return (negative, clang only; GCC has no
#      stack-use-after-return detection and reports a skip).
#
# Usage: bash test/ast/core_str_factories.sh <ct-ast>
set -u

CT=${1:?usage: core_str_factories.sh <ct-ast>}
case "$CT" in
    /*) ;;
    *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/corestr.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
pass=0
fail=0
skip=0
ok()   { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad()  { fail=$((fail + 1)); printf 'FAIL core-str: %s%s\n' "$1" "${2:+: $2}" >&2; }
note() { skip=$((skip + 1)); printf 'skip %s: %s\n' "$1" "$2"; }

# mk <tag> <<'CT' ... CT  : one program directory for build / check.
mk() {
    mkdir -p "$work/$1"
    cat >"$work/$1/prog.ct"
}

# build_ok <tag>: build the fixture; stderr/stdout stay in the tag's log.
build_ok() {
    tag=$1
    if ( cd "$root" && "$CT" build "$work/$tag/prog.ct" -o "$work/$tag.bin" ) \
            >"$work/$tag.build" 2>&1; then
        return 0
    fi
    bad "$tag build" "$(head -3 "$work/$tag.build" | tr '\n' ' ')"
    return 1
}

# run_case <tag> <expected-stdout>: build, run and compare byte for byte.
run_case() {
    tag=$1
    exp=$2
    build_ok "$tag" || return 1
    if ! "$work/$tag.bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "$tag run" "$(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
    printf '%s' "$exp" >"$work/$tag.exp"
    if ! cmp -s "$work/$tag.exp" "$work/$tag.out"; then
        bad "$tag output" "$(od -An -c "$work/$tag.out" | head -3 | tr '\n' ' ')"
        return 1
    fi
    ok "$tag"
    return 0
}

# check_ok <tag>: the semantic entry accepts the same fixture.
check_ok() {
    tag=$1
    if ( cd "$root" && "$CT" check "$work/$tag/prog.ct" ) \
            >"$work/$tag.check" 2>&1; then
        ok "$tag (ct check clean)"
    else
        bad "$tag ct check" "$(head -3 "$work/$tag.check" | tr '\n' ' ')"
    fi
}

# emit_compile <tag>: single-file emission of the fixture (consumer path).
emit_compile() {
    tag=$1
    if ( cd "$root" && "$CT" --allow-c-boundary "$work/$tag/prog.ct" \
            -o "$work/$tag.c" ) >"$work/$tag.emit" 2>&1; then
        return 0
    fi
    bad "$tag emit" "$(head -3 "$work/$tag.emit" | tr '\n' ' ')"
    return 1
}

# body <file> <function>: the definition body, from the `NAME(` line to `}`.
body() {
    awk -v sig="$2(" '
        index($0, sig) > 0 && /\) \{$/ { f = 1 }
        f { print }
        f && /^}$/ { exit }
    ' "$1"
}

echo "== A/B: factories and normalisation =="

mk char-str <<'CT'
int main(void)
{
    Str s = Str::from_char_str("hello");
    printf("%d\n", s.len());
    s.println();
    return 0;
}
CT
run_case char-str '5
hello
'

mk null-empty <<'CT'
int main(void)
{
    Str a = Str::from_char_str(0);
    Str b = Str::from_bytes(0, 3);
    Str c = Str::from_bytes("abc", -1);
    printf("%d %d %d\n", a.len(), b.len(), c.len());
    a.println();
    b.println();
    c.println();
    return 0;
}
CT
run_case null-empty '0 0 0



'

mk bytes-nul <<'CT'
int main(void)
{
    Str s = Str::from_bytes("a\0b", 3);
    printf("%d %d %d %d\n", s.len(), s.byte_at(0), s.byte_at(1), s.byte_at(2));
    return 0;
}
CT
run_case bytes-nul '3 97 0 98
'
check_ok bytes-nul

mk from-char-nul <<'CT'
int main(void)
{
    char buf[8] = "hi";
    Str s = Str::from_char_str(buf);
    printf("%d\n", s.len());
    return 0;
}
CT
run_case from-char-nul '2
'

echo "== C: to_str is the same borrowed factory =="

mk to-str <<'CT'
int main(void)
{
    char *p = "hello";
    Str a = p.to_str();
    Str b = Str::from_char_str(p);
    a.println();
    printf("%d %d\n", a.len(), b.len());
    return 0;
}
CT
run_case to-str 'hello
5 5
'
check_ok to-str

mk borrow-mutate <<'CT'
int main(void)
{
    char buf[8] = "hello";
    Str v = buf.to_str();
    printf("%d\n", v.byte_at(0));
    buf[0] = 'H';
    v.println();
    printf("%d\n", v.byte_at(0));
    return 0;
}
CT
run_case borrow-mutate '104
Hello
72
'
check_ok borrow-mutate

echo "== C: the emitted factories allocate and copy nothing =="

mk emitted <<'CT'
int main(void)
{
    Str a = Str::from_char_str("hello");
    Str b = Str::from_bytes("a\0b", 3);
    printf("%d %d\n", a.len(), b.len());
    return 0;
}
CT
if emit_compile emitted; then
    c="$work/emitted.c"
    fc=$(body "$c" ct_Str_from_char_str)
    fb=$(body "$c" ct_Str_from_bytes)
    if [ -n "$fc" ] && [ -n "$fb" ]; then
        ok "both factories are emitted"
    else
        bad "factory definitions" "missing ct_Str_from_char_str / ct_Str_from_bytes"
    fi
    if printf '%s\n' "$fc" | grep -Fq 'ct_str_len(p)'; then
        ok "from_char_str scans the NUL with ct_str_len"
    else
        bad "from_char_str body" "$(printf '%s\n' "$fc" | tr '\n' ' ')"
    fi
    if printf '%s\n' "$fc" | grep -Fq 'ct_str_view(p, ct_str_len(p))' \
       && printf '%s\n' "$fb" | grep -Fq 'ct_str_view(p, len)'; then
        ok "both factories answer a ct_str_view of the caller's bytes"
    else
        bad "factory view" "$(printf '%s\n%s\n' "$fc" "$fb" | tr '\n' ' ')"
    fi
    if printf '%s\n' "$fc" "$fb" | grep -Eq 'malloc|calloc|realloc|memcpy|ct_str_alloc'; then
        bad "factory copy" "$(printf '%s\n%s\n' "$fc" "$fb" | tr '\n' ' ')"
    else
        ok "neither factory allocates or copies"
    fi
fi

echo "== C: to_str expands to the shared factory (no copy at the call site) =="
rm -rf "$work/to-str-mod"
mk to-str-mod <<'CT'
int main(void)
{
    char *p = "hello";
    Str s = p.to_str();
    s.println();
    return 0;
}
CT
mkdir -p "$work/to-str-mod-out"
if ( cd "$root" && "$CT" build --emit-c "$work/to-str-mod/prog.ct" \
        -o "$work/to-str-mod-out" ) >"$work/to-str-mod.emit" 2>&1; then
    if grep -Fq 'ct_Str_from_char_str' "$work/to-str-mod-out/prog.c"; then
        ok "to_str lowers to ct_Str_from_char_str at the call site"
    else
        bad "to_str lowering" "$(grep -n 'to_str' "$work/to-str-mod-out/prog.c" | tr '\n' ' ')"
    fi
    if ! grep -Fq 'ct_str_alloc' "$work/to-str-mod-out/prog.c"; then
        ok "to_str adds no allocation at the call site"
    else
        bad "to_str alloc" "ct_str_alloc appears in the consumer unit"
    fi
else
    bad "to_str emit" "$(head -3 "$work/to-str-mod.emit" | tr '\n' ' ')"
fi

echo "== D: the lifetime guard and the SH-106 lint stay in force =="

mk owner-negative <<'CT'
Str f(String s)
{
    return Str::from_char_str(s);
}
int main(void)
{
    String s = "abc";
    Str v = f(s);
    return v.len();
}
CT
if ( cd "$root" && "$CT" build "$work/owner-negative/prog.ct" \
        -o "$work/owner-negative.bin" ) >"$work/owner-negative.log" 2>&1; then
    bad "owner-negative" "an owning String was accepted as a C string"
elif grep -Eq "incompatible|cannot convert 'String'" "$work/owner-negative.log"; then
    ok "owner-negative (an owning String is not a C string)"
else
    bad "owner-negative diagnostic" "$(head -3 "$work/owner-negative.log" | tr '\n' ' ')"
fi

mk slice-negative <<'CT'
Str f(String s)
{
    return Str::from_bytes(s, 3);
}
int main(void)
{
    String s = "abc";
    Str v = f(s);
    return v.len();
}
CT
if ( cd "$root" && "$CT" build "$work/slice-negative/prog.ct" \
        -o "$work/slice-negative.bin" ) >"$work/slice-negative.log" 2>&1; then
    bad "bytes-negative" "an owning String was accepted as a byte range"
elif grep -Eq "incompatible|cannot convert 'String'" "$work/slice-negative.log"; then
    ok "bytes-negative (an owning String is not a byte range)"
else
    bad "bytes-negative diagnostic" "$(head -3 "$work/slice-negative.log" | tr '\n' ' ')"
fi

mk escape-lint <<'CT'
Str f(void)
{
    String s = "x".to_string();
    return s.as_str();
}
int main(void)
{
    Str v = f();
    return v.byte_at(0) == 'x' ? 0 : 1;
}
CT
if ( cd "$root" && "$CT" build "$work/escape-lint/prog.ct" \
        -o "$work/escape-lint.bin" ) >"$work/escape-lint.log" 2>&1; then
    if grep -Fq "borrowed 'Str' view escapes 'return'" "$work/escape-lint.log"; then
        ok "escape-lint (SH-106 still warns on a returned local owner view)"
    else
        bad "escape-lint warning" "$(head -3 "$work/escape-lint.log" | tr '\n' ' ')"
    fi
else
    bad "escape-lint build" "$(head -3 "$work/escape-lint.log" | tr '\n' ' ')"
fi
if ( cd "$root" && "$CT" check "$work/escape-lint/prog.ct" ) \
        >"$work/escape-lint.check" 2>&1; then
    bad "escape-lint ct check" "ct check accepted the escaped view"
elif grep -Fq "error: borrowed 'Str' view escapes" "$work/escape-lint.check"; then
    ok "escape-lint (ct check keeps it an error)"
else
    bad "escape-lint ct check" "$(head -3 "$work/escape-lint.check" | tr '\n' ' ')"
fi

echo "== E: ASan negative -- the view outlives its source =="

mk asan-escape <<'CT'
Str f(void)
{
    char buf[8] = "hello";
    return Str::from_char_str(buf);
}
int main(void)
{
    Str v = f();
    printf("%d\n", v.byte_at(0));
    return 0;
}
CT
if emit_compile asan-escape; then
    if "$cc" -std=c99 -fsanitize=address -fsanitize-address-use-after-return=always \
            -g "$work/asan-escape.c" -o "$work/asan-escape.bin" \
            >"$work/asan-escape.cc" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 "$work/asan-escape.bin" \
                >"$work/asan-escape.out" 2>"$work/asan-escape.err"; then
            bad "asan-escape" "the escaped borrow was not caught"
        elif grep -Fq 'stack-use-after-return' "$work/asan-escape.err"; then
            ok "asan-escape (from_char_str borrows; the escaped view dangles)"
        else
            bad "asan-escape" "$(head -3 "$work/asan-escape.err" | tr '\n' ' ')"
        fi
    else
        note "asan-escape" "no stack-use-after-return support: $(head -2 "$work/asan-escape.cc" | tr '\n' ' ')"
    fi
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'core-str: OK (%d checks, %d skipped)\n' "$pass" "$skip"
    exit 0
fi
printf 'core-str: FAIL (%d passed, %d failed, %d skipped)\n' "$pass" "$fail" "$skip"
exit 1
