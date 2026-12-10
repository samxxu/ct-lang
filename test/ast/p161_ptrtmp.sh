#!/bin/sh
# LANG-61 / v1-PH-7 S0-S2: a method call on a pointer-typed temporary receiver.
#
# The receiver rule used to refuse every call result outside the start of a
# statement or of an assignment (E-LOWER-001). D-064 narrows it: a receiver
# whose static type is a pointer into existing storage is materialised once in
# a `T * __ct_tmpN = <receiver>;` at the statement head, exactly like the
# existing right-value hoist. Value-typed receivers, `&f()`, `f().field` and a
# receiver to the right of an unmaterialised side effect keep the refusal, with
# the same wording and the same code.
#
#   - three positive forms: an argument, an `if` condition and a two-level hop;
#     each runs and matches the local-binding spelling byte for byte;
#   - each hop appears once in the generated C (one temporary per hop);
#   - value receivers keep their old positions: `f().m();` and
#     `int r = f().m();` still compile and run;
#   - the negatives keep E-LOWER-001 verbatim (and `--diag-codes` still says
#     E-LOWER-001);
#   - the interface receiver hop and the array / function-pointer receiver
#     refusals are unchanged.
#
# Usage: sh test/ast/p161_ptrtmp.sh <ct-ast>
set -u
export CT_C_BOUNDARY=allow
ctast=${1:?usage: p161_ptrtmp.sh <ct-ast>}
ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast")
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p161ptrtmp.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p161/ptr-tmp: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }
cd "$root" || exit 1

# ---- fixtures -------------------------------------------------------------
# The chain and the local-binding spellings are the same program with the
# receiver named first. `seq` encodes each hop's evaluation, so a duplicated
# receiver changes the number even when the values happen to agree.
cat >"$work/chain.ct" <<'CT'
struct Fns { int k; }
struct Owner { struct Fns *f; }
struct Scope { int n; struct Owner *own; }
struct Symbols {
    struct Scope scope;
    struct Fns fns;
}
static int seq = 0;
impl Symbols {
    struct Scope * scope() { seq = seq * 10 + 1; return &self->scope; }
    struct Fns * fns() { seq = seq * 10 + 2; return &self->fns; }
}
impl Scope {
    int find_var(int n) { seq = seq * 10 + 3; return n + self->n; }
    struct Owner * owner() { seq = seq * 10 + 4; return self->own; }
}
impl Owner {
    int fn_at(int i) { seq = seq * 10 + 5; return i + 100; }
}
impl Fns {
    int fn_at(int i) { seq = seq * 10 + 6; return i + 200; }
}
int use(int x) { return x; }
int main(void) {
    struct Symbols symv;
    struct Symbols *sym = &symv;
    struct Owner o;
    int arg, hop, cond = 0;
    int n = 7;
    symv.scope.n = 5;
    o.f = &symv.fns;
    symv.scope.own = &o;
    symv.fns.k = 7;
    arg = use(sym->scope()->find_var(3));
    if (use(sym->fns()->fn_at(1)) != 0 && "v={n}".format().len() > 0) { cond = 1; }
    hop = use(sym->scope()->owner()->fn_at(5));
    printf("arg=%d cond=%d hop=%d seq=%d\n", arg, cond, hop, seq);
    return 0;
}
CT

cat >"$work/bound.ct" <<'CT'
struct Fns { int k; }
struct Owner { struct Fns *f; }
struct Scope { int n; struct Owner *own; }
struct Symbols {
    struct Scope scope;
    struct Fns fns;
}
static int seq = 0;
impl Symbols {
    struct Scope * scope() { seq = seq * 10 + 1; return &self->scope; }
    struct Fns * fns() { seq = seq * 10 + 2; return &self->fns; }
}
impl Scope {
    int find_var(int n) { seq = seq * 10 + 3; return n + self->n; }
    struct Owner * owner() { seq = seq * 10 + 4; return self->own; }
}
impl Owner {
    int fn_at(int i) { seq = seq * 10 + 5; return i + 100; }
}
impl Fns {
    int fn_at(int i) { seq = seq * 10 + 6; return i + 200; }
}
int use(int x) { return x; }
int main(void) {
    struct Symbols symv;
    struct Symbols *sym = &symv;
    struct Owner o;
    struct Scope *scope0;
    struct Fns *fns1;
    struct Scope *scope2;
    struct Owner *owner2;
    int arg, hop, cond = 0;
    int n = 7;
    symv.scope.n = 5;
    o.f = &symv.fns;
    symv.scope.own = &o;
    symv.fns.k = 7;
    scope0 = sym->scope();
    arg = use(scope0->find_var(3));
    fns1 = sym->fns();
    if (use(fns1->fn_at(1)) != 0 && "v={n}".format().len() > 0) { cond = 1; }
    scope2 = sym->scope();
    owner2 = scope2->owner();
    hop = use(owner2->fn_at(5));
    printf("arg=%d cond=%d hop=%d seq=%d\n", arg, cond, hop, seq);
    return 0;
}
CT

# ---- three red forms turn green, and match the local binding ---------------
if "$ctast" "$work/chain.ct" -o "$work/chain.c" >"$work/chain.log" 2>&1; then
    ok "argument / condition / two-level hop receivers are accepted"
    if "${CC:-cc}" -Wall -Wextra -std=c99 "$work/chain.c" -o "$work/chain.bin" \
            >>"$work/chain.log" 2>&1; then
        if "$work/chain.bin" >"$work/chain.out" 2>&1; then
            if "$ctast" "$work/bound.ct" -o "$work/bound.c" >"$work/bound.log" 2>&1 \
                && "${CC:-cc}" -Wall -Wextra -std=c99 "$work/bound.c" -o "$work/bound.bin" \
                    >>"$work/bound.log" 2>&1 \
                && "$work/bound.bin" >"$work/bound.out" 2>&1; then
                if cmp -s "$work/chain.out" "$work/bound.out"; then
                    ok "the chain matches the local-binding spelling byte for byte"
                else
                    bad "the chain output differs from the local binding" \
                        "chain: $(cat "$work/chain.out") | bound: $(cat "$work/bound.out")"
                fi
            else
                bad "the local-binding fixture did not build" "$(sed -n '1,4p' "$work/bound.log")"
            fi
        else
            bad "the chain program exited non-zero" "$(cat "$work/chain.out")"
        fi
    else
        bad "generated C did not build warning-free" "$(sed -n '1,6p' "$work/chain.log")"
    fi
else
    bad "the pointer-temporary receivers were refused" "$(sed -n '1,6p' "$work/chain.log")"
fi

# Each hop is materialised in a pointer temporary and evaluated exactly once.
if grep -q 'struct Scope \* _ct_tmp[0-9]* = ct_Symbols_scope(sym);' "$work/chain.c" 2>/dev/null; then
    ok "the pointer receiver is hoisted into a typed temporary"
else
    bad "no pointer-receiver hoist in the generated C" \
        "$(grep -m3 '_ct_tmp\|ct_Symbols_scope' "$work/chain.c" 2>/dev/null)"
fi
scope_calls=$(grep -c '= ct_Symbols_scope(sym);' "$work/chain.c" 2>/dev/null || true)
fns_calls=$(grep -c '= ct_Symbols_fns(sym);' "$work/chain.c" 2>/dev/null || true)
owner_calls=$(grep -c '= ct_Scope_owner(' "$work/chain.c" 2>/dev/null || true)
if [ "${scope_calls:-0}" -eq 2 ] && [ "${fns_calls:-0}" -eq 1 ] && [ "${owner_calls:-0}" -eq 1 ]; then
    ok "every hop is evaluated exactly once"
else
    bad "a hop was evaluated more than once" \
        "scope=$scope_calls fns=$fns_calls owner=$owner_calls"
fi

# ---- value-typed receivers keep their two old positions -------------------
cat >"$work/value.ct" <<'CT'
struct V { int n; }
impl V { int m() { return self->n; } }
struct V f(void) { struct V v; v.n = 3; return v; }
int main(void) {
    int r;
    f().m();
    r = f().m();
    printf("r=%d\n", r);
    return 0;
}
CT
if "$ctast" "$work/value.ct" -o "$work/value.c" >"$work/value.log" 2>&1 \
    && "${CC:-cc}" -Wall -Wextra -std=c99 "$work/value.c" -o "$work/value.bin" \
        >>"$work/value.log" 2>&1 \
    && "$work/value.bin" >"$work/value.out" 2>&1 \
    && [ "$(cat "$work/value.out")" = "r=3" ]; then
    ok "value receivers keep the statement / assignment positions"
else
    bad "value receivers changed at the statement positions" "$(sed -n '1,6p' "$work/value.log")"
fi

# ---- negatives: E-LOWER-001 verbatim, same code ---------------------------
cat >"$work/neg_value_arg.ct" <<'CT'
struct V { int n; }
impl V { int m() { return self->n; } }
struct V f(void) { struct V v; v.n = 3; return v; }
int g(int x) { return x; }
int main(void) { int r = g(f().m()); return r; }
CT
cat >"$work/neg_value_cond.ct" <<'CT'
struct V { int n; }
impl V { int m() { return self->n; } }
struct V f(void) { struct V v; v.n = 3; return v; }
int main(void) { if (f().m() != 0) { return 1; } return 0; }
CT
cat >"$work/neg_addr.ct" <<'CT'
struct V { int n; }
impl V { int m() { return self->n; } }
struct V f(void) { struct V v; v.n = 3; return v; }
int g(int x) { return x; }
int main(void) { int r = g((&f())->m()); return r; }
CT
cat >"$work/neg_field.ct" <<'CT'
struct V { int n; }
struct W { struct V *p; }
impl V { int m() { return self->n; } }
struct V f(void) { struct V v; v.n = 3; return v; }
struct W fw(void) { struct W w; w.p = 0; return w; }
int g(int x) { return x; }
int main(void) { int r = g(fw().p->m()); return r; }
CT
cat >"$work/neg_side.ct" <<'CT'
struct Fns { int k; }
struct Scope { int n; }
struct Symbols { struct Scope scope; struct Fns fns; }
impl Symbols {
    struct Scope * scope() { return &self->scope; }
    struct Fns * fns() { return &self->fns; }
}
impl Scope { int find_var(int n) { return n + self->n; } }
int g(int a, int b) { return a + b; }
int h(void) { return 1; }
int main(void) {
    struct Symbols symv;
    struct Symbols *sym = &symv;
    symv.scope.n = 5;
    symv.fns.k = 7;
    int r = g(h(), sym->scope()->find_var(2));
    return r;
}
CT
cat >"$work/neg_iface.ct" <<'CT'
trait H { H tap(int n); int get(); }
struct R { int s; } use H;
impl H for R {
    H tap(int n) { self->s = self->s + n; return self; }
    int get() { return self->s; }
}
int g(int x) { return x; }
int main(void) {
    R x;
    x.s = 1;
    H h = x;
    int r = g(h.tap(2)->tap(3)->get());
    return r;
}
CT

expect_error() {
    name="$1"
    if ( cd "$root" && "$ctast" --diag-codes "$work/$name.ct" -o "$work/$name.c" ) \
            >"$work/$name.log" 2>&1; then
        bad "$name is refused" "exit 0; expected E-LOWER-001"
    elif ! grep -Fq "a method call on a temporary is only allowed at the start of a statement or of an assignment" "$work/$name.log"; then
        bad "$name keeps its wording" "$(sed -n '1,3p' "$work/$name.log")"
    elif ! grep -Fq "[E-LOWER-001]" "$work/$name.log"; then
        bad "$name keeps its code" "$(sed -n '1,3p' "$work/$name.log")"
    else
        ok "$name keeps E-LOWER-001 verbatim"
    fi
}

expect_error neg_value_arg
expect_error neg_value_cond
expect_error neg_addr
expect_error neg_field
expect_error neg_side
expect_error neg_iface

# ---- array / function-pointer receivers keep their own refusals -----------
if ( cd "$root" && "$ctast" test/ast/errors/dispatch_chain_array_recv.ct -o "$work/a.c" ) \
        >"$work/a.log" 2>&1; then
    bad "the array receiver is refused" "exit 0"
elif grep -Fq "no method 'val' for type 'int *'" "$work/a.log"; then
    ok "the array receiver keeps its diagnostic"
else
    bad "the array receiver keeps its diagnostic" "$(sed -n '1,3p' "$work/a.log")"
fi
if ( cd "$root" && "$ctast" test/ast/errors/dispatch_chain_fnptr_recv.ct -o "$work/f.c" ) \
        >"$work/f.log" 2>&1; then
    bad "the function-pointer receiver is refused" "exit 0"
elif grep -Fq "no method 'val' for type 'Fn'" "$work/f.log"; then
    ok "the function-pointer receiver keeps its diagnostic"
else
    bad "the function-pointer receiver keeps its diagnostic" "$(sed -n '1,3p' "$work/f.log")"
fi

exit $fail
