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
#      `ct_str_emit_raw` / `printf` rows, no `String` / `malloc` / `str_concat`;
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
# LANG-32 F1: literal segments and `Str` / `String` placeholders go through the
# shim's raw adapter (`ct_str_emit_raw`), so template bytes are never a format
# string; only the scalar rows still spell `printf`.
if [ -f "$work/prog.c" ]; then
    seg="$work/prog.tmpl"
    grep -E '^        (ct_str_emit_raw|printf)\(' "$work/prog.c" >"$seg" 2>/dev/null || true
    if [ ! -s "$seg" ]; then
        bad "segment shape" "no ct_str_emit_raw / printf rows in the product"
    elif grep -Eq 'malloc|str_concat|String_' "$seg"; then
        bad "zero allocation" "$(tr '\n' ' ' <"$seg")"
    elif grep -qF 'ct_str_emit_raw(0, (int)((sizeof("Hello, ") - 1)), "Hello, ")' "$seg" \
         && grep -q 'printf("%s", (char \*)(name))' "$seg" \
         && grep -q 'printf("%d", (int)(age))' "$seg" \
         && grep -qF 'ct_str_emit_raw(1, 0, "")' "$seg"; then
        ok "segments: raw literal views, printf per scalar, one '\\n' for println"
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

# ---------------------------------------------------------------------------
# 6. REV F3/F7/F9/F10: template field paths obey ordinary `.` access, D035-3b
#    is one diagnostic per value position, and `{ ... }` initialisers (raw
#    text) are judged too.
# ---------------------------------------------------------------------------
cat >"$work/chainp.ct" <<'CT'
struct In { int age; }
struct Out { struct In *inner; }
int main(void) {
    struct In i;
    struct Out o;
    i.age = 7;
    o.inner = &i;
    "chain={o.inner.age}".println();
    return 0;
}
CT
if compile "$work/chainp.ct" "$work/chainp.c" >"$work/chainp.log" 2>&1; then
    bad "F3 pointer field path" "a pointer field path was accepted"
elif grep -qF "'.' cannot access field 'age' through a pointer receiver; use '->age'" "$work/chainp.log"; then
    ok "F3: {o.inner.age} is refused with the ordinary pointer-receiver diagnostic"
else
    bad "F3 pointer field text" "$(head -2 "$work/chainp.log")"
fi
cat >"$work/pfield.ct" <<'CT'
struct U { int age; }
int main(void) {
    struct U u;
    struct U *p = &u;
    u.age = 7;
    "{p.age}".println();
    return 0;
}
CT
if compile "$work/pfield.ct" "$work/pfield.c" >"$work/pfield.log" 2>&1; then
    bad "F3 pointer variable" "{p.age} was accepted"
elif grep -qF "'.' cannot access field 'age' through a pointer receiver; use '->age'" "$work/pfield.log"; then
    ok "F3: {p.age} on a pointer variable is refused"
else
    bad "F3 pointer variable text" "$(head -2 "$work/pfield.log")"
fi
cat >"$work/chainv.ct" <<'CT'
struct In { int age; }
struct Out { struct In inner; }
int main(void) {
    struct Out o;
    o.inner.age = 7;
    "chain={o.inner.age}".println();
    return 0;
}
CT
if compile "$work/chainv.ct" "$work/chainv.c" >"$work/chainv.log" 2>&1 \
   && cc_run "$work/chainv.c" "$work/chainv.bin" "$work/chainv.out" \
   && printf 'chain=7\n' | same "$work/chainv.out"; then
    ok "F3: a value field chain {o.inner.age} still compiles and runs"
else
    bad "F3 value chain" "$(head -2 "$work/chainv.log" 2>/dev/null)$(head -2 "$work/chainv.out.err" 2>/dev/null | tr '\n' ' ')"
fi
cat >"$work/nofield.ct" <<'CT'
struct In { int age; }
struct Out { struct In inner; }
int main(void) {
    struct Out o;
    o.inner.age = 7;
    "v={o.inner.nope}".println();
    return 0;
}
CT
if compile "$work/nofield.ct" "$work/nofield.c" >"$work/nofield.log" 2>&1; then
    bad "F9 field path name" "a missing field was accepted"
elif grep -qF "undefined name 'o.inner.nope' in a template placeholder" "$work/nofield.log"; then
    ok "F9: the field-path miss names the whole path (dots kept)"
else
    bad "F9 field path text" "$(head -2 "$work/nofield.log")"
fi

# one D035-3b per value position, positioned at the literal's `"`; check mode
# agrees with compile mode.
one_3b() { # <tag> <file> <line> <col>
    tag=$1; f=$2; ln=$3; col=$4
    if [ -f "$work/$tag.c.log" ]; then :; fi
    n=$(grep -cF "a template print is a statement and does not produce a value" "$work/$tag.c.log" 2>/dev/null || true)
    kre=0
    ( cd "$root" && "$CT" check "$f" ) >"$work/$tag.k.log" 2>&1 || kre=$?
    kn=$(grep -cF "a template print is a statement and does not produce a value" "$work/$tag.k.log" || true)
    if [ "$n" = "1" ] && [ "$kn" = "1" ] \
       && grep -qF "$f:$ln:$col: error: a template print is a statement" "$work/$tag.c.log" \
       && grep -qF "$f:$ln:$col: error: a template print is a statement" "$work/$tag.k.log"; then
        ok "F7: $tag is exactly one D035-3b at the literal's quote (compile and check)"
    else
        bad "F7 $tag" "compile=$n check=$kn $(head -2 "$work/$tag.c.log" | tr '\n' ' ')"
    fi
}
cat >"$work/varg.ct" <<'CT'
int id(int x) { return x; }
int main(void) {
    int n = 1;
    printf("%d\n", id("x {n}".println()));
    return 0;
}
CT
if compile "$work/varg.ct" "$work/varg.c" >"$work/varg.c.log" 2>&1; then
    bad "F7 argument" "a template print in a call argument was accepted"
else
    one_3b "varg" "$work/varg.ct" 4 23
fi
cat >"$work/vtern.ct" <<'CT'
int main(void) {
    int n = 1;
    int x = 1 ? "x {n}".println() : 2;
    return x;
}
CT
if compile "$work/vtern.ct" "$work/vtern.c" >"$work/vtern.c.log" 2>&1; then
    bad "F7 ternary" "a template print in a ternary arm was accepted"
else
    one_3b "vtern" "$work/vtern.ct" 3 17
fi
cat >"$work/vglob.ct" <<'CT'
int g = "x {n}".println();
int main(void) { return g; }
CT
if compile "$work/vglob.ct" "$work/vglob.c" >"$work/vglob.c.log" 2>&1; then
    bad "F7 global initialiser" "a template print in a global initialiser was accepted"
else
    one_3b "vglob" "$work/vglob.ct" 1 9
fi

# F10: the `{ ... }` initialiser is captured as raw text; a template print
# inside it must still be red at ct time, for every diagnostic class.
cat >"$work/varr.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { "x {n}".println(), 2 };
    return a[1];
}
CT
cat >"$work/varr1.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { "x {nme}".println(), 2 };
    return a[1];
}
CT
cat >"$work/varr4.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { "x {1+}".println(), 2 };
    return a[1];
}
CT
cat >"$work/vstruct.ct" <<'CT'
struct S { int x; }
int main(void) {
    int n = 1;
    struct S s = { .x = "x {n}".println() };
    return s.x;
}
CT
for v in varr varr1 varr4 vstruct; do
    rm -f "$work/$v.c"
    if compile "$work/$v.ct" "$work/$v.c" >"$work/$v.log" 2>&1; then
        bad "F10 $v" "a template print in a raw initialiser was accepted"
    elif ! grep -qF "a template print is a statement and does not produce a value" "$work/$v.log"; then
        bad "F10 $v text" "$(head -2 "$work/$v.log")"
    else
        kre=0
        ( cd "$root" && "$CT" check "$work/$v.ct" ) >"$work/$v.k.log" 2>&1 || kre=$?
        if [ "$kre" -ne 0 ]; then
            ok "F10: $v is red in compile and check (D035-3b), never reaches cc"
        else
            bad "F10 $v check" "ct check accepted the raw initialiser"
        fi
    fi
done

# LANG-34 / REV F13: the raw-initialiser text scan reuses F1's grouping rule.
# A template print whose literal receiver is wrapped in redundant *grouping*
# parentheses -- whitespace/comments around either side allowed -- is still a
# value position, so it is one D035-3b at the literal's `"`. A call's
# parentheses (`f("x").println(`) and a comma group (`(a, "x").println(`) are
# not a grouping and stay unstripped (the raw path never expanded ordinary
# method calls -- that pre-existing gap is not widened here). With no
# placeholder the same grouped literal is a `void` print used as a value and
# is D035-3b too; `{ f(), 2 }` is unchanged.
raw_3b() { # <tag> <file> <line> <col>
    tag=$1; f=$2; ln=$3; col=$4
    rm -f "$work/$tag.c"
    ckrc=0; krc=0
    ( cd "$root" && "$CT" compile "$f" -o "$work/$tag.c" ) >"$work/$tag.c.log" 2>&1 || ckrc=$?
    ( cd "$root" && "$CT" check "$f" ) >"$work/$tag.k.log" 2>&1 || krc=$?
    ck=$(grep -cF "a template print is a statement and does not produce a value" "$work/$tag.c.log" || true)
    kn=$(grep -cF "a template print is a statement and does not produce a value" "$work/$tag.k.log" || true)
    if [ "$ckrc" -ne 0 ] && [ "$krc" -ne 0 ] && [ "$ck" = "1" ] && [ "$kn" = "1" ] \
       && grep -qF "$f:$ln:$col: error: a template print is a statement" "$work/$tag.c.log" \
       && grep -qF "$f:$ln:$col: error: a template print is a statement" "$work/$tag.k.log" \
       && [ ! -e "$work/$tag.c" ]; then
        ok "LANG-34: $tag is one D035-3b at the literal's quote (compile+check, no product)"
    else
        bad "LANG-34 $tag" "compile=$ckrc/$ck check=$krc/$kn $(head -2 "$work/$tag.c.log" | tr '\n' ' ')"
    fi
}
cat >"$work/l34_paren.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { ("x {n}").println(), 2 };
    return a[1];
}
CT
raw_3b "l34_paren" "$work/l34_paren.ct" 3 19
cat >"$work/l34_paren2.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { (("x {n}")).println(), 2 };
    return a[1];
}
CT
raw_3b "l34_paren2" "$work/l34_paren2.ct" 3 20
cat >"$work/l34_desig.ct" <<'CT'
struct S { int x; }
int main(void) {
    int n = 1;
    struct S s = { .x = ("x {n}").println() };
    return s.x;
}
CT
raw_3b "l34_desig" "$work/l34_desig.ct" 4 26
cat >"$work/l34_undef.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { ("x {nme}").println(), 2 };
    return a[1];
}
CT
raw_3b "l34_undef" "$work/l34_undef.ct" 3 19
cat >"$work/l34_plain.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { ("x").println(), 2 };
    return a[1];
}
CT
raw_3b "l34_plain" "$work/l34_plain.ct" 3 19
cat >"$work/l34_wscom.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { ( /* c */ "x {n}" ) . println ( ), 2 };
    return a[1];
}
CT
raw_3b "l34_wscom" "$work/l34_wscom.ct" 3 28

# the grouping rule must not reach a call's parentheses or a comma group.
l34_quiet() { # <tag> <file>
    tag=$1; f=$2
    if ( cd "$root" && "$CT" compile "$f" -o "$work/$tag.c" ) >"$work/$tag.log" 2>&1 \
       && ! grep -qF "a template print is a statement" "$work/$tag.log"; then
        ok "LANG-34: $tag is not stripped as a receiver (rc 0, no D035-3b)"
    else
        bad "LANG-34 $tag" "$(head -2 "$work/$tag.log" | tr '\n' ' ')"
    fi
}
cat >"$work/l34_call.ct" <<'CT'
int f(char *s) { return s[0]; }
int main(void) {
    int n = 1;
    int a[2] = { (f("x {n}")).println(), 2 };
    return a[1];
}
CT
l34_quiet "l34_call" "$work/l34_call.ct"
cat >"$work/l34_comma.ct" <<'CT'
int main(void) {
    int n = 1;
    int a[2] = { (n, "x {n}").println(), 2 };
    return a[1];
}
CT
l34_quiet "l34_comma" "$work/l34_comma.ct"

# an ordinary call in a raw initialiser, and a grouped literal that is not a
# receiver, both stay green and run.
cat >"$work/l34_method.ct" <<'CT'
int f(void) { return 1; }
int main(void) {
    int a[2] = { f(), 2 };
    return a[0] == 1 ? 0 : 1;
}
CT
if compile "$work/l34_method.ct" "$work/l34_method.c" >"$work/l34_method.log" 2>&1 \
   && cc_run "$work/l34_method.c" "$work/l34_method.bin" "$work/l34_method.out"; then
    ok "LANG-34: { f(), 2 } is unchanged (compiles and runs)"
else
    bad "LANG-34 method call" "$(head -2 "$work/l34_method.log" 2>/dev/null | tr '\n' ' ')"
fi
cat >"$work/l34_pos.ct" <<'CT'
int main(void) {
    char *a[2] = { ("x {n}"), "plain" };
    return a[0][0] == 'x' ? 0 : 1;
}
CT
if compile "$work/l34_pos.ct" "$work/l34_pos.c" >"$work/l34_pos.log" 2>&1 \
   && cc_run "$work/l34_pos.c" "$work/l34_pos.bin" "$work/l34_pos.out"; then
    ok "LANG-34: a grouped literal that is not a receiver stays green and runs"
else
    bad "LANG-34 grouped literal" "$(head -2 "$work/l34_pos.log" 2>/dev/null | tr '\n' ' ')"
fi

[ "$fail" -eq 0 ] && echo "lang32_t: OK ($pass checks)"
exit "$fail"
