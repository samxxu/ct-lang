#!/usr/bin/env bash
# LANG-57: exported-surface visibility diagnostics and `match` subject inference.
#
# Two debt items from the v1.3.5 report:
#
#   * a non-`pub` ADT used by value in an exported `Vec<E>` / `Map<K,E>` used to
#     fall through to cc (`declaration of 'struct Val' will not be visible outside
#     of this function`); Ct must report a fixed code that says "make it pub or
#     move the use off the exported surface".
#   * `match (*ptr)` (and a field chain rooted at a dereference) used to report
#     `cannot determine the type of the match subject`; the static type is
#     inferable, so the subject is accepted. A subject whose type is still not
#     inferable (a conditional expression) keeps a fixed diagnostic and must
#     build after assigning it to an intermediate value.
#
# Usage: bash test/ast/lang57_export_diag.sh <ct-ast>
set -u
CT=${1:?usage: lang57_export_diag.sh <ct-ast>}
case "$CT" in
    /*) ;;
    *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
CC=${CC:-cc}
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang57.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL lang57: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }
has() { grep -qF -- "$2" "$1"; }

# build <dir> <args...>: run `ct build` inside <dir>, log to build.log.
build() {
    d=$1
    shift
    mkdir -p "$d/out"
    ( cd "$d" && "$CT" build "$@" ) >"$d/build.log" 2>&1
}

# assert_diag <dir> <label> <code> <fragment> <hint>: the build fails with the
# fixed diagnostic code and fragment, and no cc visibility warning escapes.
assert_diag() {
    d=$1
    label=$2
    code=$3
    fragment=$4
    hint=$5
    log="$d/build.log"
    if grep -qF -- "[$code]" "$log"; then
        ok
    else
        bad "$label: missing fixed diagnostic [$code]" "$(head -4 "$log" | tr '\n' ' ')"
    fi
    # FR-09: the code must come with a source position.
    if grep -Eq ':[0-9]+:[0-9]+: error: ' "$log"; then
        ok
    else
        bad "$label: [$code] carries no file:line:col position" "$(head -4 "$log" | tr '\n' ' ')"
    fi
    if grep -qF -- "$fragment" "$log"; then
        ok
    else
        bad "$label: diagnostic does not name '$fragment'" "$(head -4 "$log" | tr '\n' ' ')"
    fi
    if grep -qF -- "$hint" "$log"; then
        ok
    else
        bad "$label: diagnostic does not say '$hint'" "$(head -4 "$log" | tr '\n' ' ')"
    fi
    if grep -q 'declaration of .struct .* will not be visible outside of this function' "$log"; then
        bad "$label: the cc visibility warning still escapes" "$(grep -m1 'will not be visible' "$log")"
    else
        ok
    fi
    if grep -q 'conflicting types' "$log"; then
        bad "$label: the build still reaches a cc error" "$(grep -m1 'conflicting types' "$log")"
    else
        ok
    fi
    if grep -q 'incomplete type' "$log"; then
        bad "$label: the build still reaches a cc incomplete-type error" "$(grep -m1 'incomplete type' "$log")"
    else
        ok
    fi
}

# ---- 1. non-pub ADT by value in an exported Vec<E> ----------------------
d=$tmp/vec_nonpub
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
enum Val {
    VInt(int v),
    VStr(String s),
}

pub Vec<Val> make_vals(void) {
    Vec<Val> vals = {};
    vals.push(Val.VInt(1));
    return vals;
}

pub int vals_len(Vec<Val> vals) {
    return vals.len();
}
CT
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>
import x;

int main(void) {
    Vec<Val> vals = make_vals();
    printf("len=%d\n", vals_len(vals));
    return 0;
}
CT
if build "$d" --diag-codes -I lib prog.ct -o out/prog; then
    bad "vec_nonpub: the non-pub Vec<Val> export was accepted"
else
    ok
fi
assert_diag "$d" "vec_nonpub" "E-TYPE-003" "uses non-pub type 'Val'" "declare 'Val' pub or move this use off the exported surface"

# ---- 2. non-pub ADT by value in an exported Map<String, E> ---------------
d=$tmp/map_nonpub
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
enum Val {
    VInt(int v),
}

pub Map<String, Val> make_map(void) {
    Map<String, Val> m = {};
    return m;
}
CT
cat >"$d/prog.ct" <<'CT'
import x;
int main(void) {
    Map<String, Val> m = make_map();
    return m.len();
}
CT
if build "$d" --diag-codes -I lib prog.ct -o out/prog; then
    bad "map_nonpub: the non-pub Map<String,Val> export was accepted"
else
    ok
fi
assert_diag "$d" "map_nonpub" "E-TYPE-003" "uses non-pub type 'Val'" "declare 'Val' pub or move this use off the exported surface"

# ---- 3. non-pub ADT in an exported struct field -------------------------
d=$tmp/field_nonpub
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
enum Val {
    VInt(int v),
}

pub struct Holder {
    Vec<Val> vals;
}
CT
cat >"$d/prog.ct" <<'CT'
import x;
int main(void) { return 0; }
CT
if build "$d" --diag-codes -I lib prog.ct -o out/prog; then
    bad "field_nonpub: the non-pub Vec<Val> field was accepted"
else
    ok
fi
assert_diag "$d" "field_nonpub" "E-TYPE-003" "uses non-pub type 'Val'" "declare 'Val' pub or move this use off the exported surface"

# ---- 3b. non-pub ADT in an exported global -----------------------------
d=$tmp/global_nonpub
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
enum Val {
    VInt(int v),
}

pub Vec<Val> g;
CT
cat >"$d/prog.ct" <<'CT'
import x;
int main(void) { return g.len(); }
CT
if build "$d" --diag-codes -I lib prog.ct -o out/prog; then
    bad "global_nonpub: the non-pub Vec<Val> global was accepted"
else
    ok
fi
assert_diag "$d" "global_nonpub" "E-TYPE-003" "uses non-pub type 'Val'" "declare 'Val' pub or move this use off the exported surface"

# ---- 4. the same shape with `pub` builds, links and runs ----------------
d=$tmp/pub_ok
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
pub enum Val {
    VInt(int v),
    VStr(String s),
}

pub Vec<Val> make_vals(void) {
    Vec<Val> vals = {};
    vals.push(Val.VInt(1));
    vals.push(Val.VInt(2));
    return vals;
}

pub int vals_len(Vec<Val> vals) {
    return vals.len();
}

pub int first_val(Vec<Val> vals) {
    match (vals.at(0)) {
        Val.VInt(v) => { return v; }
        _ => { return -1; }
    }
}
CT
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>
import x;

int main(void) {
    Vec<Val> vals = make_vals();
    printf("len=%d first=%d\n", vals_len(vals), first_val(vals));
    return 0;
}
CT
printf 'len=2 first=1\n' >"$d/expected.out"
if build "$d" -I lib prog.ct -o out/prog; then
    ok
else
    bad "pub_ok: the pub Vec<Val> export did not build" "$(head -6 "$d/build.log" | tr '\n' ' ')"
fi
if grep -q 'warning:' "$d/build.log"; then
    bad "pub_ok: the build still emits a warning" "$(grep -m1 'warning:' "$d/build.log")"
else
    ok
fi
if [ -x "$d/out/prog" ] && "$d/out/prog" >"$d/out.txt" 2>&1 \
   && cmp -s "$d/out.txt" "$d/expected.out"; then
    ok
else
    bad "pub_ok: output differs" "$(tr '\n' ' ' <"$d/out.txt" 2>/dev/null)"
fi

# ---- 5. match (*ptr) and field chains rooted at a dereference -----------
d=$tmp/match_deref
mkdir -p "$d"
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>

enum E {
    ENone(),
    EInt(int v),
}

struct Holder {
    E e;
}

struct Outer {
    Holder inner;
}

int take_stmt(E *p) {
    match (*p) {
        E.EInt(v) => { return v + 1; }
        _ => { return 0; }
    }
}

int take_expr(E *p) {
    return match (*p) {
        E.EInt(v) => v + 2,
        _ => 0,
    };
}

int take_deref_field(Holder *h) {
    match ((*h).e) {
        E.EInt(v) => { return v + 3; }
        _ => { return 0; }
    }
}

int take_arrow_field(Holder *h) {
    match (h->e) {
        E.EInt(v) => { return v + 4; }
        _ => { return 0; }
    }
}

int take_chain(Outer *o) {
    match (o->inner.e) {
        E.EInt(v) => { return v + 5; }
        _ => { return 0; }
    }
}

int main(void) {
    E e = E.EInt(7);
    Holder h;
    Outer o;
    h.e = e;
    o.inner.e = e;
    printf("stmt=%d expr=%d deref=%d arrow=%d chain=%d\n",
           take_stmt(&e), take_expr(&e), take_deref_field(&h),
           take_arrow_field(&h), take_chain(&o));
    return 0;
}
CT
printf 'stmt=8 expr=9 deref=10 arrow=11 chain=12\n' >"$d/expected.out"
if build "$d" prog.ct -o out/prog; then
    ok
else
    bad "match_deref: the deref / field-chain subject did not build" "$(head -6 "$d/build.log" | tr '\n' ' ')"
fi
if [ -x "$d/out/prog" ] && "$d/out/prog" >"$d/out.txt" 2>&1 \
   && cmp -s "$d/out.txt" "$d/expected.out"; then
    ok
else
    bad "match_deref: output differs" "$(tr '\n' ' ' <"$d/out.txt" 2>/dev/null)"
fi

# ---- 6. a subject whose type cannot be inferred keeps a fixed code ------
d=$tmp/match_conditional
mkdir -p "$d"
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>

enum E {
    ENone(),
    EInt(int v),
}

int pick(int c, E a, E b) {
    match (c ? a : b) {
        E.EInt(v) => { return v; }
        _ => { return 0; }
    }
}

int main(void) {
    E a = E.EInt(3);
    E b = E.EInt(4);
    printf("%d\n", pick(1, a, b));
    return 0;
}
CT
if build "$d" --diag-codes prog.ct -o out/prog; then
    bad "match_conditional: an uninferable subject was accepted"
else
    ok
fi
if has "$d/build.log" "[E-TYPE-004]"; then
    ok
else
    bad "match_conditional: missing fixed diagnostic [E-TYPE-004]" "$(head -3 "$d/build.log" | tr '\n' ' ')"
fi
if has "$d/build.log" "cannot determine the type of the match subject"; then
    ok
else
    bad "match_conditional: diagnostic text changed unexpectedly" "$(head -3 "$d/build.log" | tr '\n' ' ')"
fi
if grep -Eq ':[0-9]+:[0-9]+: error: ' "$d/build.log"; then
    ok
else
    bad "match_conditional: [E-TYPE-004] carries no file:line:col position" "$(head -3 "$d/build.log" | tr '\n' ' ')"
fi

# ---- 7. the documented intermediate value makes that program legal ------
d=$tmp/match_intermediate
mkdir -p "$d"
cat >"$d/prog.ct" <<'CT'
#include <stdio.h>

enum E {
    ENone(),
    EInt(int v),
}

int pick(int c, E a, E b) {
    E v = c ? a : b;
    match (v) {
        E.EInt(x) => { return x; }
        _ => { return 0; }
    }
}

int main(void) {
    E a = E.EInt(3);
    E b = E.EInt(4);
    printf("%d %d\n", pick(1, a, b), pick(0, a, b));
    return 0;
}
CT
printf '3 4\n' >"$d/expected.out"
if build "$d" --diag-codes prog.ct -o out/prog; then
    ok
else
    bad "match_intermediate: the documented workaround did not build" "$(head -4 "$d/build.log" | tr '\n' ' ')"
fi
if [ -x "$d/out/prog" ] && "$d/out/prog" >"$d/out.txt" 2>&1 \
   && cmp -s "$d/out.txt" "$d/expected.out"; then
    ok
else
    bad "match_intermediate: output differs" "$(tr '\n' ' ' <"$d/out.txt" 2>/dev/null)"
fi

printf 'lang57: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] && echo "OK lang57"
[ "$fail" -eq 0 ]
