#!/usr/bin/env bash
# LANG-41 (D34-8 档1): a by-value owning formal taking a pure expression
# temporary gets the caller's reference released after the call.
#
# Claims (LANG-41 §3 J1-J4):
#   1. J1 -- `take(s.concat("!".as_str()))` in a loop: `ct_str_live_count()`
#      returns to the baseline after the loop (before the fix it grew by one
#      per call: the caller's temporary had no release site);
#   2. J2 -- zero collateral: a named variable, a struct field and a global
#      actual are NOT materialised or released (no `_ct_argtmp` in the emitted
#      C, no second release, the live count is unchanged across the calls);
#   3. J3 -- the temporary is released exactly once, and an ASan build of the
#      J1 program reports nothing (a wrong release would be a use-after-free);
#   4. J4 -- the AST path (`--ir=off`) and the LIR path (`--ir=on`) emit the
#      same C tree byte for byte for both programs.
#
# Usage: bash test/ast/lang41_arg_temp.sh <ct-ast>
set -u
CT=${1:?usage: lang41_arg_temp.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang41.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang41: %s%s\n' "$1" "${2:+: $2}" >&2; }

run() { # <tag> <bin> <expected-file>
    local tag=$1 bin=$2 exp=$3
    if ! "$bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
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

build() { # <tag> <dir> [--ir=...]
    local tag=$1 dir=$2
    shift 2
    rm -rf ".ctbuild"
    ( cd "$root" && "$CT" build "$@" "$dir/prog.ct" -o "$work/$tag.bin" ) \
        >"$work/$tag.build" 2>&1
}

# emit <tag> <dir> <mode>: emit the C tree under $work/<tag>.
emit() {
    local tag=$1 dir=$2 mode=$3
    rm -rf "$work/$tag"
    mkdir -p "$work/$tag"
    ( cd "$root" && "$CT" build "$mode" --emit-c --no-line "$dir/prog.ct" \
        -o "$work/$tag" ) >"$work/$tag.emit" 2>&1
}

mk() {
    local tag=$1
    mkdir -p "$work/$tag"
    cat >"$work/$tag/prog.ct"
}

# ---------------------------------------------------------------------------
# 1. J1: the loop returns to the live baseline.
# ---------------------------------------------------------------------------
mkdir -p "$work/j1"
cat >"$work/j1/prog.ct" <<'CT'
void take(String s)
{
    printf("take len=%d\n", s.len());
}

int main(void)
{
    String s = "hello".to_string();
    int i;
    for (i = 0; i < 4; i++) {
        take(s.concat("!".as_str()));
    }
    printf("after temps live=%d\n", ct_str_live_count());
    s.release();
    printf("end live=%d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j1.exp" <<'OUT'
take len=6
take len=6
take len=6
take len=6
after temps live=1
end live=0
OUT
rm -rf .ctbuild
if build j1 "$work/j1"; then
    run j1 "$work/j1.bin" "$work/j1.exp"
else
    bad "j1 build" "$(head -3 "$work/j1.build" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# 1b. the three call paths: free function, trait method, inherent method.
# ---------------------------------------------------------------------------
mkdir -p "$work/paths"
cat >"$work/paths/prog.ct" <<'CT'
trait Sink { void put(String s); }
struct S { int x; } use Sink;
impl Sink for S { void put(String s) { printf("trait=%d\n", s.len()); } }
struct B { int x; }
impl B { void put(String s) { printf("inh=%d\n", s.len()); } }
void take(String s) { printf("free=%d\n", s.len()); }
int main(void)
{
    String s = "hi".to_string();
    Str bang = "!";
    Str bang2 = "!!";
    Str bang3 = "!!!";
    struct S t = { .x = 0 };
    struct B b = { .x = 0 };
    take(s.concat(bang));
    t.put(s.concat(bang2));
    b.put(s.concat(bang3));
    printf("live=%d\n", ct_str_live_count());
    s.release();
    return 0;
}
CT
cat >"$work/paths.exp" <<'OUT'
free=3
trait=4
inh=5
live=1
OUT
rm -rf .ctbuild
if build paths "$work/paths"; then
    run paths "$work/paths.bin" "$work/paths.exp"
else
    bad "paths build" "$(head -3 "$work/paths.build" | tr '\n' ' ')"
fi
if emit pathsc "$work/paths" "--ir=off" && [ -f "$work/pathsc/prog.c" ]; then
    n=$(grep -c '_ct_argtmp' "$work/pathsc/prog.c" || true)
    if [ "$n" -ge 3 ]; then
        ok "paths emit (free / trait / inherent all materialised)"
    else
        bad "paths emit" "only $n argument temporary occurrence(s); the inherent path is missing"
    fi
else
    bad "paths emit" "$(head -2 "$work/pathsc.emit" | tr '\n' ' ')"
fi
if emit pathslir "$work/paths" "--ir=on" \
   && diff -r -q "$work/pathsc" "$work/pathslir" >/dev/null 2>&1; then
    ok "J4 paths (AST and LIR C identical)"
else
    bad "J4 paths" "the two paths differ"
fi

# The V5 check must be able to fail: the fault seam turns the first row red.
if rm -rf .ctbuild \
   && ! ( cd "$root" && CT_ARGTEMP_FAULT=1 "$CT" build "$work/paths/prog.ct" \
        -o "$work/v5fault.bin" ) >"$work/v5fault.log" 2>&1 \
   && grep -Fq 'E-IR-105' "$work/v5fault.log"; then
    ok "V5 negative (malformed argument temporary is rejected)"
else
    bad "V5 negative" "the fault seam did not produce E-IR-105"
fi

# ---------------------------------------------------------------------------
# 2. J2: named / field / global actuals are untouched.
# ---------------------------------------------------------------------------
mkdir -p "$work/j2"
cat >"$work/j2/prog.ct" <<'CT'
struct P { String name; }
String g_name = "g";

void take(String s)
{
    printf("take len=%d\n", s.len());
}

int main(void)
{
    String s = "hello".to_string();
    struct P p;
    int before, after;
    p.name = "p".to_string();
    before = ct_str_live_count();
    take(s);
    take(p.name);
    take(g_name);
    after = ct_str_live_count();
    printf("named live=%d field live=%d\n", before, after);
    p.name.release();
    s.release();
    return 0;
}
CT
cat >"$work/j2.exp" <<'OUT'
take len=5
take len=1
take len=1
named live=2 field live=2
OUT
rm -rf .ctbuild
if build j2 "$work/j2"; then
    run j2 "$work/j2.bin" "$work/j2.exp"
else
    bad "j2 build" "$(head -3 "$work/j2.build" | tr '\n' ' ')"
fi
if emit j2c "$work/j2" "--ir=off" && [ -f "$work/j2c/prog.c" ]; then
    if grep -q '_ct_argtmp' "$work/j2c/prog.c"; then
        bad "j2 emit" "a named / field / global actual was materialised"
    else
        ok "j2 emit (no argument temporary for a place)"
    fi
else
    bad "j2 emit" "$(head -2 "$work/j2c.emit" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# 3. J4: AST and LIR paths byte-identical.
# ---------------------------------------------------------------------------
for tag in j1 j2; do
    if emit "${tag}ast" "$work/$tag" "--ir=off" \
       && emit "${tag}lir" "$work/$tag" "--ir=on"; then
        if diff -r -q "$work/${tag}ast" "$work/${tag}lir" >/dev/null 2>&1; then
            ok "J4 $tag (AST and LIR C identical)"
        else
            bad "J4 $tag" "the two paths differ: $(diff -r -q "$work/${tag}ast" "$work/${tag}lir" | head -2 | tr '\n' ' ')"
        fi
    else
        bad "J4 $tag emit" "$(head -2 "$work/${tag}ast.emit" "$work/${tag}lir.emit" | tr '\n' ' ')"
    fi
done

# ---------------------------------------------------------------------------
# 4. J3: ASan on the J1 program (opt-in: skip when the host has no runtime).
# ---------------------------------------------------------------------------
rm -rf "$work/j1san"
mkdir -p "$work/j1san"
if ( cd "$root" && "$CT" build --ir=off --emit-c --no-line "$work/j1/prog.ct" \
        -o "$work/j1san" ) >"$work/j1san.emit" 2>&1; then
    if "$cc" -std=c99 -fsanitize=address -fno-omit-frame-pointer -I "$work/j1san" \
            "$work/j1san"/*.c -o "$work/j1san.bin" >"$work/j1san.cc" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 "$work/j1san.bin" >"$work/j1san.out" 2>"$work/j1san.err"; then
            if grep -Eq 'AddressSanitizer|runtime error:' "$work/j1san.err"; then
                bad "J3 ASan" "$(head -3 "$work/j1san.err" | tr '\n' ' ')"
            elif cmp -s "$work/j1.exp" "$work/j1san.out"; then
                ok "J3 ASan (no report, live baseline)"
            else
                bad "J3 ASan output" "$(diff "$work/j1.exp" "$work/j1san.out" | head -4 | tr '\n' ' ')"
            fi
        else
            bad "J3 ASan run" "$(head -3 "$work/j1san.err" | tr '\n' ' ')"
        fi
    elif grep -qi 'sanitizer' "$work/j1san.cc"; then
        ok "J3 ASan (skipped: the host compiler has no address sanitizer)"
    else
        bad "J3 ASan build" "$(head -3 "$work/j1san.cc" | tr '\n' ' ')"
    fi
else
    bad "J3 ASan emit" "$(head -2 "$work/j1san.emit" | tr '\n' ' ')"
fi

printf 'lang41_arg_temp: %d checks, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
