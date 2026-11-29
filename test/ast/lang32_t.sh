#!/usr/bin/env bash
# LANG-32 S2 / D-035 D2: template literals (`{ident}` / `{a.b.c}`, `{{` / `}}`).
#
# The claims this fixture pins (issue §5 S2, D-035 D2/D5/D6):
#   1. `"…{name}…".println()` expands to segmented writes with the right bytes;
#      `print` adds nothing, `println` adds exactly one '\n';
#   2. `{{` / `}}` are literal braces; field paths (`{user.name}`), `String`,
#      `char *`, `int`, `long` and `bool` render through the D2.6 table;
#   3. the four compile-time error classes are red with the frozen texts:
#      D035-1 (undefined name), D035-2 (type whitelist), D035-3 (extra
#      arguments), D035-4 (`{}` / unclosed / lone `}` / `{1+}` / `\` + brace),
#      plus D035-3b for a template in a value position;
#   4. a synthesized `printf` is registered as an I/O call, so the *unit* gets
#      `#include <stdio.h>`; a `Str`-only template adds no header (its include
#      set equals a plain `Str` print's);
#   5. the expansion allocates nothing: the template's own statements are
#      `Str_print` / `printf` rows, no `String` / `malloc` / `str_concat`;
#   6. `ct compile` and `ct build` agree byte for byte, and `ct check` accepts;
#   7. freestanding has no `Str` view: the template is D035-6's first line.
#
# Usage: bash test/ast/lang32_t.sh <ct-ast>
set -u
CT=${1:?usage: lang32_t.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang32t.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang32t: %s%s\n' "$1" "${2:+: $2}" >&2; }

compile() { # <src> <out.c> [extra flags...]
    src=$1; outc=$2; shift 2
    ( cd "$root" && "$CT" compile "$@" "$src" -o "$outc" )
}
build_emit() { # <src> <outdir>
    mkdir -p "$2"
    ( cd "$root" && "$CT" build --emit-c "$1" -o "$2" )
}
cc_run() { # <c-file> <bin> <out>
    "$cc" -Wall -Wextra -std=c99 -I "$(dirname "$1")" "$1" -o "$2" 2>"$2.cc" || return 1
    [ -s "$2.cc" ] && return 2
    "$2" >"$3" 2>"$3.err"
}
cc_mod_run() { # <moddir> <bin> <out>
    "$cc" -Wall -Wextra -std=c99 -I "$1" "$1"/*.c -o "$2" 2>"$2.cc" || return 1
    [ -s "$2.cc" ] && return 2
    "$2" >"$3" 2>"$3.err"
}
same() { cmp -s - "$1"; }
# expect_error <tag> <src> <text> [flags...]: the compile must fail with <text>
expect_error() {
    tag=$1; src=$2; want=$3; shift 3
    if compile "$src" "$work/err.c" "$@" >"$work/err.log" 2>&1; then
        bad "$tag" "the source compiled"
    elif grep -qF -- "$want" "$work/err.log"; then
        ok "$tag"
    else
        bad "$tag text" "$(head -2 "$work/err.log")"
    fi
}

# ---------------------------------------------------------------------------
# 1. the happy path: segments, `print` / `println`, escapes, field paths
# ---------------------------------------------------------------------------
cat >"$work/prog.ct" <<'CT'
struct User { int age; String name; }
int main(void) {
    char *name = "Ct";
    int age = 5;
    long big = 7000000000L;
    _Bool yes = 1;
    struct User u;
    u.name = str_dup("Ann");
    u.age = 30;
    "Hello, {name}! I am {age} years old.".println();
    "{{braces}} {u.name} {u.age} {big} {yes}.".println();
    "no-newline:{age}".print();
    "|".println();
    u.name.release();
    return 0;
}
CT
if ! compile "$work/prog.ct" "$work/prog.c" >"$work/prog.log" 2>&1; then
    bad "ct compile template" "$(head -2 "$work/prog.log")"
elif ! cc_run "$work/prog.c" "$work/prog.bin" "$work/prog.out"; then
    bad "compile product" "$(head -3 "$work/prog.bin.cc" 2>/dev/null | tr '\n' ' ')"
else
    cat >"$work/prog.expected" <<'OUT'
Hello, Ct! I am 5 years old.
{braces} Ann 30 7000000000 1.
no-newline:5|
OUT
    if same "$work/prog.out" <"$work/prog.expected"; then
        ok "compile: segments, {{ }} escapes, field path, String/long/_Bool, print vs println"
    else
        bad "compile output" "$(od -An -c "$work/prog.out" | head -3 | tr '\n' ' ')"
    fi
fi

# D2.7: the expansion is segmented writes -- no String, no malloc, no concat.
if [ -f "$work/prog.c" ]; then
    seg="$work/prog.tmpl"
    grep -E '^        (Str_print|printf)\(' "$work/prog.c" >"$seg" 2>/dev/null || true
    if [ ! -s "$seg" ]; then
        bad "segment shape" "no Str_print / printf rows in the product"
    elif grep -Eq 'malloc|str_concat|String_' "$seg"; then
        bad "zero allocation" "$(tr '\n' ' ' <"$seg")"
    elif grep -q 'Str_print(&((struct Str){ (char \*)"Hello, "' "$seg" \
         && grep -q 'printf("%s", (char \*)(name))' "$seg" \
         && grep -q 'printf("%d", (int)(age))' "$seg" \
         && grep -q 'Str_print(&((struct Str){ (char \*)"\\n"' "$seg"; then
        ok "segments: literal Str views, printf per scalar, one '\\n' for println"
    else
        bad "segment rows" "$(head -4 "$seg" | tr '\n' ' ')"
    fi
fi

# ---------------------------------------------------------------------------
# 2. compile / build agreement (D5)
# ---------------------------------------------------------------------------
if build_emit "$work/prog.ct" "$work/prog.mod" >"$work/prog.b.log" 2>&1 \
   && cc_mod_run "$work/prog.mod" "$work/prog.bbin" "$work/prog.bout"; then
    if cmp -s "$work/prog.out" "$work/prog.bout"; then
        ok "ct build: same bytes as ct compile"
    else
        bad "build output differs" "$(od -An -c "$work/prog.bout" | head -2 | tr '\n' ' ')"
    fi
else
    bad "ct build template" "$(head -3 "$work/prog.b.log")"
fi

# ---------------------------------------------------------------------------
# 3. four compile-time error classes + D035-3b
# ---------------------------------------------------------------------------
cat >"$work/e1.ct" <<'CT'
int main(void) {
    "x {nme}".println();
    return 0;
}
CT
expect_error "D035-1" "$work/e1.ct" "undefined name 'nme' in a template placeholder"
# the position is the literal's opening quote, not the method name
if grep -q "^$work/e1.ct:2:5: error: undefined name 'nme'" "$work/err.log" 2>/dev/null; then
    ok "D035-1 position: the literal's quote column"
else
    bad "D035-1 position" "$(head -1 "$work/err.log" 2>/dev/null)"
fi

cat >"$work/e2.ct" <<'CT'
struct Point { int x; }
int main(void) {
    struct Point p;
    p.x = 1;
    "p={p}".println();
    return 0;
}
CT
expect_error "D035-2" "$work/e2.ct" "cannot format 'struct Point' in a template placeholder; supported types are 'Str', 'String', 'char *', 'int', 'long', 'bool' -- convert the value first (for example '.to_str()')"

cat >"$work/e3.ct" <<'CT'
int main(void) {
    int n = 1;
    "x {n}".println(n);
    return 0;
}
CT
expect_error "D035-3" "$work/e3.ct" "a template literal takes no extra arguments; move the value into a '{...}' placeholder or bind the format string to a 'char *'"

cat >"$work/e4.ct" <<'CT'
int main(void) {
    int n = "x{n}".println();
    return 0;
}
CT
expect_error "D035-3b" "$work/e4.ct" "a template print is a statement and does not produce a value"

# T-4: one malformed shape per D035-4 <detail>
mk_bad() { # <file> <literal body>
    cat >"$1" <<CT
int main(void) {
    "$2".println();
    return 0;
}
CT
}
mk_bad "$work/d1.ct" '{}'
expect_error "D035-4 empty" "$work/d1.ct" "malformed template placeholder: empty placeholder '{}' (escape literal braces as '{{' and '}}')"
mk_bad "$work/d2.ct" 'x {'
expect_error "D035-4 unclosed" "$work/d2.ct" "malformed template placeholder: unclosed placeholder (escape literal braces as '{{' and '}}')"
mk_bad "$work/d3.ct" 'x }'
expect_error "D035-4 lone brace" "$work/d3.ct" "malformed template placeholder: a '}' without a matching '{' (escape literal braces as '{{' and '}}')"
mk_bad "$work/d4.ct" '{1+}'
expect_error "D035-4 not a name" "$work/d4.ct" "a placeholder takes a name or a field path"
mk_bad "$work/d5.ct" '\{x}'
expect_error "D035-4 backslash" "$work/d5.ct" "a backslash before a brace is not an escape"
mk_bad "$work/d6.ct" '{xs[0]}'
if compile "$work/d6.ct" "$work/d6.c" >"$work/d6.log" 2>&1; then
    bad "D035-4 subscript" "a subscript placeholder was accepted (this version is field paths only)"
elif grep -qF "a placeholder takes a name or a field path" "$work/d6.log"; then
    ok "D035-4 subscript: {expr} stays a field path in this version (errata)"
else
    bad "D035-4 subscript text" "$(head -2 "$work/d6.log")"
fi

# ---------------------------------------------------------------------------
# 4. the synthesized printf drives <stdio.h>; a Str-only template does not
# ---------------------------------------------------------------------------
cat >"$work/hdr.ct" <<'CT'
int main(void) {
    int n = 7;
    "n={n}".println();
    return 0;
}
CT
rm -rf "$work/hdr.mod"
if build_emit "$work/hdr.ct" "$work/hdr.mod" >"$work/hdr.log" 2>&1; then
    if grep -q '^#include <stdio.h>' "$work/hdr.mod/hdr.c" \
       && grep -q 'printf("%d", (int)(n))' "$work/hdr.mod/hdr.c"; then
        ok "scalar placeholder: the unit gets <stdio.h> and printf(\"%d\")"
    else
        bad "printf header" "$(head -6 "$work/hdr.mod/hdr.c" 2>/dev/null | tr '\n' ' ')"
    fi
else
    bad "printf header build" "$(head -2 "$work/hdr.log")"
fi

cat >"$work/hstr.ct" <<'CT'
int main(void) {
    Str s = "hi";
    "s={s}".println();
    return 0;
}
CT
cat >"$work/hplain.ct" <<'CT'
int main(void) {
    "x".println();
    return 0;
}
CT
rm -rf "$work/hstr.mod" "$work/hplain.mod"
if build_emit "$work/hstr.ct" "$work/hstr.mod" >"$work/hstr.log" 2>&1 \
   && build_emit "$work/hplain.ct" "$work/hplain.mod" >"$work/hplain.log" 2>&1; then
    if grep -q '^#include <stdio.h>' "$work/hstr.mod/hstr.c"; then
        bad "Str-only header" "the template pulled <stdio.h> without a printf row"
    elif grep -q 'printf(' "$work/hstr.mod/hstr.c"; then
        bad "Str-only printf" "a Str-only template emitted a printf call"
    elif cmp -s <(grep '^#include <' "$work/hstr.mod/hstr.c") \
                <(grep '^#include <' "$work/hplain.mod/hplain.c"); then
        ok "Str-only placeholder: system include set equals a plain Str print, no printf"
    else
        bad "Str-only header set" "$(grep '^#include <' "$work/hstr.mod/hstr.c" | tr '\n' ' ')"
    fi
else
    bad "Str-only header build" "$(head -2 "$work/hstr.log" "$work/hplain.log" 2>/dev/null | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# 5. mode agreement and freestanding
# ---------------------------------------------------------------------------
kre=0
( cd "$root" && "$CT" check "$work/prog.ct" ) >/dev/null 2>&1 || kre=$?
if [ "$kre" -eq 0 ]; then
    ok "ct check accepts the template program"
else
    bad "ct check" "exit $kre"
fi
cat >"$work/fs.ct" <<'CT'
int main(void) {
    "x {1}".println();
    return 0;
}
CT
expect_error "D035-6 first line" "$work/fs.ct" "a template literal needs the built-in 'Str' view; it is not available in a freestanding build" --freestanding
# the layer really is absent (probed before D035-6 is believed)
cat >"$work/fsprobe.ct" <<'CT'
int main(void) {
    Str s = "x";
    s.println();
    return 0;
}
CT
if compile "$work/fsprobe.ct" "$work/fsprobe.c" --freestanding >"$work/fsprobe.log" 2>&1; then
    bad "freestanding layer probe" "Str resolved under --freestanding"
elif grep -qF "no method 'println' for type 'Str'" "$work/fsprobe.log"; then
    ok "freestanding probe: the built-in layer is not loaded"
else
    bad "freestanding layer probe text" "$(head -2 "$work/fsprobe.log")"
fi

[ "$fail" -eq 0 ] && echo "lang32_t: OK ($pass checks)"
exit "$fail"
