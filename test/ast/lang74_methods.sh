#!/usr/bin/env bash
# LANG-74: `methods`/`impl` syntax split.
#
# A1: both spellings parse: `methods X { }` is the encouraged form and the
#     deprecated `impl X { }` stays a warning-only alias; each pins a fixture.
# A2: a methods call is a direct C call: no `__vptr` / `_vtbl` symbols.
# A3: an own `methods` method wins over a same-named trait method of a `use`d
#     trait, with a non-error shadow hint.
# A7: duplicate `methods X` blocks (adjacent or non-adjacent -- LANG-80/D-133:
#     one method table definition per type in a unit) and duplicate
#     `impl T for X` blocks are hard errors.
#
# Usage: bash test/ast/lang74_methods.sh <ct-ast>
set -u
CT=${1:?usage: lang74_methods.sh <ct-ast>}
CC=${CC:-cc}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang74.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang74: $1${2:+: $2}" >&2; }
export CT_C_BOUNDARY=allow

# ------------------------------------------------------------- A1 methods --
p="$tmp/m"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct Counter {
    int n;
}

methods Counter {
    int get() { return self.n; }
    void inc() { self.n = self.n + 1; }
    static Counter make(int v) { Counter c; c.n = v; return c; }
}

int main(void)
{
    Counter c = Counter::make(5);
    c.inc();
    printf("%d\n", c.get());
    return 0;
}
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/build.log" 2>&1; then
    ok "A1: methods X { } parses"
    if ! grep -q "deprecated" "$p/build.log"; then
        ok "A1: methods emits no deprecation warning"
    else
        bad "A1: methods form must not be deprecated"
    fi
    if grep -q "main.ct" "$p/main.c" && ! grep -q "impl" "$p/build.log"; then
        ok "A1: methods compiles to C"
    fi
else
    bad "A1: methods X { } parses" "$(head -3 "$p/build.log" | tr '\n' ' ')"
fi

# --------------------------------------------------------- A1 impl compat --
p="$tmp/impl"
mkdir -p "$p"
cp "$tmp/m/main.ct" "$p/main.ct"
sed -i.bak 's/^methods Counter {/impl Counter {/' "$p/main.ct"
rm -f "$p/main.ct.bak"
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/build.log" 2>&1; then
    ok "A1: deprecated impl X { } still parses"
    if grep -q "deprecated" "$p/build.log" && grep -q "methods" "$p/build.log"; then
        ok "A1: impl X { } emits a deprecation warning pointing at methods"
    else
        bad "A1: impl X { } deprecation warning missing" "$(head -2 "$p/build.log" | tr '\n' ' ')"
    fi
else
    bad "A1: impl X { } compatibility" "$(head -3 "$p/build.log" | tr '\n' ' ')"
fi

# ------------------------------------------------------------- A2 no vtable --
p="$tmp/nm"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct Point {
    int x;
    int y;
}

methods Point {
    int sum() { return self.x + self.y; }
    void bump() { self.x = self.x + 1; }
}

int main(void)
{
    Point p;
    p.x = 2;
    p.y = 3;
    p.bump();
    printf("%d\n", p.sum());
    return 0;
}
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/build.log" 2>&1 \
   && "$CC" -std=c99 -c "$p/main.c" -o "$p/main.o" >"$p/cc.log" 2>&1; then
    syms=$(nm "$p/main.o" 2>/dev/null || true)
    if printf '%s\n' "$syms" | grep -Eq '__vptr|_vtbl'; then
        bad "A2: methods call carries vtable symbols" "$(printf '%s\n' "$syms" | grep -E '__vptr|_vtbl' | head -2)"
    else
        ok "A2: methods direct call has no __vptr/_vtbl symbols"
    fi
    if ! grep -Eq '__vptr|_vtbl' "$p/main.c"; then
        ok "A2: generated C has no vtable symbols"
    else
        bad "A2: generated C names a vtable"
    fi
else
    bad "A2: methods build" "$(head -3 "$p/build.log" "$p/cc.log" 2>/dev/null | tr '\n' ' ')"
fi

# ------------------------------------------------- A3 own method priority --
p="$tmp/shadow"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
trait Show {
    int val();
}

struct Box {
    int x;
} use Show;

methods Box {
    int val() { return self.x + 100; }
    static Box make(int v) { Box b; b.x = v; return b; }
}

impl Show for Box {
    int val() { return self.x; }
}

int main(void)
{
    Box b = Box::make(1);
    printf("%d\n", b.val());
    return 0;
}
CT
if ( cd "$p" && "$CT" build -o prog main.ct ) >"$p/build.log" 2>&1; then
    got=$("$p/prog" 2>/dev/null || true)
    if [ "$got" = "101" ]; then
        ok "A3: own methods method wins over the trait method"
    else
        bad "A3: own method priority" "got '$got', want 101"
    fi
    if grep -q "shadowed by the own method" "$p/build.log"; then
        ok "A3: shadow hint names the shadowed trait method"
    else
        bad "A3: shadow hint missing" "$(head -3 "$p/build.log" | tr '\n' ' ')"
    fi
else
    bad "A3: shadow fixture build" "$(head -3 "$p/build.log" | tr '\n' ' ')"
fi

# ------------------------------------------------------- A7 unique blocks --
p="$tmp/dup_methods"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct D { int x; }
methods D { int f() { return 1; } }
methods D { int g() { return 2; } }
int main(void) { return 0; }
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/log" 2>&1; then
    bad "A7: duplicate methods block must fail"
else
    if grep -q "duplicate methods block" "$p/log"; then
        ok "A7: duplicate methods X { } is a hard error"
    else
        bad "A7: duplicate methods diagnostic" "$(head -2 "$p/log" | tr '\n' ' ')"
    fi
fi

# LANG-80 / D-133: a second `methods X` block is a hard error at any position,
# not only when it is adjacent to the first block.
p="$tmp/dup_methods_far"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct E { int x; }
methods E { int f() { return 1; } }
int between(void) { return 7; }
methods E { int g() { return 2; } }
int main(void) { return between() - 7; }
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/log" 2>&1; then
    bad "A7: non-adjacent duplicate methods block must fail"
else
    if grep -q "duplicate methods block" "$p/log"; then
        ok "A7: non-adjacent duplicate methods X { } is a hard error"
    else
        bad "A7: non-adjacent duplicate methods diagnostic" "$(head -2 "$p/log" | tr '\n' ' ')"
    fi
fi

p="$tmp/dup_methods_other"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct F { int x; }
struct G { int y; }
methods F { int f() { return 1; } }
methods G { int g() { return 2; } }
methods F { int h() { return 3; } }
int main(void) { return 0; }
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/log" 2>&1; then
    bad "A7: duplicate methods block after another type's block must fail"
else
    if grep -q "duplicate methods block" "$p/log"; then
        ok "A7: duplicate methods block separated by another type is a hard error"
    else
        bad "A7: duplicate across another type diagnostic" "$(head -2 "$p/log" | tr '\n' ' ')"
    fi
fi

p="$tmp/dup_impl"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
trait T { int f(); }
struct S { int x; } use T;
impl T for S { int f() { return 1; } }
impl T for S { int f() { return 2; } }
int main(void) { return 0; }
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/log" 2>&1; then
    bad "A7: duplicate impl block must fail"
else
    if grep -q "duplicate impl of trait" "$p/log"; then
        ok "A7: duplicate impl T for X is a hard error"
    else
        bad "A7: duplicate impl diagnostic" "$(head -2 "$p/log" | tr '\n' ' ')"
    fi
fi

# LANG-80-MERGE: one block per type can place a method call before the
# callee's block; method bodies resolve against the unit's whole method table
# and build mode declares private methods before its bodies.
p="$tmp/forward_block"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct FA { int x; }
struct FB { int y; }
methods FA {
    static int f() { return FB::g() + 1; }
}
methods FB {
    static int g() { return 7; }
}
int main(void) {
    printf("%d\n", FA::f());
    return 0;
}
CT
mkdir -p "$p/out"
if ( cd "$p" && "$CT" build --emit-c main.ct -o out ) >"$p/log" 2>&1 \
   && "$CC" -std=c99 -Wall -Wextra "$p/out/main.c" -o "$p/main" >"$p/cc.log" 2>&1 \
   && [ "$("$p/main")" = "8" ]; then
    ok "A8: merged single-block methods resolve a method declared later"
else
    bad "A8: forward method across blocks" "$(head -3 "$p/log" "$p/cc.log" 2>/dev/null | tr '\n' ' ')"
fi

echo "lang74_methods: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
