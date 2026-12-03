#!/usr/bin/env bash
# LANG-40 (REQ-STRVIEW): an argument-position `String` / string literal reaches
# a `Str` formal as the zero-copy borrowed view.
#
# Claims (LANG-40 §3 J1–J5):
#   1. a trait method with a `Str` formal takes a `String` variable and a string
#      literal as written -- no `.as_str()` at the call site (J1/J2, the README
#      §4.1 greeter);
#   2. the ordinary function, bounded-template and static-recipe call paths take
#      the same two actuals (LANG-40 §2: Expr.h.ct free call / 3669 / 4348 /
#      5141);
#   3. zero copy (J3): the live heap count is unchanged across the calls, the
#      generated C names the view (`String_as_str(&x)` / a compile-time
#      `(struct Str){ ptr, sizeof - 1 }`) and adds no `ct_str_alloc` at the
#      call site;
#   4. the explicit `.as_str()` spelling still works and emits the same C
#      (J4: a one-directional widening, zero regression);
#   5. the negatives hard-error exactly as before (J5): `Str` -> `String`,
#      `String` -> `char *`, UTF-16 handles, an `out` slot, and the variadic
#      tail (never coerced).
#
# Usage: bash test/ast/lang40_strview.sh <ct-ast>
set -u
CT=${1:?usage: lang40_strview.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang40.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang40: %s%s\n' "$1" "${2:+: $2}" >&2; }

# mk <tag> <<'CT' ... CT : write the program (and its expected stdout) under
# $work/<tag>/.
mk() {
    mkdir -p "$work/$1"
    cat >"$work/$1/prog.ct"
}

# build_run <tag> <expected-file> <dir> [extra build flags...]: build the
# program, run it, compare stdout byte for byte.
build_run() {
    tag=$1; exp=$2; dir=$3
    shift 3
    if ! ( cd "$root" && "$CT" build "$@" "$dir/prog.ct" -o "$work/$tag.bin" ) \
            >"$work/$tag.build" 2>&1; then
        bad "$tag build" "$(head -3 "$work/$tag.build" | tr '\n' ' ')"
        return 1
    fi
    if ! "$work/$tag.bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "$tag run" "$(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
    if ! cmp -s "$exp" "$work/$tag.out"; then
        bad "$tag output" "$(diff "$exp" "$work/$tag.out" | head -6 | tr '\n' ' ')"
        return 1
    fi
    ok "$tag"
    return 0
}

# emit <tag> <srcdir>: emit the C tree into $work/<tag>-c without `#line`.
emit() {
    tag=$1; dir=$2
    rm -rf "$work/$tag-c"
    mkdir -p "$work/$tag-c"
    if ! ( cd "$root" && "$CT" build --emit-c --no-line "$dir/prog.ct" \
            -o "$work/$tag-c" ) >"$work/$tag.emit" 2>&1; then
        bad "$tag emit" "$(head -3 "$work/$tag.emit" | tr '\n' ' ')"
        return 1
    fi
    return 0
}

# expect_fail <tag> <dir> <stderr-pattern>: the build must fail, name the
# reason, and leave no `.c` behind.
expect_fail() {
    tag=$1; dir=$2; pat=$3
    out="$work/$tag-fail"
    rm -rf "$out"
    mkdir -p "$out"
    if ( cd "$root" && "$CT" build --emit-c "$dir/prog.ct" -o "$out" ) \
            >"$work/$tag.log" 2>&1; then
        bad "$tag" "the call was accepted; the negative must stay a hard error"
        return 1
    fi
    if ! grep -qF -- "$pat" "$work/$tag.log"; then
        bad "$tag" "the diagnostic does not contain '$pat': $(head -1 "$work/$tag.log")"
        return 1
    fi
    if [ -n "$(ls "$out"/*.c 2>/dev/null)" ]; then
        bad "$tag" "a failed build left generated C behind"
        return 1
    fi
    ok "$tag (hard error kept)"
    return 0
}

# ---- 1. J1/J2: the README §4.1 greeter, String and literal ------------------
greeter() {
    cat <<'CT'
trait Greeter { void greet(Str other); }
struct Person { String name; } use Greeter;

impl Greeter for Person {
    void greet(Str other) { "Hello, {other}! I am {self.name}".format().println(); }
}

static Person person(String name) { return (Person){ .name = name }; }

int main(void)
{
    Person p = person("Tom");
    String jerry = "Jerry";
    p.greet(jerry);
    return 0;
}
CT
}
mkdir -p "$work/trait-var" "$work/trait-lit"
greeter >"$work/trait-var/prog.ct"
sed 's/p.greet(jerry);/p.greet("Jerry");/' "$work/trait-var/prog.ct" \
    >"$work/trait-lit/prog.ct"
printf 'Hello, Jerry! I am Tom\n' >"$work/trait-var/expected.out"
printf 'Hello, Jerry! I am Tom\n' >"$work/trait-lit/expected.out"
build_run "trait-var (J1: String actual)" "$work/trait-var/expected.out" "$work/trait-var"
build_run "trait-lit (J2: literal actual)" "$work/trait-lit/expected.out" "$work/trait-lit"

# ---- 2. the other call paths: ordinary function / bounded template / recipe -
mk free-fn <<'CT'
static void take(Str s) { s.println(); }

int main(void)
{
    String jerry = "Jerry";
    take(jerry);
    take("Lit");
    return 0;
}
CT
printf 'Jerry\nLit\n' >"$work/free-fn/expected.out"
build_run "free-fn (ordinary function path)" "$work/free-fn/expected.out" "$work/free-fn"

mk bounded <<'CT'
trait Greeter { void greet(Str other); }
struct Person { String name; } use Greeter;

impl Greeter for Person {
    void greet(Str other) { "Hi, {other}! I am {self.name}".format().println(); }
}

void call_it<T: Greeter>(T g, String s) { g.greet(s); }

int main(void)
{
    Person p = (Person){ .name = "Tom" };
    String jerry = "Jerry";
    call_it<Person>(p, jerry);
    call_it<Person>(p, "Jerry");
    return 0;
}
CT
printf 'Hi, Jerry! I am Tom\nHi, Jerry! I am Tom\n' >"$work/bounded/expected.out"
build_run "bounded (constrained call path)" "$work/bounded/expected.out" "$work/bounded"

mkdir -p "$work/recipe/ops"
cat >"$work/recipe/ops/sink.m.ct" <<'CT'
namespace ops;

pub trait Sink {
    int take(Str s);
}

map trait Sink for namespace ops {
    take(s) -> ops_take(s);
}
CT
cat >"$work/recipe/prog.ct" <<'CT'
import ops::sink;

static int ops_take(Str s) { s.println(); return 7; }

int main(void)
{
    String jerry = "Jerry";
    printf("%d\n", ops::Sink.take(jerry));
    printf("%d\n", ops::Sink.take("Lit"));
    return 0;
}
CT
printf 'Jerry\n7\nLit\n7\n' >"$work/recipe/expected.out"
build_run "recipe (static namespace recipe path)" "$work/recipe/expected.out" "$work/recipe"

# ---- 3. J3: zero copy -------------------------------------------------------
mk live <<'CT'
static void greet(Str s) { s.println(); }

int main(void)
{
    String owned = "A".to_string();
    int before = ct_str_live_count();
    greet(owned);
    greet("B");
    int after = ct_str_live_count();
    printf("%d %d\n", before, after);
    owned.release();
    printf("%d\n", ct_str_live_count());
    return 0;
}
CT
printf 'A\nB\n1 1\n0\n' >"$work/live/expected.out"
if build_run "live (J3: heap count unchanged)" "$work/live/expected.out" "$work/live" \
   && emit live "$work/live"; then
    c="$work/live-c/prog.c"
    if grep -Fq 'String_as_str(&owned)' "$c"; then
        ok "J3: a String place emits the as_str view (ptr/len, no copy)"
    else
        bad "J3 view" "$(grep -n 'greet(' "$c" | tail -2 | tr '\n' ' ')"
    fi
    if grep -Fq '(struct Str){ (char *)"B", (int)(sizeof("B") - 1) }' "$c"; then
        ok "J3: a literal emits the compile-time ptr/len"
    else
        bad "J3 literal" "$(grep -n 'greet(' "$c" | tail -2 | tr '\n' ' ')"
    fi
    if [ "$(grep -n 'greet(' "$c" | grep -c 'ct_str_alloc')" -eq 0 ]; then
        ok "J3: no ct_str_alloc at the call site"
    else
        bad "J3 alloc" "$(grep -n 'greet(' "$c" | tr '\n' ' ')"
    fi
fi

# ---- 4. J4: the explicit spelling is unchanged, byte for byte ---------------
j4="$work/j4"
rm -rf "$j4"
mkdir -p "$j4/bare" "$j4/expl"
cp "$work/trait-var/prog.ct" "$j4/prog.ct"
if ( cd "$root" && "$CT" build --emit-c --no-line "$j4/prog.ct" -o "$j4/bare" ) \
        >"$j4/bare.log" 2>&1; then
    sed 's/p.greet(jerry);/p.greet(jerry.as_str());/' "$work/trait-var/prog.ct" \
        >"$j4/prog.ct"
    if ( cd "$root" && "$CT" build --emit-c --no-line "$j4/prog.ct" -o "$j4/expl" ) \
            >"$j4/expl.log" 2>&1; then
        if diff -r -x .ctcache "$j4/bare" "$j4/expl" >"$j4/diff" 2>&1; then
            ok "J4: bare and explicit .as_str() emit byte-identical C"
        else
            bad "J4 explicit" "$(head -4 "$j4/diff" | tr '\n' ' ')"
        fi
    else
        bad "J4 explicit build" "$(head -3 "$j4/expl.log" | tr '\n' ' ')"
    fi
else
    bad "J4 bare build" "$(head -3 "$j4/bare.log" | tr '\n' ' ')"
fi
mk explicit <<'CT'
trait Greeter { void greet(Str other); }
struct Person { String name; } use Greeter;

impl Greeter for Person {
    void greet(Str other) { "Hello, {other}! I am {self.name}".format().println(); }
}

int main(void)
{
    String jerry = "Jerry";
    Person p = (Person){ .name = "Tom" };
    p.greet(jerry.as_str());
    return 0;
}
CT
printf 'Hello, Jerry! I am Tom\n' >"$work/explicit/expected.out"
build_run "explicit .as_str() still runs" "$work/explicit/expected.out" "$work/explicit"

# ---- 5. J5: the negatives stay hard errors ---------------------------------
mk n-str-to-string <<'CT'
static void take(String s) { s.println(); }

int main(void)
{
    Str v = "x".as_str();
    take(v);
    return 0;
}
CT
expect_fail "N1 Str->String" "$work/n-str-to-string" \
    "expected 'struct String', got 'struct Str'"

mk n-string-to-charptr <<'CT'
static void take(char *p) { (void)p; }

int main(void)
{
    String s = "x";
    take(s);
    return 0;
}
CT
expect_fail "N2 String->char*" "$work/n-string-to-charptr" \
    "cannot convert 'String' to 'char *'"

mk n-u16 <<'CT'
static void take(Str s) { s.println(); }

int main(void)
{
    U16String u = U16String.from_utf8("abc");
    take(u);
    return 0;
}
CT
expect_fail "N3 UTF-16 handle" "$work/n-u16" \
    "expected 'struct Str', got 'struct U16String'"

mk n-out <<'CT'
static void setout(out Str s) { s = "x".as_str(); }

int main(void)
{
    String s = "x";
    setout(s);
    return 0;
}
CT
expect_fail "N4 out slot" "$work/n-out" \
    "expected 'struct Str', got 'struct String'"

# N5: the variadic tail is never coerced -- the named `Str` slot takes the view,
# the surplus actual keeps its `char *` spelling.
mk variadic <<'CT'
static void log(Str fmt, ...) { fmt.println(); }

int main(void)
{
    String jerry = "Jerry";
    log(jerry, "Tail");
    return 0;
}
CT
printf 'Jerry\n' >"$work/variadic/expected.out"
if build_run "variadic (named slot only)" "$work/variadic/expected.out" "$work/variadic" \
   && emit variadic "$work/variadic"; then
    c="$work/variadic-c/prog.c"
    if grep -Fq 'ct_log(ct_String_as_str(&jerry), "Tail")' "$c"; then
        ok "N5: the named Str slot is viewed and the variadic tail is untouched"
    else
        bad "N5 variadic" "$(grep -n 'ct_log(' "$c" | tail -2 | tr '\n' ' ')"
    fi
    if grep -Fq 'struct Str){ (char *)"Tail"' "$c"; then
        bad "N5 variadic tail" "the variadic tail literal was coerced to Str"
    else
        ok "N5: no view is inserted into the variadic tail"
    fi
fi

echo
printf 'lang40_strview: %d checks, %d failed\n' "$((pass + fail))" "$fail"
[ "$fail" -eq 0 ]
