#!/usr/bin/env bash
# LANG-32 S2 / D-035 D2 + LANG-37 S0: template literals live only in `.format()`.
#
# The claims this fixture pins (LANG-37 §2 S0/S1/S3, D-035 D2/D5/D6):
#   1. `.format()` expands the placeholder table into one owning `String`
#      (literal segments, `{{` / `}}`, field paths, Str/String/char*\/int/long/
#      bool) and writes bytes, never a C format string;
#   2. the expansion shape is `ct_str_alloc` + `ct_str_append*` rows (D2.7's
#      zero-allocation promise is retired with LANG-37: the sink allocates);
#   3. `print` / `println` are pure pass-through: `"a {x}".println()` prints the
#      literal braces, `"{\"a\":1}".println()` is no longer a malformed template,
#      and `to_string()` / `.len()` keep their data semantics;
#   4. the four compile-time error classes fire on `.format()` with the frozen
#      texts (D035-1 undefined, D035-2 whitelist, extra arguments, D035-4
#      malformed shapes), plus the pointer-field-path rules;
#   5. `ct compile` / `ct build` / `ct check` agree, and the format path needs
#      the `Str` + `String` layer (freestanding names it);
#   6. the unit gets the shared `Str.shim.h` prologue (append kernels) and the
#      `String` unit, with no `ct_str_emit_raw` rows from the print path.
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
# 1. the happy path: segments, escapes, field paths, the whitelist
# ---------------------------------------------------------------------------
cat >"$work/prog.ct" <<'CT'
struct User { int age; String name; }
void show(String s) {
    s.println_to(ct_str_stdout());
}
int main(void) {
    char *name = "Ct";
    int age = 5;
    long big = 7000000000L;
    _Bool yes = 1;
    struct User u;
    u.name = "Ann".to_string();
    u.age = 30;
    String a = "Hello, {name}! I am {age} years old.".format();
    show(a);
    a.release();
    String b = "{{braces}} {u.name} {u.age} {big} {yes}.".format();
    show(b);
    b.release();
    String c = "no-newline:{age}".format();
    c.print_to(ct_str_stdout());
    c.release();
    "|".println();
    u.name.release();
    return 0;
}
CT
if ! compile "$work/prog.ct" "$work/prog.c" >"$work/prog.log" 2>&1; then
    bad "ct compile format" "$(head -2 "$work/prog.log")"
elif ! cc_run "$work/prog.c" "$work/prog.bin" "$work/prog.out"; then
    bad "compile product" "$(head -3 "$work/prog.bin.cc" 2>/dev/null | tr '\n' ' ')"
else
    cat >"$work/prog.expected" <<'OUT'
Hello, Ct! I am 5 years old.
{braces} Ann 30 7000000000 true.
no-newline:5|
OUT
    if same "$work/prog.out" <"$work/prog.expected"; then
        ok "compile: segments, {{ }} escapes, field path, String/long/_Bool, print_to vs println_to"
    else
        bad "compile output" "$(od -An -c "$work/prog.out" | head -3 | tr '\n' ' ')"
    fi
fi

# LANG-37 S1 / J5': the retired D2.7 shape is replaced by the expansion shape:
# one `ct_str_alloc` first segment, then `ct_str_append*` rows; the print path
# no longer produces `ct_str_emit_raw` rows.
if [ -f "$work/prog.c" ]; then
    # Inspect only the two `__ct_fmt` statement-expression rows: the spliced
    # layer itself defines ct_str_alloc and String_* symbols, so a whole-file
    # grep would be meaningless.
    shape="$work/prog.shape"
    grep -F '__ct_fmt' "$work/prog.c" >"$shape" 2>/dev/null || true
    if [ ! -s "$shape" ]; then
        bad "format shape" "no __ct_fmt statement-expression rows in the product"
    elif grep -Eq 'malloc|str_concat' "$shape"; then
        bad "format allocation" "$(tr '\n' ' ' <"$shape")"
    elif grep -qF 'ct_str_alloc("Hello, ", (int)((sizeof("Hello, ") - 1)))' "$shape" \
         && grep -qF 'ct_str_append_lit(&' "$shape" \
         && grep -qF 'ct_str_append_int(&' "$shape" \
         && grep -qF 'ct_str_append(&' "$shape" \
         && grep -qF 'ct_str_append_bool(&' "$shape" \
         && grep -qF 'String_println_to(&s, ct_str_stdout())' "$work/prog.c"; then
        ok "format shape: ct_str_alloc first segment + append/append_int/append_bool rows"
    else
        bad "format rows" "$(head -4 "$shape" | tr '\n' ' ')"
    fi
    if grep -Eq 'ct_str_emit_raw\([01],' "$work/prog.c"; then
        bad "print raw rows" "a print/println row still calls ct_str_emit_raw"
    else
        ok "print rows: no ct_str_emit_raw calls (print/println are pass-through)"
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
    bad "ct build format" "$(head -3 "$work/prog.b.log")"
fi

# ---------------------------------------------------------------------------
# 3. print / println pass-through and the zero-pollution baseline (J4)
# ---------------------------------------------------------------------------
cat >"$work/pass.ct" <<'CT'
int main(void) {
    "a {n}".println();
    "{\"a\":1}".println();
    "{{a}}".println();
    String t = "n={n}".to_string();
    t.println();
    t.release();
    int l = "{\"a\":1}".len();
    if (l == 7) "len7".println(); else "badlen".println();
    return 0;
}
CT
if ! compile "$work/pass.ct" "$work/pass.c" >"$work/pass.log" 2>&1 \
   || ! cc_run "$work/pass.c" "$work/pass.bin" "$work/pass.out"; then
    bad "pass-through compile" "$(head -2 "$work/pass.log" "$work/pass.bin.cc" 2>/dev/null | tr '\n' ' ')"
else
    cat >"$work/pass.expected" <<'OUT'
a {n}
{"a":1}
{{a}}
n={n}
len7
OUT
    if same "$work/pass.out" <"$work/pass.expected"; then
        ok "pass-through: braces stay literal, JSON prints, to_string/len keep data semantics"
    else
        bad "pass-through output" "$(od -An -c "$work/pass.out" | head -3 | tr '\n' ' ')"
    fi
fi

# ---------------------------------------------------------------------------
# 4. the compile-time error classes, now on `.format()`
# ---------------------------------------------------------------------------
cat >"$work/e1.ct" <<'CT'
int main(void) {
    String s = "x {nme}".format();
    s.release();
    return 0;
}
CT
expect_error "D035-1" "$work/e1.ct" "undefined name 'nme' in a template placeholder"
if grep -q "^$work/e1.ct:2:16: error: undefined name 'nme'" "$work/err.log" 2>/dev/null; then
    ok "D035-1 position: the literal's quote column"
else
    bad "D035-1 position" "$(head -1 "$work/err.log" 2>/dev/null)"
fi

cat >"$work/e2.ct" <<'CT'
struct Point { int x; }
int main(void) {
    struct Point p;
    p.x = 1;
    String s = "p={p}".format();
    s.release();
    return 0;
}
CT
expect_error "D035-2" "$work/e2.ct" "cannot format 'struct Point' in a template placeholder; supported types are 'Str', 'String', 'char *', 'int', 'long', 'bool' -- convert the value first (for example '.to_str()')"

cat >"$work/e3.ct" <<'CT'
int main(void) {
    int n = 1;
    String s = "x {n}".format(n);
    s.release();
    return 0;
}
CT
expect_error "format extra args" "$work/e3.ct" "format() takes no arguments; move the value into a '{...}' placeholder"

cat >"$work/e4.ct" <<'CT'
int main(void) {
    Str s = "x";
    String t = s.format();
    t.release();
    return 0;
}
CT
expect_error "format non-literal" "$work/e4.ct" "no method 'format' for type 'struct Str'"

# T-4: one malformed shape per D035-4 <detail>, all on `.format()`
mk_bad() { # <file> <literal body>
    cat >"$1" <<CT
int main(void) {
    String s = "$2".format();
    s.release();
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
# 5. freestanding: the layer is absent, and format names it
# ---------------------------------------------------------------------------
cat >"$work/fs.ct" <<'CT'
int main(void) {
    String s = "x {1}".format();
    return 0;
}
CT
expect_error "freestanding format" "$work/fs.ct" "format() needs the built-in 'Str' / 'String' layer; it is not available in a freestanding build" --freestanding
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
# 6. field paths obey ordinary `.` access and name the whole path
# ---------------------------------------------------------------------------
cat >"$work/chainp.ct" <<'CT'
struct In { int age; }
struct Out { struct In *inner; }
int main(void) {
    struct In i;
    struct Out o;
    i.age = 7;
    o.inner = &i;
    String s = "chain={o.inner.age}".format();
    s.release();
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
    String s = "{p.age}".format();
    s.release();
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
    String s = "chain={o.inner.age}".format();
    s.println_to(ct_str_stdout());
    s.release();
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
    String s = "v={o.inner.nope}".format();
    s.release();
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

# ---------------------------------------------------------------------------
# 7. ct check accepts the format program (mode agreement)
# ---------------------------------------------------------------------------
kre=0
( cd "$root" && "$CT" check "$work/prog.ct" ) >/dev/null 2>&1 || kre=$?
if [ "$kre" -eq 0 ]; then
    ok "ct check accepts the format program"
else
    bad "ct check" "exit $kre"
fi

[ "$fail" -eq 0 ] && echo "lang32_t: OK ($pass checks)"
exit "$fail"
