#!/usr/bin/env bash
# SH-192: generated C pre-declaration trimming (battle `sh192-fwddecl` A).
#
# Rule (D-112 / verdict §3.1): for every multi-file unit (the `.c` and its
# same-named `.h`) keep a `struct/union X;` pre-declaration iff X appears as a
# whole word in the pair's final body text; both halves of a pair share the
# reference set.  `*.abi.*`, `ct_runtime.c/.h`, shims and the single-file
# products stay out of scope.
#
# The probe emits the compiler C with the compiler under test and checks:
#   * the pre-declaration share is below 10% of the generated tree;
#   * no user unit keeps a pre-declaration its .c/.h pair never references;
#   * .c / .h stay self-contained: 129/129 .c and 131/131 .h compile alone;
#   * the product set (still only .c/.h, no ct_fwd.h) and the out-of-scope
#     runtime header/source and ABI header are unchanged;
#   * a focal fixture keeps a `union` declaration with its kind, keeps a tag
#     whose only reference is its vtable/prototype parameter, and drops a tag
#     the file never references; the single-file shape keeps its full block.
#
# Usage: bash test/ast/p192_fwddecl.sh <ct-ast>
set -u
CT=${1:?usage: p192_fwddecl.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
CC=${CC:-cc}
work=$(mktemp -d "${TMPDIR:-/tmp}/p192fwd.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL p192fwd: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }
fwd_re='^(struct|union) [A-Za-z_][A-Za-z0-9_]*;$'

# ---- 1) the compiler tree: size, ratio and product set --------------------
mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct \
        -o "$work/gen" >"$work/emit.log" 2>&1; then
    bad "cannot emit the compiler C" "$(sed -n '1,3p' "$work/emit.log" | tr '\n' ' ')"
    echo "p192_fwddecl: FAIL ($fail failure(s))"
    exit 1
fi

nc=$(find "$work/gen" -maxdepth 1 -type f -name '*.c' | wc -l | tr -d ' ')
nh=$(find "$work/gen" -maxdepth 1 -type f -name '*.h' | wc -l | tr -d ' ')
if [ "$nc" = 129 ] && [ "$nh" = 131 ]; then
    ok "the compiler tree is still 129 .c + 131 .h"
else
    bad "the compiler tree is $nc .c + $nh .h (want 129 + 131)"
fi
if [ ! -e "$work/gen/ct_fwd.h" ]; then
    ok "no shared ct_fwd.h product"
else
    bad "a shared ct_fwd.h product appeared"
fi
extra=$(find "$work/gen" -maxdepth 1 -type f ! -name '*.c' ! -name '*.h' | wc -l | tr -d ' ')
if [ "$extra" = 0 ]; then
    ok "the product set is still only .c/.h"
else
    bad "the emitter wrote $extra non-.c/.h product file(s)"
fi

total=$(cat "$work/gen"/*.c "$work/gen"/*.h | wc -l | tr -d ' ')
fwd=$(grep -hE "$fwd_re" "$work/gen"/*.c "$work/gen"/*.h | wc -l | tr -d ' ')
pct=$(awk -v f="$fwd" -v t="$total" 'BEGIN { if (t > 0) printf "%.2f", 100.0 * f / t; else print "0.00" }')
if [ "$fwd" -gt 0 ] && [ $((fwd * 10)) -lt "$total" ]; then
    ok "pre-declarations are $fwd / $total lines ($pct%, target < 10%)"
else
    bad "pre-declarations are $fwd / $total lines ($pct%, target < 10%)"
fi

# ---- 2) no user unit keeps an unreferenced pre-declaration ----------------
if python3 - "$work/gen" >"$work/unref.out" 2>&1 <<'PY'
import glob
import os
import re
import sys

d = sys.argv[1]
pat = re.compile(r'^(struct|union) ([A-Za-z_][A-Za-z0-9_]*);$')
skip = ("ct_runtime.c", "ct_runtime.h")
files = [f for f in glob.glob(os.path.join(d, "*.c")) + glob.glob(os.path.join(d, "*.h"))
         if os.path.basename(f) not in skip and not f.endswith(".shim.h")]

def lines(p):
    return open(p, encoding="utf-8", errors="replace").read().splitlines()

# ct_runtime.h is out of A's scope and still carries the run's full
# pre-declaration set; it is the universe the user units were emitted from.
universe = set(m.group(2) for l in lines(os.path.join(d, "ct_runtime.h"))
               if (m := pat.match(l)))
over = under = total = 0
for f in sorted(files):
    base = os.path.basename(f)[:-2]
    pair = [f]
    for ext in (".c", ".h"):
        q = os.path.join(d, base + ext)
        if q != f and os.path.exists(q) and os.path.basename(q) not in skip:
            pair.append(q)
    body = "\n".join(l for q in pair for l in lines(q) if not pat.match(l))
    refs = universe & set(re.findall(r'[A-Za-z_][A-Za-z0-9_]*', body))
    have = set(m.group(2) for l in lines(f) if (m := pat.match(l)))
    missing = sorted(refs - have)
    if missing:
        under += len(missing)
        if under <= 5:
            print("missing %s: %s" % (os.path.basename(f), ", ".join(missing[:3])))
    for l in lines(f):
        m = pat.match(l)
        if not m:
            continue
        total += 1
        if m.group(2) not in refs:
            over += 1
            if over <= 5:
                print("unreferenced %s: %s" % (os.path.basename(f), l))
print("user_fwd=%d unreferenced=%d missing=%d" % (total, over, under))
sys.exit(0 if over == 0 and under == 0 else 1)
PY
then
    ok "every user unit keeps exactly the pre-declarations its pair references"
else
    bad "user units do not keep exactly their pair's referenced pre-declarations" \
        "$(head -n 3 "$work/unref.out" | tr '\n' ' ')"
fi

# ---- 3) self-containment: 129/129 .c and 131/131 .h compile alone --------
# Mirror seed-ct.sh's `-D_DEFAULT_SOURCE`: Linux glibc hides O_NOFOLLOW and
# other POSIX names under plain `-std=c99`, while the real seed build has it.
cfail=0
for f in "$work/gen"/*.c; do
    if ! "$CC" -std=c99 -D_DEFAULT_SOURCE -fsyntax-only -I "$work/gen" "$f" >"$work/cc.err" 2>&1; then
        cfail=$((cfail + 1))
        [ "$cfail" -le 2 ] && printf '         %s: %s\n' "$(basename "$f")" "$(head -n 1 "$work/cc.err")" >&2
    fi
done
if [ "$cfail" = 0 ]; then
    ok "129/129 generated .c files are self-contained"
else
    bad "$cfail generated .c file(s) do not compile alone"
fi
hfail=0
for f in "$work/gen"/*.h; do
    printf '#include "%s"\n' "$(basename "$f")" >"$work/hcheck.c"
    if ! "$CC" -std=c99 -D_DEFAULT_SOURCE -fsyntax-only -I "$work/gen" "$work/hcheck.c" >"$work/cc.err" 2>&1; then
        hfail=$((hfail + 1))
        [ "$hfail" -le 2 ] && printf '         %s: %s\n' "$(basename "$f")" "$(head -n 1 "$work/cc.err")" >&2
    fi
done
if [ "$hfail" = 0 ]; then
    ok "131/131 generated .h files compile alone"
else
    bad "$hfail generated .h file(s) do not compile alone"
fi

# The .c includes its own .h as before (the include list is not part of A).
withh=0
own=0
for f in "$work/gen"/*.c; do
    b=$(basename "$f" .c)
    h=$b
    [ "$b" = String ] && h=String_
    if [ -f "$work/gen/$h.h" ]; then
        withh=$((withh + 1))
        if grep -qF "#include \"$h.h\"" "$f"; then own=$((own + 1)); fi
    fi
done
if [ "$withh" = 128 ] && [ "$own" = 128 ]; then
    ok "128/128 paired .c files still include their own header"
else
    bad "paired .c files including their own header are $own/$withh (want 128/128)"
fi

# ---- 4) out-of-scope products stay byte-identical -------------------------
for f in ct_runtime.h ct_runtime.c; do
    if cmp -s "bootstrap/ct-ast/$f" "$work/gen/$f"; then
        ok "$f is unchanged (outside A's scope)"
    else
        bad "$f changed although it is outside A's scope" \
            "$(diff -u "bootstrap/ct-ast/$f" "$work/gen/$f" | head -n 6 | tr '\n' ' ')"
    fi
done
mkdir -p "$work/lib"
if ! "$CT" build --lib test/modules/p39_lib/lib.h.ct --outdir "$work/lib" \
        >"$work/lib.log" 2>&1; then
    bad "cannot build the --lib fixture" "$(sed -n '1,3p' "$work/lib.log" | tr '\n' ' ')"
elif cmp -s test/modules/p39_lib/lib.expected.abi.h "$work/lib/lib.abi.h"; then
    ok "the --lib ABI header is unchanged"
else
    bad "the --lib ABI header changed" \
        "$(diff -u test/modules/p39_lib/lib.expected.abi.h "$work/lib/lib.abi.h" | head -n 6 | tr '\n' ' ')"
fi

# ---- 5) focal fixture: union kind, vtable text, dropped unused tag --------
mkdir -p "$work/fix"
cat >"$work/fix/s.h.ct" <<'EOF'
pub struct S { int x; };
EOF
cat >"$work/fix/api.h.ct" <<'EOF'
import s;

pub union Value { int i; char c; };

pub trait T {
    void take(struct S *p);
}

pub struct Holder { union Value v; } use T;

impl T for Holder {
    void take(struct S *p) { p->x = 1; }
}

pub struct NeverUsed { int q; };
EOF
cat >"$work/fix/main.ct" <<'EOF'
import api;
import s;

int main(void)
{
    struct S s;
    struct Holder h;
    union Value v = { .i = 3 };
    s.x = 2;
    h.take(&s);
    printf("%d %d\n", s.x, v.i);
    return 0;
}
EOF
mkdir -p "$work/fixgen"
if ! "$CT" build --emit-c -I "$work/fix" "$work/fix/main.ct" \
        -o "$work/fixgen" >"$work/fix.log" 2>&1; then
    bad "cannot emit the focal fixture" "$(sed -n '1,3p' "$work/fix.log" | tr '\n' ' ')"
else
    if grep -q '^struct S;$' "$work/fixgen/api.h" \
       && grep -q 'void (\*take)(void \*, struct S \*);' "$work/fixgen/api.h"; then
        ok "a vtable/prototype parameter keeps its tag declaration"
    else
        bad "the vtable parameter tag was dropped from api.h"
    fi
    if grep -q '^union Value;$' "$work/fixgen/main.c" \
       && grep -q '^union Value;$' "$work/fixgen/api.h" \
       && ! grep -q '^struct Value;$' "$work/fixgen/main.c" \
       && ! grep -q '^struct Value;$' "$work/fixgen/api.h"; then
        ok "union pre-declarations keep the union kind"
    else
        bad "a union pre-declaration lost its kind or went missing"
    fi
    if ! grep -q '^struct NeverUsed;$' "$work/fixgen/main.c"; then
        ok "main.c drops the tag its own pair never references"
    else
        bad "main.c still carries an unreferenced struct NeverUsed;"
    fi
    if ! grep -q '^struct Buf;$' "$work/fixgen/api.h" \
       && ! grep -q '^struct Buf;$' "$work/fixgen/s.h"; then
        ok "user headers drop the runtime tags they never reference"
    else
        bad "a user header still carries an unreferenced runtime tag"
    fi
    if ! grep -q '^struct NeverUsed;$' "$work/fixgen/s.h" \
       && ! grep -q '^union Value;$' "$work/fixgen/s.h" \
       && ! grep -q '^struct Holder;$' "$work/fixgen/s.h" \
       && grep -q '^struct S;$' "$work/fixgen/s.h"; then
        ok "the s.h/s.c pair keeps only its own referenced tag"
    else
        bad "the s.h/s.c pair kept tags its body never references"
    fi
    fcfail=0
    for f in "$work/fixgen"/*.c; do
        if ! "$CC" -std=c99 -fsyntax-only -I "$work/fixgen" "$f" >"$work/cc.err" 2>&1; then
            fcfail=$((fcfail + 1))
            [ "$fcfail" -le 2 ] && printf '         %s: %s\n' "$(basename "$f")" "$(head -n 1 "$work/cc.err")" >&2
        fi
    done
    if [ "$fcfail" = 0 ]; then
        ok "the focal fixture's generated C compiles"
    else
        bad "$fcfail focal fixture .c file(s) do not compile"
    fi
fi

# Single-file shape stays outside A: the full block is still there.
mkdir -p "$work/fixsingle"
if ! "$CT" build --emit-c=single -I "$work/fix" "$work/fix/main.ct" \
        -o "$work/fixsingle" >"$work/fixsingle.log" 2>&1; then
    bad "cannot emit the focal fixture as a single file" \
        "$(sed -n '1,3p' "$work/fixsingle.log" | tr '\n' ' ')"
elif grep -q '^struct NeverUsed;$' "$work/fixsingle/main.c" \
     && grep -q '^union Value;$' "$work/fixsingle/main.c" \
     && grep -q '^struct S;$' "$work/fixsingle/main.c"; then
    ok "the single-file product keeps its full pre-declaration block"
else
    bad "the single-file product was trimmed by A"
fi

if [ "$fail" -eq 0 ]; then
    echo "p192_fwddecl: OK"
    exit 0
fi
echo "p192_fwddecl: FAIL ($fail failure(s))"
exit 1
