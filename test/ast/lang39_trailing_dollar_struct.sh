#!/usr/bin/env bash
# LANG-39: a trailing `defer` block's `$` alias covers struct receivers.
#
# Claims (LANG-39 §2 F1–F3, J1/J2):
#   1. the §1.1 minimal repro builds, runs `Hello, Ct!`, and the `$.release()`
#      in the trailing block reaches the generated C (no E-IR-103, no
#      `unknown receiver type`);
#   2. `String` / `Vec<int>` / `Map<char *, int>` `$` receivers resolve the
#      same trait as the declared name, and every method call is rewritten to
#      the name (no raw `$` in the emitted C);
#   3. `$` and the name form emit byte-identical C and print identical output
#      (J2) for all three struct types;
#   4. the scalar `int` / `long` / `_Bool` / `char *` forms keep their output
#      and their `$`/name C equivalence (F2: the byte stream is unchanged;
#      this fixture pins the pre-fix bytes through the §1.3 example too);
#   5. the negatives do not move: assigning to `$` is still L40-10 and a
#      declaration shadowing the name is still refused -- now with the
#      declared struct type registered during the block parse (F3).
#
# Usage: bash test/ast/lang39_trailing_dollar_struct.sh <ct-ast>
set -u
CT=${1:?usage: lang39_trailing_dollar_struct.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang39.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang39: %s%s\n' "$1" "${2:+: $2}" >&2; }

# build_run <tag> <dir> : build <dir>/prog.ct, run it, compare with
# <dir>/expected.out. `ct build` runs from the repo root so `lib/core` is on
# the search path, exactly as the other language probes do.
build_run() {
    tag=$1; dir=$2
    slug=$(printf '%s' "$tag" | tr -c 'A-Za-z0-9._-' '_')
    if ! ( cd "$root" && "$CT" build "$dir/prog.ct" -o "$work/$slug.bin" ) \
            >"$work/$slug.log" 2>&1; then
        bad "$tag build" "$(head -3 "$work/$slug.log" | tr '\n' ' ')"
        return 1
    fi
    if ! "$work/$slug.bin" >"$work/$slug.out" 2>"$work/$slug.err"; then
        bad "$tag run" "$(head -2 "$work/$slug.err" | tr '\n' ' ')"
        return 1
    fi
    if ! cmp -s "$dir/expected.out" "$work/$slug.out"; then
        bad "$tag output" "$(diff "$dir/expected.out" "$work/$slug.out" | head -6 | tr '\n' ' ')"
        return 1
    fi
    ok "$tag"
    return 0
}

# j2 <tag> <dollar-src> <name-src> : emit C for both spellings from the same
# source path, then compare the emitted trees (cache aside) and the program
# output. The path must be identical, because the banner and `#line` record it.
j2() {
    tag=$1; dsrc=$2; nsrc=$3
    dir="$work/j2-$tag"
    rm -rf "$dir"
    mkdir -p "$dir/dollar" "$dir/name"
    cp "$dsrc" "$dir/prog.ct"
    if ! ( cd "$root" && "$CT" build --emit-c --no-line "$dir/prog.ct" -o "$dir/dollar" ) \
            >"$dir/dollar.log" 2>&1; then
        bad "$tag J2 dollar build" "$(head -3 "$dir/dollar.log" | tr '\n' ' ')"
        return 1
    fi
    cp "$nsrc" "$dir/prog.ct"
    if ! ( cd "$root" && "$CT" build --emit-c --no-line "$dir/prog.ct" -o "$dir/name" ) \
            >"$dir/name.log" 2>&1; then
        bad "$tag J2 name build" "$(head -3 "$dir/name.log" | tr '\n' ' ')"
        return 1
    fi
    if ! diff -r -x .ctcache "$dir/dollar" "$dir/name" >"$dir/diff" 2>&1; then
        bad "$tag J2 C differs" "$(head -6 "$dir/diff" | tr '\n' ' ')"
        return 1
    fi
    if ! "$cc" -std=c99 -I "$dir/dollar" "$dir"/dollar/*.c -o "$dir/dollar.bin" \
            >"$dir/dollar.cc" 2>&1 \
       || ! "$cc" -std=c99 -I "$dir/name" "$dir"/name/*.c -o "$dir/name.bin" \
            >"$dir/name.cc" 2>&1; then
        bad "$tag J2 emitted C did not build" "$(head -3 "$dir/dollar.cc" "$dir/name.cc" | tr '\n' ' ')"
        return 1
    fi
    "$dir/dollar.bin" >"$dir/dollar.out" 2>"$dir/dollar.run"
    "$dir/name.bin" >"$dir/name.out" 2>"$dir/name.run"
    if ! cmp -s "$dir/dollar.out" "$dir/name.out"; then
        bad "$tag J2 output differs" "$(diff "$dir/dollar.out" "$dir/name.out" | head -6 | tr '\n' ' ')"
        return 1
    fi
    if grep -q '\$' "$dir/dollar/prog.c"; then
        bad "$tag J2 raw \$ leaked" "$(grep -n '\$' "$dir/dollar/prog.c" | head -2 | tr '\n' ' ')"
        return 1
    fi
    ok "$tag J2 byte-identical C + output"
    return 0
}

# ---------------------------------------------------------------------------
# 1. §1.1 minimal repro (J1): the failing shape, exactly as filed.
# ---------------------------------------------------------------------------
mkdir -p "$work/string_min"
cat >"$work/string_min/prog.ct" <<'CT'
int main(void)
{
    String msg = "Hello, Ct!" defer { $.release(); };
    msg.println();
    return 0;
}
CT
cat >"$work/string_min/expected.out" <<'OUT'
Hello, Ct!
OUT
build_run "string §1.1 repro" "$work/string_min"

# ---------------------------------------------------------------------------
# 2. the release really runs at the exit: a heap copy starts at refs=1 and
#    `$.release()` drives it to 0 (printed from inside the same block).
# ---------------------------------------------------------------------------
mkdir -p "$work/string_exit"
cat >"$work/string_exit/prog.ct" <<'CT'
int main(void)
{
    String msg = "Hello, Ct!".to_string() defer { printf("refs=%d\n", $.refs()); $.release(); printf("after=%d\n", $.refs()); };
    msg.println();
    return 0;
}
CT
cat >"$work/string_exit/expected.out" <<'OUT'
Hello, Ct!
refs=1
after=0
OUT
build_run "string \$.release() runs at the exit" "$work/string_exit"

# ---------------------------------------------------------------------------
# 3. errdefer shares the trailing machinery; the struct alias must resolve
#    there too, and the block must still run on the error exit only.
# ---------------------------------------------------------------------------
mkdir -p "$work/string_err"
cat >"$work/string_err/prog.ct" <<'CT'
static int f(void)
{
    String msg = "boom".to_string() errdefer { printf("err refs=%d\n", $.refs()); $.release(); };
    return err: 7;
}
int main(void)
{
    int r = f();
    printf("r=%d\n", r);
    return 0;
}
CT
cat >"$work/string_err/expected.out" <<'OUT'
err refs=1
r=7
OUT
build_run "string errdefer \$ alias" "$work/string_err"

# ---------------------------------------------------------------------------
# 4. Vec<int> / Map<char *, int>: the same trait path, one per container.
# ---------------------------------------------------------------------------
mkdir -p "$work/vec"
cat >"$work/vec/prog.ct" <<'CT'
int main(void)
{
    Vec<int> v = {3} defer { printf("len=%d\n", (int)$.len()); $.release(); };
    v.push(4);
    printf("pushed=%d\n", v.len());
    return 0;
}
CT
cat >"$work/vec/expected.out" <<'OUT'
pushed=2
len=2
OUT
build_run "Vec<int> \$ receiver" "$work/vec"

mkdir -p "$work/map"
cat >"$work/map/prog.ct" <<'CT'
int main(void)
{
    Map<char *, int> m = {"k": 1} defer { printf("len=%d\n", (int)$.len()); $.release(); };
    printf("has=%d\n", m.get("k") != 0);
    return 0;
}
CT
cat >"$work/map/expected.out" <<'OUT'
has=1
len=1
OUT
build_run "Map<char *, int> \$ receiver" "$work/map"

# ---------------------------------------------------------------------------
# 5. J2: `$` and the declared name are byte-identical (generated C + output).
# ---------------------------------------------------------------------------
mkdir -p "$work/j2src/string"
cat >"$work/j2src/string/dollar.ct" <<'CT'
int main(void)
{
    String msg = "Hello, Ct!" defer { printf("len=%d\n", (int)$.len); $.release(); };
    msg.println();
    return 0;
}
CT
cat >"$work/j2src/string/name.ct" <<'CT'
int main(void)
{
    String msg = "Hello, Ct!" defer { printf("len=%d\n", (int)msg.len); msg.release(); };
    msg.println();
    return 0;
}
CT
mkdir -p "$work/j2src/vec"
cat >"$work/j2src/vec/dollar.ct" <<'CT'
int main(void)
{
    Vec<int> v = {3} defer { printf("len=%d\n", (int)$.len()); $[0] = 8; $.release(); };
    v.push(4);
    printf("first=%d\n", v[0]);
    return 0;
}
CT
cat >"$work/j2src/vec/name.ct" <<'CT'
int main(void)
{
    Vec<int> v = {3} defer { printf("len=%d\n", (int)v.len()); v[0] = 8; v.release(); };
    v.push(4);
    printf("first=%d\n", v[0]);
    return 0;
}
CT
mkdir -p "$work/j2src/map"
cat >"$work/j2src/map/dollar.ct" <<'CT'
int main(void)
{
    Map<char *, int> m = {"k": 1} defer { printf("len=%d\n", (int)$.len()); $.release(); };
    printf("has=%d\n", m.get("k") != 0);
    return 0;
}
CT
cat >"$work/j2src/map/name.ct" <<'CT'
int main(void)
{
    Map<char *, int> m = {"k": 1} defer { printf("len=%d\n", (int)m.len()); m.release(); };
    printf("has=%d\n", m.get("k") != 0);
    return 0;
}
CT
j2 string "$work/j2src/string/dollar.ct" "$work/j2src/string/name.ct"
j2 vec "$work/j2src/vec/dollar.ct" "$work/j2src/vec/name.ct"
j2 map "$work/j2src/map/dollar.ct" "$work/j2src/map/name.ct"

# The String J2 C must carry the deferred release under the declared name.
if grep -Fq 'String_release(&msg);' "$work/j2-string/dollar/prog.c"; then
    ok "string \$.release() emitted as String_release(&msg)"
else
    bad "string release emit" "String_release(&msg) missing from the emitted C"
fi

# ---------------------------------------------------------------------------
# 6. scalar control (F2): int / long / _Bool / char * keep the §1.3 shape.
#    The expected order is LIFO (declaration order i, l, b, s).
# ---------------------------------------------------------------------------
mkdir -p "$work/scalar"
cat >"$work/scalar/prog.ct" <<'CT'
int main(void)
{
    int i = 3 defer { printf("i=%d\n", $); };
    long l = 4 defer { printf("l=%ld\n", $); };
    _Bool b = 1 defer { printf("b=%d\n", (int)$); };
    char *s = "hi" defer { printf("s=%s\n", $); };
    printf("%d %ld %d %s\n", i, l, (int)b, s);
    return 0;
}
CT
cat >"$work/scalar/expected.out" <<'OUT'
3 4 1 hi
s=hi
b=1
l=4
i=3
OUT
build_run "scalar int/long/_Bool/char * \$" "$work/scalar"

# §1.3's shape verbatim: `examples/43_errdefer` and its `int` `$` must stay.
mkdir -p "$work/ex43"
cp "$root/examples/43_errdefer/prog.ct" "$work/ex43/prog.ct"
cp "$root/examples/43_errdefer/prog.expected.out" "$work/ex43/expected.out"
build_run "examples/43_errdefer" "$work/ex43"

# scalar `$`/name C equivalence (the fix must not touch this path at all).
mkdir -p "$work/j2src/scalar"
cat >"$work/j2src/scalar/dollar.ct" <<'CT'
int main(void)
{
    int i = 3 defer { printf("i=%d\n", $); };
    long l = 4 defer { printf("l=%ld\n", $); };
    _Bool b = 1 defer { printf("b=%d\n", (int)$); };
    char *s = "hi" defer { printf("s=%s\n", $); };
    printf("%d %ld %d %s\n", i, l, (int)b, s);
    return 0;
}
CT
cat >"$work/j2src/scalar/name.ct" <<'CT'
int main(void)
{
    int i = 3 defer { printf("i=%d\n", i); };
    long l = 4 defer { printf("l=%ld\n", l); };
    _Bool b = 1 defer { printf("b=%d\n", (int)b); };
    char *s = "hi" defer { printf("s=%s\n", s); };
    printf("%d %ld %d %s\n", i, l, (int)b, s);
    return 0;
}
CT
j2 scalar "$work/j2src/scalar/dollar.ct" "$work/j2src/scalar/name.ct"

# ---------------------------------------------------------------------------
# 7. negatives (F3): a registered struct alias must not weaken the two guards.
# ---------------------------------------------------------------------------
neg() { # <tag> <src> <text>
    tag=$1; src=$2; want=$3
    if ( cd "$root" && "$CT" check "$src" ) >"$work/n.log" 2>&1; then
        bad "$tag" "accepted"
    elif grep -Fq -- "$want" "$work/n.log"; then
        ok "$tag"
    else
        bad "$tag text" "$(head -2 "$work/n.log" | tr '\n' ' ')"
    fi
}
cat >"$work/neg_assign.ct" <<'CT'
int main(void)
{
    String msg = "x" defer { $ = "y"; };
    msg.println();
    return 0;
}
CT
neg "assign to \$ is L40-10 (struct)" "$work/neg_assign.ct" \
    "'\$' is read-only and only valid in the trailing block"
cat >"$work/neg_shadow.ct" <<'CT'
int main(void)
{
    String msg = "x" defer { String msg = "y"; msg.println(); };
    msg.println();
    return 0;
}
CT
neg "shadowing the name is refused (struct)" "$work/neg_shadow.ct" \
    "a trailing block cannot shadow the '\$' name"

[ "$fail" -eq 0 ] && echo "lang39_trailing_dollar_struct: OK ($pass checks)"
exit "$fail"
