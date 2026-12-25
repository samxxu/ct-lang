#!/usr/bin/env bash
# lang73_file_types.sh - LANG-73 urgent item 1: .type.ct / .trait.ct shape checks.
#
# LANG-73 adds two header-like unit types. This window (item 1a) delivers the
# two shape rules only:
#   .type.ct  - a file-level function DEFINITION (outside impl/trait) is a hard
#               error with zero exemptions; prototypes, extern, global, const,
#               type alias, struct/enum/union, impl, trait and map stay legal;
#   .trait.ct - top-level may only declare traits (plus imports/namespace and
#               preprocessor lines); every other declaration is a hard error.
# The §3.2 import-kind whitelist is deferred (it needs a signed inferKind rule).
#
# Usage: bash test/gates/lang73_file_types.sh <ct-ast>
# Exit: 0 pass, 1 fail.
set -u
CT=${1:?usage: lang73_file_types.sh <ct-ast>}
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
work=$(mktemp -d "${TMPDIR:-/tmp}/lang73.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang73: $1" >&2; }

# N1: a .type.ct unit may not define a file-level function. Both the imported
# `build` path and the single-file `check` path must refuse, and the message is
# the fixed one (no diagnostic-code change).
typebad() {
    label="$1"; body="$2"
    rm -rf "$work/n1"
    mkdir -p "$work/n1/lib" "$work/n1/out"
    printf '%b' "$body" >"$work/n1/lib/lib.type.ct"
    printf 'import lib::lib;\nint main(void) { return 0; }\n' >"$work/n1/main.ct"
    if "$CT" build --emit-c "$work/n1/main.ct" -o "$work/n1/out" \
            >"$work/n1/out.txt" 2>"$work/n1/err.txt"; then
        bad "N1 $label: build expected a non-zero exit"
    elif ! grep -qF "error: a .type.ct unit cannot define a function" "$work/n1/err.txt"; then
        bad "N1 $label: build: $(head -2 "$work/n1/err.txt" | tr '\n' ' ')"
    elif "$CT" check "$work/n1/lib/lib.type.ct" \
            >"$work/n1/chk.txt" 2>"$work/n1/chk.err.txt"; then
        bad "N1 $label: single-file check expected a non-zero exit"
    elif ! grep -qF "error: a .type.ct unit cannot define a function" "$work/n1/chk.err.txt"; then
        bad "N1 $label: check: $(head -2 "$work/n1/chk.err.txt" | tr '\n' ' ')"
    else
        ok "N1 .type.ct cannot define a function ($label)"
    fi
}
typebad plain 'int helper(void) { return 1; }\n'
typebad pub 'pub int helper(void) { return 1; }\n'
typebad static 'static int helper(void) { return 1; }\n'
typebad inline 'inline int helper(void) { return 1; }\n'
typebad static_inline 'static inline int helper(void) { return 1; }\n'
typebad pub_static_inline 'pub static inline int helper(void) { return 1; }\n'
typebad ctfree '/* ct-free: pure -- a tagged helper */\nint helper(void) { return 1; }\n'

# N2: a .trait.ct unit may only declare traits (the content whitelist).
traitbad() {
    label="$1"; body="$2"
    rm -rf "$work/n2"
    mkdir -p "$work/n2/lib" "$work/n2/out"
    printf '%b' "$body" >"$work/n2/lib/lib.trait.ct"
    printf 'import lib::lib;\nint main(void) { return 0; }\n' >"$work/n2/main.ct"
    if "$CT" build --emit-c "$work/n2/main.ct" -o "$work/n2/out" \
            >"$work/n2/out.txt" 2>"$work/n2/err.txt"; then
        bad "N2 $label: build expected a non-zero exit"
    elif ! grep -qF "error: a .trait.ct unit may only declare traits" "$work/n2/err.txt"; then
        bad "N2 $label: build: $(head -2 "$work/n2/err.txt" | tr '\n' ' ')"
    elif "$CT" check "$work/n2/lib/lib.trait.ct" \
            >"$work/n2/chk.txt" 2>"$work/n2/chk.err.txt"; then
        bad "N2 $label: single-file check expected a non-zero exit"
    elif ! grep -qF "error: a .trait.ct unit may only declare traits" "$work/n2/chk.err.txt"; then
        bad "N2 $label: check: $(head -2 "$work/n2/chk.err.txt" | tr '\n' ' ')"
    else
        ok "N2 .trait.ct may only declare traits ($label)"
    fi
}
traitbad struct 'pub struct S { int v; }\n'
traitbad enum 'pub enum E { A(), }\n'
traitbad union 'pub union U { int i; char c; }\n'
traitbad impl 'impl S { int get() { return 1; } }\n'
traitbad fn_def 'int helper(void) { return 1; }\n'
traitbad fn_proto 'int helper(void);\n'
traitbad const 'const int k = 1;\n'
traitbad type_alias 'type T = int;\n'
traitbad global 'int g;\n'
traitbad extern_decl 'extern int g;\n'
traitbad map_decl 'pub trait T { int m(); }\nmap trait T for namespace lib { m() -> rand(); }\n'
traitbad static_assert '_Static_assert(1 == 1, "x");\n'

# N6 (D-38 段 0 1a): a .trait.ct carries exactly one trait. The second one is
# refused on both the multi-file build and the single-file check path.
rm -rf "$work/n6"
mkdir -p "$work/n6/lib" "$work/n6/out"
printf 'pub trait A {\n    int f(void);\n}\npub trait B {\n    int g(void);\n}\n' >"$work/n6/lib/Two.trait.ct"
printf 'import lib::Two;\nint main(void) { return 0; }\n' >"$work/n6/main.ct"
if "$CT" build --emit-c "$work/n6/main.ct" -o "$work/n6/out" \
        >"$work/n6/out.txt" 2>"$work/n6/err.txt"; then
    bad "N6 two traits: build expected a non-zero exit"
elif ! grep -qF "exactly one trait" "$work/n6/err.txt"; then
    bad "N6 two traits build: $(head -2 "$work/n6/err.txt" | tr '\n' ' ')"
elif ! grep -q "Two.trait.ct:4:" "$work/n6/err.txt"; then
    bad "N6 two traits build: message does not point at the second trait"
elif "$CT" check "$work/n6/lib/Two.trait.ct" >"$work/n6/chk.txt" 2>"$work/n6/chk.err.txt"; then
    bad "N6 two traits: single-file check expected a non-zero exit"
elif ! grep -qF "exactly one trait" "$work/n6/chk.err.txt"; then
    bad "N6 two traits check: $(head -2 "$work/n6/chk.err.txt" | tr '\n' ' ')"
else
    ok "N6 .trait.ct declares exactly one trait (second refused, both paths)"
fi

# N7 / P6 (SH-218, D-106): a trait whose signature names a host type, while the
# host uses the trait, is the circular-import shape recorded by SH-218. The
# build must report the named cycle; extracting the referenced type (Field
# style) breaks the cycle and builds.
rm -rf "$work/n7"
mkdir -p "$work/n7/lib" "$work/n7/out"
cat >"$work/n7/lib/Host.type.ct" <<'CT'
import T;
namespace lib;
pub struct H {
    int n;
} use T;
CT
cat >"$work/n7/lib/T.trait.ct" <<'CT'
import Host;
namespace lib;
pub trait T {
    int f(struct H *h);
}
CT
printf 'import lib::Host;\nint main(void) { return 0; }\n' >"$work/n7/main.ct"
if "$CT" build --emit-c "$work/n7/main.ct" -o "$work/n7/out" \
        >"$work/n7/out.txt" 2>"$work/n7/err.txt"; then
    bad "N7 trait-host cycle: build expected a non-zero exit"
elif ! grep -Eq "circular import: '.*T.trait.ct' imports '.*Host.type.ct'" "$work/n7/err.txt"; then
    bad "N7 trait-host cycle: $(head -2 "$work/n7/err.txt" | tr '\n' ' ')"
else
    ok "N7 trait signature -> host type cycle is the named circular-import error"
fi

rm -rf "$work/p6"
mkdir -p "$work/p6/lib" "$work/p6/out"
cat >"$work/p6/lib/H.type.ct" <<'CT'
namespace lib;
pub struct H {
    int n;
}
CT
cat >"$work/p6/lib/T.trait.ct" <<'CT'
import H;
namespace lib;
pub trait T {
    int f(struct H *h);
}
CT
cat >"$work/p6/lib/Host.type.ct" <<'CT'
import H;
import T;
namespace lib;
pub struct Host {
    int n;
} use T;
impl T for Host {
    int f(struct H *h) { return h->n; }
}
CT
printf 'import lib::Host;\nint main(void) { return 0; }\n' >"$work/p6/main.ct"
if "$CT" build --emit-c "$work/p6/main.ct" -o "$work/p6/out" \
        >"$work/p6/out.txt" 2>"$work/p6/err.txt"; then
    ok "P6 Field-style type extraction breaks the trait-host cycle"
else
    bad "P6 Field-style extraction: $(head -2 "$work/p6/err.txt" | tr '\n' ' ')"
fi

# P5: the rule does not over-fire -- a one-trait unit is still accepted.
rm -rf "$work/p5"
mkdir -p "$work/p5/lib" "$work/p5/out"
printf 'pub trait Solo {\n    int f(void);\n}\n' >"$work/p5/lib/Solo.trait.ct"
printf 'import lib::Solo;\nint main(void) { return 0; }\n' >"$work/p5/main.ct"
if "$CT" build --emit-c "$work/p5/main.ct" -o "$work/p5/out" \
        >"$work/p5/out.txt" 2>"$work/p5/err.txt"; then
    ok "P5 a one-trait .trait.ct is still accepted"
else
    bad "P5 $(head -2 "$work/p5/err.txt" | tr '\n' ' ')"
fi

# P1: a .type.ct unit carries the type surface (struct/enum/union/impl with
# instance + static methods/trait/const/type alias/global/prototype), emits
# lib.c + lib.h; the single-file check path accepts it; the program runs.
rm -rf "$work/p1"
mkdir -p "$work/p1"
if CT_C_BOUNDARY=allow "$CT" build --emit-c test/modules/lang73_type_unit/main.ct -o "$work/p1" \
        >"$work/p1.out" 2>"$work/p1.err" \
   && [ -f "$work/p1/lib.c" ] && [ -f "$work/p1/lib.h" ] \
   && CT_C_BOUNDARY=allow "$CT" check test/modules/lang73_type_unit/lib/lib.type.ct \
        >"$work/p1c.out" 2>"$work/p1c.err" \
   && "${CC:-cc}" -Wall -Wextra -std=c99 "$work/p1"/*.c -o "$work/p1.bin" 2>"$work/p1.cc" \
   && "$work/p1.bin" >"$work/p1.stdout" 2>&1 \
   && cmp -s "$work/p1.stdout" test/modules/lang73_type_unit/expected.out; then
    ok "P1 .type.ct type surface: emits lib.c/lib.h, check + runs"
else
    bad "P1 lang73_type_unit: $(cat "$work/p1.err" "$work/p1c.err" "$work/p1.cc" "$work/p1.stdout" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

# P2: a .trait.ct unit carries traits (incl. a default method) and imports a
# non-trait unit whose type appears in a signature; the consumer implements it.
rm -rf "$work/p2"
mkdir -p "$work/p2"
if CT_C_BOUNDARY=allow "$CT" build --emit-c test/modules/lang73_trait_unit/main.ct -o "$work/p2" \
        >"$work/p2.out" 2>"$work/p2.err" \
   && [ -f "$work/p2/Named.c" ] && [ -f "$work/p2/Named.h" ] \
   && [ -f "$work/p2/ReadsBase.c" ] && [ -f "$work/p2/ReadsBase.h" ] \
   && "${CC:-cc}" -Wall -Wextra -std=c99 "$work/p2"/*.c -o "$work/p2.bin" 2>"$work/p2.cc" \
   && "$work/p2.bin" >"$work/p2.stdout" 2>&1 \
   && cmp -s "$work/p2.stdout" test/modules/lang73_trait_unit/expected.out; then
    ok "P2 .trait.ct trait + default method + data import: emits Named.c/ReadsBase.c"
else
    bad "P2 lang73_trait_unit: $(cat "$work/p2.err" "$work/p2.cc" "$work/p2.stdout" 2>/dev/null | head -3 | tr '\n' ' ')"
fi

# N3: a same-base header-like pair is ambiguous; no suffix silently wins.
rm -rf "$work/n3"
mkdir -p "$work/n3/lib" "$work/n3/out"
printf 'pub struct S { int v; }\n' >"$work/n3/lib/lib.h.ct"
printf 'pub struct S { int v; }\n' >"$work/n3/lib/lib.type.ct"
printf 'import lib::lib;\nint main(void) { return 0; }\n' >"$work/n3/main.ct"
if "$CT" build --emit-c "$work/n3/main.ct" -o "$work/n3/out" \
        >"$work/n3/out.txt" 2>"$work/n3/err.txt"; then
    bad "N3 expected a non-zero exit"
elif grep -q "is ambiguous: both" "$work/n3/err.txt" \
     && grep -q "lib.h.ct" "$work/n3/err.txt" \
     && grep -q "lib.type.ct" "$work/n3/err.txt"; then
    ok "N3 same-base .h.ct and .type.ct are ambiguous"
else
    bad "N3 $(head -2 "$work/n3/err.txt" | tr '\n' ' ')"
fi

# P3: the rules are opt-in: a .h.ct unit with a free function is still accepted.
rm -rf "$work/p3"
mkdir -p "$work/p3/lib" "$work/p3/out"
printf 'pub int helper(void) { return 1; }\n' >"$work/p3/lib/lib.h.ct"
printf 'import lib::lib;\nint main(void) { return helper() - 1; }\n' >"$work/p3/main.ct"
if "$CT" build --emit-c "$work/p3/main.ct" -o "$work/p3/out" \
        >"$work/p3/out.txt" 2>"$work/p3/err.txt"; then
    ok "P3 .h.ct free function still accepted (opt-in only)"
else
    bad "P3 $(head -2 "$work/p3/err.txt" | tr '\n' ' ')"
fi

# P4 (D-38 段 0): a unit may be split across <Base>.type.ct + <Other>.trait.ct --
# different basenames, so the same-base exclusion does not apply. This is the
# shape the LANG-73 migration produces (e.g. Symbols.type.ct + FieldRow.trait.ct).
# RED before the loader returns more than one path per unit.
rm -rf "$work/p4"
mkdir -p "$work/p4/lib" "$work/p4/out"
printf 'namespace lib;\npub struct Row { int v; }\n' >"$work/p4/lib/Row.type.ct"
printf 'namespace lib;\npub trait RowOps {\n    int get(void);\n}\n' >"$work/p4/lib/RowOps.trait.ct"
printf 'import lib::Row;\nimport lib::RowOps;\nint main(void) { return 0; }\n' >"$work/p4/main.ct"
if "$CT" build --emit-c "$work/p4/main.ct" -o "$work/p4/out" \
        >"$work/p4/out.txt" 2>"$work/p4/err.txt"; then
    ok "P4 .type.ct and .trait.ct with different basenames coexist"
else
    bad "P4 $(head -2 "$work/p4/err.txt" | tr '\n' ' ')"
fi

# N5 (D-38 段 0): the same-base exclusion still holds for .h.ct vs .type.ct --
# migration must rename atomically, never leave both names on disk.
rm -rf "$work/n5"
mkdir -p "$work/n5/lib" "$work/n5/out"
printf 'pub struct S { int v; }\n' >"$work/n5/lib/lib.h.ct"
printf 'pub struct S { int v; }\n' >"$work/n5/lib/lib.type.ct"
printf 'import lib::lib;\nint main(void) { return 0; }\n' >"$work/n5/main.ct"
if "$CT" build --emit-c "$work/n5/main.ct" -o "$work/n5/out" \
        >"$work/n5/out.txt" 2>"$work/n5/err.txt"; then
    bad "N5 expected a non-zero exit for lib.h.ct + lib.type.ct"
elif grep -q "is ambiguous" "$work/n5/err.txt"; then
    ok "N5 same-base .h.ct + .type.ct still ambiguous (atomic rename required)"
else
    bad "N5 $(head -2 "$work/n5/err.txt" | tr '\n' ' ')"
fi

if [ "$fail" -eq 0 ]; then
    echo "lang73_file_types: OK"
    exit 0
fi
echo "lang73_file_types: $fail failure(s)" >&2
exit 1
