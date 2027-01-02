#!/usr/bin/env bash
# CTC-FWD-METHODS: `methods` member table forward visibility + D-116 static
# method receiver consistency.
#
# A: sibling methods in one `methods` block may call each other regardless of
#    declaration order (Counter even/odd mutual recursion, compile mode).
# B: D-116 S2 multi-unit: a `pub static` method called through an instance
#    handle (`Pool::get()->text(n)`) emits a static call (no `_ct_tmp` receiver)
#    and the generated C compiles and runs.
# C: D-116 S5b: a private `static` helper called through an instance handle has
#    the same shape.
#
# Usage: bash test/ast/ctc_fwd_methods.sh <ct-ast>
set -u
CT=${1:?usage: ctc_fwd_methods.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
CC=${CC:-cc}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ctcfwd.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL ctc_fwd_methods: $1${2:+: $2}" >&2; }

# ---------------------------------------------------------------- A forward --
p="$tmp/a"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct Counter { int n; }
methods Counter {
    int even(int k) { if (k == 0) return 1; return self->odd(k - 1); }
    int odd(int k)  { if (k == 0) return 0; return self->even(k - 1); }
}
int main(void) {
    struct Counter c;
    c.n = 0;
    if (c.even(4) != 1) return 1;
    if (c.even(3) != 0) return 2;
    return 0;
}
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/ct.log" 2>&1; then
    ok "A: forward sibling methods parse (compile mode)"
    if "$CC" -w -std=c99 "$p/main.c" -o "$p/main" >"$p/cc.log" 2>&1; then
        if "$p/main"; then
            ok "A: forward sibling methods compile and run"
        else
            bad "A: forward sibling methods run" "exit $?"
        fi
    else
        bad "A: forward sibling methods cc" "$(head -3 "$p/cc.log" | tr '\n' ' ')"
    fi
else
    bad "A: forward sibling methods parse" "$(head -3 "$p/ct.log" | tr '\n' ' ')"
fi

# ------------------------------------------------------------- B D-116 S2 --
p="$tmp/b"
mkdir -p "$p/impl"
cat >"$p/impl/lib.h.ct" <<'CT'
pub struct Pool { int n; }
methods Pool {
    pub static struct Pool * get(void) { static struct Pool pool; return &pool; }
    pub static int text(int n) { return n; }
}
CT
cat >"$p/impl/other.h.ct" <<'CT'
import impl::lib;
pub int wrap(int n) { return Pool::get()->text(n); }
CT
cat >"$p/main.ct" <<'CT'
import impl::other;
int main(void) { return wrap(3); }
CT
if "$CT" build -I "$p" "$p/main.ct" -o "$p/out" >"$p/log" 2>&1; then
    "$p/out"
    rc=$?
    if [ "$rc" = 3 ]; then
        ok "B: D-116 S2 instance handle static call compiles and runs"
    else
        bad "B: D-116 S2 run" "exit $rc (want 3)"
    fi
else
    bad "B: D-116 S2 build" "$(head -4 "$p/log" | tr '\n' ' ')"
fi

# ------------------------------------------------------------ C D-116 S5b --
p="$tmp/c"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
static int g_note;
struct Pool { int g; }
methods Pool {
    static struct Pool * get(void) { static struct Pool pool; return &pool; }
    static void note(int x) { g_note = x; }
}
int main(void) {
    Pool::get()->note(7);
    return g_note == 7 ? 0 : 1;
}
CT
if ( cd "$p" && "$CT" main.ct -o main.c ) >"$p/ct.log" 2>&1 \
   && "$CC" -w -std=c99 "$p/main.c" -o "$p/main" >"$p/cc.log" 2>&1; then
    if "$p/main"; then
        if grep -q "_ct_tmp" "$p/main.c"; then
            bad "C: D-116 S5b receiver materialised" "$(grep -n '_ct_tmp' "$p/main.c" | head -2 | tr '\n' ' ')"
        else
            ok "C: D-116 S5b private static helper via instance handle"
        fi
    else
        bad "C: D-116 S5b run" "exit $?"
    fi
else
    bad "C: D-116 S5b compile" "$(head -4 "$p/ct.log" "$p/cc.log" 2>/dev/null | tr '\n' ' ')"
fi

echo "ctc_fwd_methods: $pass passed, $fail failed"
[ "$fail" = 0 ]
