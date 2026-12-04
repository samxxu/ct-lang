#!/bin/sh
#
# sh131_portability.sh - SH-131 generated-C portability and symbol hygiene.
#
# Usage: sh test/ast/sh131_portability.sh <ct-ast-binary>
#
# Gates:
#   1. every one of the 15 TEST-30 corpora compiles with
#      `cc -std=c99 -pedantic-errors -c` (no C11/GNU extension);
#   2. no generated corpus carries a GNU statement expression, a
#      `_ct_sret` / `_ct_ret` scaffolding name, or a column-0 bare block;
#   3. a linked greeter exports only `main` and `ct_*` global text symbols;
#   4. an internal (non-pub) function survives as a local `t` symbol in a
#      `-g` build, so stripping debug info is not the way the gate got green;
#   5. `--emit-c` multi and `--emit-c=single` products run byte-identically.
set -u

CT="${1:?usage: sh131_portability.sh <ct-ast-binary>}"
[ -x "$CT" ] || { echo "FAIL: not executable: $CT" >&2; exit 1; }
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
work="$(mktemp -d "${TMPDIR:-/tmp}/ct-sh131.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"

pass=0
fail=0
ok()  { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s%s\n' "$1" "${2:+: $2}"; fail=$((fail + 1)); }

corpora="
greeter|examples/01_greeter/greeter.ct
market|examples/02_market/market.ct
receivers|examples/03_receivers/receivers.ct
generic_min|examples/16_generic_min/generic_min.ct
generic_bound|examples/21_generic_bound/generic_bound.ct
generic_stack|examples/23_generic_stack/generic_stack.ct
wordcount|examples/25_wordcount/wordcount.ct
generic_trait|examples/39_generic_trait/generic_trait.ct
defer|examples/42_defer/prog.ct
atomic|examples/44_atomic_counter/prog.ct
error_return|examples/45_error_return_contract/prog.ct
slice|examples/51_slice/prog.ct
match_adt|examples/53_match_adt/prog.ct
functor|examples/66_functor/prog.ct
trait_default|examples/73_trait_default/trait_default.ct
"

emit="$work/emit"
mkdir -p "$emit"
for spec in $corpora; do
    slug="${spec%%|*}"
    src="${spec#*|}"
    out="$emit/$slug.c"
    if ! "$CT" --c-boundary=allow --emit-c "$src" -o "$out" >"$work/$slug.emit" 2>&1; then
        bad "emit $slug" "$(tail -n 1 "$work/$slug.emit")"
        continue
    fi
    if ! cc -std=c99 -pedantic-errors -c "$out" -o "$work/$slug.o" >"$work/$slug.cc" 2>&1; then
        bad "c99-pedantic $slug" "$(head -n 2 "$work/$slug.cc" | tr '\n' ' ')"
        continue
    fi
    ok "c99-pedantic $slug"

    if grep -q '({' "$out"; then
        bad "statement expression $slug"
    fi
    if grep -Eq '_ct_sret|_ct_ret([^v]|$)' "$out"; then
        bad "sret scaffolding $slug"
    fi
    if grep -q '^{' "$out"; then
        bad "column-0 block $slug"
    fi
done

# A public corpus that is also an executable: symbol visibility and `-g`.
if [ -f "$emit/greeter.c" ]; then
    if cc -std=c99 -pedantic-errors "$emit/greeter.c" -o "$work/greeter" >"$work/greeter.cc" 2>&1; then
        if "$work/greeter" >"$work/greeter.out" 2>&1 &&
           cmp -s "$work/greeter.out" examples/01_greeter/greeter.expected.out; then
            ok "greeter runs like the expected output"
        else
            bad "greeter output"
        fi
        globals="$(nm -g --defined-only "$work/greeter" | awk '$2 == "T" { print $3 }' |
                   sort -u)"
        # Darwin prefixes every C symbol with `_` and links the Mach-O header
        # marker; both are platform spelling, not a generated export. A GNU
        # ELF executable also carries the C runtime entry points `_init` /
        # `_fini` / `_start` (and the older glibc `__libc_csu_*` pair) in its
        # global text; the toolchain link, not the generated C, defines them.
        # They are startup symbols, never a user or `ct_*` export, so the
        # whitelist ignores them instead of reporting a false leak on GCC.
        leaks="$(printf '%s\n' "$globals" |
                 grep -Ev '^_?(main|ct_.*)$|^__mh_execute_header$|^(_init|_fini|_start|__libc_csu_init|__libc_csu_fini)$' || true)"
        if [ -z "$leaks" ]; then
            ok "greeter exports only main + ct_* text symbols"
        else
            bad "greeter non-ct global T" "$(printf '%s' "$leaks" | tr '\n' ' ')"
        fi
    else
        bad "greeter links" "$(head -n 2 "$work/greeter.cc" | tr '\n' ' ')"
    fi
    if cc -std=c99 -pedantic-errors -g "$emit/greeter.c" -o "$work/greeter-g" >"$work/greeter-g.cc" 2>&1; then
        locals="$(nm "$work/greeter-g" | awk '$2 == "t" { print $3 }' | sed 's/^_//' | grep -x 'ct_person' || true)"
        if [ -n "$locals" ]; then
            ok "-g keeps the internal ct_person as a local symbol"
        else
            bad "-g keeps a local symbol for the internal function"
        fi
    else
        bad "-g build"
    fi
fi

# Two product shapes: multi (user TU + ct_runtime) and single.
multi="$work/multi"
single="$work/single"
mkdir -p "$multi" "$single"
if "$CT" build --c-boundary=allow --emit-c examples/01_greeter/greeter.ct -o "$multi" >"$work/multi.log" 2>&1 &&
   "$CT" build --c-boundary=allow --emit-c=single examples/01_greeter/greeter.ct -o "$single" >"$work/single.log" 2>&1; then
    if cc -std=c99 -pedantic-errors "$multi/greeter.c" "$multi/ct_runtime.c" -o "$work/multi-app" >"$work/multi.cc" 2>&1 &&
       cc -std=c99 -pedantic-errors "$single/greeter.c" -o "$work/single-app" >"$work/single.cc" 2>&1; then
        "$work/multi-app" >"$work/multi.out" 2>&1
        "$work/single-app" >"$work/single.out" 2>&1
        if cmp -s "$work/multi.out" "$work/single.out"; then
            ok "multi and single products run identically"
        else
            bad "multi vs single output" "$(diff "$work/multi.out" "$work/single.out" | head -n 2 | tr '\n' ' ')"
        fi
    else
        bad "a product shape does not compile"
    fi
else
    bad "a --emit-c shape does not emit"
fi


# --- O2: `.format()` and owning argument temporaries are plain C99 ---------
# A format sink in declaration / return / argument position and an owning
# argument temporary in the same positions must expand to named temporaries
# and ordinary statements, never a GNU statement expression. The AST and LIR
# paths must keep producing the same bytes.
cat >"$work/fmt.ct" <<'CT'
String make(int n) {
    String s = "n={n}".format();
    return s;
}

int take(String s) {
    int n = s.len();
    s.release();
    return n;
}

int ret_temp(void) {
    return take("r".format());
}

String pass(String s) {
    return s;
}

int main(void) {
    int k = 1;
    String a = "a={k}".format();
    String b = make(2);
    int t = take("c={k}".format());
    int u = take(a.concat("!".as_str()));
    String v = pass("d={k}".format());
    printf("%d %d %d %d\n", a.len(), b.len(), t, u);
    printf("%d %d\n", v.len(), ret_temp());
    printf("%d\n", take("p".format()));
    a.release();
    b.release();
    v.release();
    return 0;
}
CT
cat >"$work/fmt.exp" <<'OUT'
3 3 3 4
3 1
1
OUT
for irmode in off on; do
    fdir="$work/fmt-$irmode"
    mkdir -p "$fdir"
    if ! TMPDIR="$work" "$CT" build --c-boundary=allow "--ir=$irmode" --emit-c --no-line \
            "$work/fmt.ct" -o "$fdir" >"$work/fmt-$irmode.log" 2>&1; then
        bad "fmt/argtemp emit --ir=$irmode" "$(tail -n 2 "$work/fmt-$irmode.log" | tr '\n' ' ')"
        continue
    fi
    if grep -q '({' "$fdir/fmt.c"; then
        bad "fmt/argtemp statement expression --ir=$irmode"
    else
        ok "fmt/argtemp emits no statement expression --ir=$irmode"
    fi
    if cc -std=c99 -pedantic-errors -I "$fdir" -c "$fdir/fmt.c" -o "$work/fmt-$irmode.o" \
            >"$work/fmt-$irmode.cc" 2>&1; then
        ok "fmt/argtemp compiles under c99-pedantic --ir=$irmode"
    else
        bad "fmt/argtemp c99-pedantic --ir=$irmode" "$(head -n 2 "$work/fmt-$irmode.cc" | tr '\n' ' ')"
    fi
    if cc -std=c99 -pedantic-errors -I "$fdir" "$fdir/fmt.c" "$fdir/ct_runtime.c" \
            -o "$work/fmt-$irmode.bin" >"$work/fmt-$irmode.link" 2>&1 &&
       "$work/fmt-$irmode.bin" >"$work/fmt-$irmode.out" 2>&1 &&
       cmp -s "$work/fmt-$irmode.out" "$work/fmt.exp"; then
        ok "fmt/argtemp runs like the expected output --ir=$irmode"
    else
        bad "fmt/argtemp run --ir=$irmode" \
            "$(head -n 2 "$work/fmt-$irmode.link" 2>/dev/null | tr '\n' ' ') $(cat "$work/fmt-$irmode.out" 2>/dev/null | tr '\n' ' ')"
    fi
done
if diff -r -q "$work/fmt-off" "$work/fmt-on" >/dev/null 2>&1; then
    ok "fmt/argtemp AST and LIR C identical"
else
    bad "fmt/argtemp AST/LIR parity" \
        "$(diff -r -q "$work/fmt-off" "$work/fmt-on" 2>&1 | head -n 2 | tr '\n' ' ')"
fi

printf '\nsh131-portability: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
