#!/bin/sh
# LANG-67 M2: `Rc<T>` is a 1.x spelling alias for `Box<T>` (same layout,
# symbols and ABI). Covers the M2 acceptance subset A67-2…A67-6.
# Usage: sh test/ast/lang67_rc_alias.sh <ct-ast>
set -u
ct=${1:?usage: lang67_rc_alias.sh <ct-ast>}
case "$ct" in /*) ;; *) ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang67rc.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"
cc=${CC:-cc}
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL lang67/rc-alias: $1${2:+: $2}" >&2; }

# 1. Box and Rc compile to the same product (only the source file name differs).
mkdir -p "$work/box/out" "$work/rc/out"
cat >"$work/box/main.ct" <<'CT'
struct Item { int v; }
int main(void)
{
    Box<Item> a = new Item { 7 };
    Box<Item> b = a;
    if (b.at()->v != 7) return 1;
    if (a.refs() != 1) return 2;
    a.release();
    return 0;
}
CT
sed 's/Box</Rc</g' "$work/box/main.ct" >"$work/rc/main.ct"
if ( cd "$work/box" && "$ct" build --emit-c --no-line main.ct -o out ) >"$work/box.log" 2>&1 \
   && ( cd "$work/rc" && "$ct" build --emit-c --no-line main.ct -o out ) >"$work/rc.log" 2>&1 \
   && cmp -s "$work/box/out/main.c" "$work/rc/out/main.c"; then
    ok "A67-3: Box and Rc generate identical C"
else
    bad "A67-3 C identity" "$(cat "$work/box.log" "$work/rc.log" | head -4 | tr '\n' ' ')"
fi
if [ -f "$work/rc/out/main.c" ] && ! grep -q 'Rc_' "$work/rc/out/main.c"; then
    ok "A67-3: no Rc_ symbols"
else
    bad "A67-3 Rc symbols" "generated C still names Rc_"
fi
if [ -f "$work/rc/out/main.c" ] \
   && grep -q 'Box_Item__new' "$work/rc/out/main.c" \
   && grep -q 'Box_Item__payload_release' "$work/rc/out/main.c"; then
    ok "A67-3: Box_Item helpers retained"
else
    bad "A67-3 Box helpers" "missing Box_Item helpers"
fi

# 2. Rc::of / handle copy (no auto clone) / Vec<Rc>.
cat >"$work/alias.ct" <<'CT'
struct Item { int v; }
int main(void)
{
    Rc<Item> a = new Item { 21 };
    Rc<Item> b = a;
    Rc<Item> c = Rc<Item>::of(*a.at());
    Vec<Rc<Item> > v;
    v.h = 0;
    if (a.refs() != 1) return 1;
    if (b.at()->v != 21 || c.at()->v != 21) return 2;
    v.push(a);
    if (a.refs() != 2) return 3;
    v.release();
    b.release();
    c.release();
    a.release();
    return 0;
}
CT
if ( cd "$work" && "$ct" build alias.ct -o alias.bin ) >"$work/alias.log" 2>&1 \
   && "$work/alias.bin"; then
    ok "A67-2/A67-4: Rc handles, Rc::of, Vec<Rc> and no auto clone"
else
    bad "A67-2/A67-4 runtime" "$(cat "$work/alias.log" | head -4 | tr '\n' ' ')"
fi

# 3. Rc/Box never warn under --deny-deprecated.
cat >"$work/dep.ct" <<'CT'
struct Item { int v; }
int main(void) { Rc<Item> a = new Item { 1 }; a.release(); Box<Item> b = new Item { 2 }; b.release(); return 0; }
CT
if ( cd "$work" && "$ct" build --deny-deprecated dep.ct -o dep.bin ) >"$work/dep.log" 2>&1 \
   && ! grep -qi deprecated "$work/dep.log"; then
    ok "A67-5: Box and Rc are silent under --deny-deprecated"
else
    bad "A67-5 deprecation" "$(cat "$work/dep.log" | head -4 | tr '\n' ' ')"
fi

# 4. Arc / Weak are unavailable in 1.x and carry E-LANG-005.
for ty in Arc Weak; do
    cat >"$work/$ty.ct" <<CT
int main(void) { $ty<int> x; return 0; }
CT
    if ( cd "$work" && "$ct" build $ty.ct -o $ty.bin ) >"$work/$ty.log" 2>&1; then
        bad "A67-6 $ty" "accepted in 1.x"
    elif grep -q "'$ty<T>' is not available in Ct 1.x; it lands in 2.0" "$work/$ty.log"; then
        ok "A67-6: $ty is unavailable in 1.x"
    else
        bad "A67-6 $ty" "$(head -3 "$work/$ty.log" | tr '\n' ' ')"
    fi
done

# 5. User struct Rc<T> wins; a local identifier named Rc is still an identifier.
cat >"$work/userrc.ct" <<'CT'
struct Rc<T> { T v; }
int main(void) { Rc<int> x = { 3 }; return x.v == 3 ? 0 : 1; }
CT
cat >"$work/idrc.ct" <<'CT'
int main(void) { int Rc = 3; Rc = Rc + 1; return Rc == 4 ? 0 : 1; }
CT
if ( cd "$work" && "$ct" build userrc.ct -o userrc.bin ) >"$work/userrc.log" 2>&1 \
   && "$work/userrc.bin" && ( cd "$work" && "$ct" build idrc.ct -o idrc.bin ) >"$work/idrc.log" 2>&1 \
   && "$work/idrc.bin"; then
    ok "A67-2/N7/N12: user struct Rc<T> and identifier Rc remain valid"
else
    bad "A67-2/N7/N12" "$(cat "$work/userrc.log" "$work/idrc.log" | head -4 | tr '\n' ' ')"
fi

# 6. core::Rc<T> qualified spelling and first-use sizeof(Rc<T>) (M2 REV).
cat >"$work/corequal.ct" <<'CT'
struct Item { int v; }
int main(void)
{
    core::Rc<Item> a = new Item { 5 };
    return a.at()->v == 5 ? 0 : 1;
}
CT
if ( cd "$work" && "$ct" build corequal.ct -o corequal.bin ) >"$work/corequal.log" 2>&1 \
   && "$work/corequal.bin"; then
    ok "A67-2: core::Rc<T> qualified declaration"
else
    bad "core::Rc qualified" "$(cat "$work/corequal.log" | head -4 | tr '\n' ' ')"
fi
cat >"$work/sizeofrc.ct" <<'CT'
struct Item { int v; }
int main(void) { return sizeof(Rc<Item>) > 0 ? 0 : 1; }
CT
if ( cd "$work" && "$ct" build sizeofrc.ct -o sizeofrc.bin ) >"$work/sizeofrc.log" 2>&1 \
   && "$work/sizeofrc.bin"; then
    ok "A67-2: sizeof(Rc<T>) first use"
else
    bad "sizeof(Rc<T>) first use" "$(cat "$work/sizeofrc.log" | head -4 | tr '\n' ' ')"
fi

echo "lang67/rc-alias: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
