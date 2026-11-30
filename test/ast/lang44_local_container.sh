#!/usr/bin/env bash
# LANG-44 (D34-8 档4): a local `Vec` / `Map` / `Box` handle is released at its
# scope exit. The conservative side wins: a handle that is transferred (stored
# into a field, passed by value, address-taken, stored into a global) is NOT
# released here -- a leak is recoverable, while a second `release` of a
# container aborts (spec:2676-2677) and a freed view is a use-after-free.
#
# Claims (LANG-44 §3 J1-J4):
#   1. J1 -- a local `Vec<String>` / `Map<int, String>` / `Box<String>` in a
#      block: `ct_str_live_count()` is back to the baseline after the block
#      (before the fix the handle and its owning elements had no release site);
#   2. J2 -- a transferred handle is not released twice: a by-value pass whose
#      callee releases, a field assignment, and an explicit `release()` all run
#      with no abort and the expected counts;
#   3. J3 -- a handle that escapes through `&v` or a global store is kept alive
#      (leak) and the program does not abort (spec:682-683);
#   4. J4 -- the LANG-27 cascade suite (`test/ast/p_lang27_cascade.sh`) stays
#      green with the same compiler: field glue, zero handles, `get` zero value
#      and the ASan/leak checks are unchanged;
#   5. the AST path (`--ir=off`) and the LIR path (`--ir=on`) emit the same C
#      tree byte for byte.
#
# Usage: bash test/ast/lang44_local_container.sh <ct-ast>
set -u
CT=${1:?usage: lang44_local_container.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang44.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang44: %s%s\n' "$1" "${2:+: $2}" >&2; }

emit() { # <tag> <dir> <mode>
    local tag=$1 dir=$2 mode=$3
    rm -rf "$work/$tag"
    mkdir -p "$work/$tag"
    ( cd "$root" && "$CT" build "$mode" --emit-c --no-line "$dir/prog.ct" \
        -o "$work/$tag" ) >"$work/$tag.emit" 2>&1
}

run_bin() { # <tag> <bin> <expected>
    local tag=$1 bin=$2 exp=$3
    if ! "$bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "$tag run" "$(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
    if ! cmp -s "$exp" "$work/$tag.out"; then
        bad "$tag output" "$(diff "$exp" "$work/$tag.out" | head -8 | tr '\n' ' ')"
        return 1
    fi
    ok "$tag"
    return 0
}

# How many times a release call for a named handle appears in main's body.
main_releases() { # <c-file> <call-text>
    python3 - "$1" "$2" <<'PY'
import sys
src = open(sys.argv[1], encoding="utf-8").read().splitlines()
call = sys.argv[2]
start = None
for i, line in enumerate(src):
    if line.startswith("int main(void) {") or line.startswith("int main(void){"):
        start = i
        break
if start is None:
    sys.exit("no main definition")
depth = 0
body = []
for line in src[start:]:
    body.append(line)
    depth += line.count("{") - line.count("}")
    if depth == 0:
        break
print("\n".join(body).count(call))
PY
}

# ---------------------------------------------------------------------------
# 1. J1: the local handles release at the block exit (live back to baseline).
# ---------------------------------------------------------------------------
mkdir -p "$work/j1"
cat >"$work/j1/prog.ct" <<'CT'
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        Vec<String> v;
        String a = "a".to_string();
        String b = "b".to_string();
        v.push(a);
        v.push(b);
        a.release();
        b.release();
        printf("vec %d len=%d\n", ct_str_live_count(), v.len());
    }
    printf("after vec %d\n", ct_str_live_count());
    {
        Map<int, String> m;
        String c = "c".to_string();
        m.put(1, c);
        c.release();
        printf("map %d len=%d\n", ct_str_live_count(), m.len());
    }
    printf("after map %d\n", ct_str_live_count());
    {
        String d = "d".to_string();
        Box<String> bx = Box<String>::of(d);
        d.release();
        printf("box %d refs=%d\n", ct_str_live_count(), bx.refs());
    }
    printf("after box %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j1/prog.exp" <<'OUT'
base 0
vec 2 len=2
after vec 0
map 1 len=1
after map 0
box 1 refs=1
after box 0
OUT

# ---------------------------------------------------------------------------
# 2. J2: transferred handles are not released twice (no abort).
# ---------------------------------------------------------------------------
mkdir -p "$work/j2"
cat >"$work/j2/prog.ct" <<'CT'
struct Holder { Vec<String> v; }

void eat(Vec<String> v)
{
    v.release();
}

int main(void)
{
    {
        Vec<String> v;
        String a = "x".to_string();
        v.push(a);
        a.release();
        eat(v);
        printf("eat ok %d\n", ct_str_live_count());
    }
    {
        Vec<String> v;
        String a = "y".to_string();
        v.push(a);
        a.release();
        struct Holder h;
        h.v = v;
        printf("field ok %d\n", ct_str_live_count());
        h.v.release();
    }
    {
        Vec<String> v;
        String a = "q".to_string();
        v.push(a);
        a.release();
        v.release();
        printf("explicit ok %d\n", ct_str_live_count());
    }
    printf("done %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j2/prog.exp" <<'OUT'
eat ok 0
field ok 1
explicit ok 0
done 0
OUT

# ---------------------------------------------------------------------------
# 3. J3: an escaped handle leaks but does not abort.
# ---------------------------------------------------------------------------
mkdir -p "$work/j3"
cat >"$work/j3/prog.ct" <<'CT'
Vec<String> g;

void keep(Vec<String> *p)
{
    (void)p;
}

int main(void)
{
    {
        Vec<String> v;
        String a = "z".to_string();
        v.push(a);
        a.release();
        keep(&v);
        printf("addr %d\n", ct_str_live_count());
    }
    {
        Vec<String> v;
        String a = "w".to_string();
        v.push(a);
        a.release();
        g = v;
        printf("global %d\n", ct_str_live_count());
    }
    printf("leak ok %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j3/prog.exp" <<'OUT'
addr 1
global 2
leak ok 2
OUT

# ---------------------------------------------------------------------------
# Compile and run every program.
# ---------------------------------------------------------------------------
for tag in j1 j2 j3; do
    rm -rf ".ctbuild"
    if ! ( cd "$root" && "$CT" build --ir=off "$work/$tag/prog.ct" \
            -o "$work/$tag.bin" ) >"$work/$tag.build" 2>&1; then
        bad "$tag build" "$(head -3 "$work/$tag.build" | tr '\n' ' ')"
        continue
    fi
    run_bin "$tag" "$work/$tag.bin" "$work/$tag/prog.exp"
done

# ---------------------------------------------------------------------------
# J2 C-shape: the caller does not print a release for the transferred handle;
# the explicit-release block prints exactly one.
# ---------------------------------------------------------------------------
if emit j2_off "$work/j2" --ir=off; then
    n_transfer=$(main_releases "$work/j2_off/prog.c" "Vec_String_release(&v)")
    n_explicit=$(main_releases "$work/j2_off/prog.c" "Vec_String_release(&v)")
    # two transferred uses (eat, field) must not release; the explicit one does.
    if [ "$n_transfer" = "1" ]; then
        ok "J2 caller keeps one explicit release, none for the transfers"
    else
        bad "J2 C shape" "main prints $n_transfer Vec_String_release(&v), expected 1 (explicit only)"
    fi
else
    bad "J2 emit" "$(head -3 "$work/j2_off.emit" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# J3 C-shape: main prints no release for the escaped handle.
# ---------------------------------------------------------------------------
if emit j3_off "$work/j3" --ir=off; then
    n_esc=$(main_releases "$work/j3_off/prog.c" "Vec_String_release(&v)")
    if [ "$n_esc" = "0" ]; then
        ok "J3 escaped handle is not released"
    else
        bad "J3 C shape" "main prints $n_esc Vec_String_release(&v), expected 0"
    fi
else
    bad "J3 emit" "$(head -3 "$work/j3_off.emit" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# AST/LIR byte equality on the J1 program.
# ---------------------------------------------------------------------------
for mode in off on; do
    emit "j1_$mode" "$work/j1" "--ir=$mode" || bad "emit j1 $mode" \
        "$(head -3 "$work/j1_$mode.emit" | tr '\n' ' ')"
done
if diff -r -q "$work/j1_off" "$work/j1_on" >/dev/null 2>&1; then
    ok "J1 AST/LIR paths emit the same C"
else
    bad "J1 AST/LIR" "$(diff -r -q "$work/j1_off" "$work/j1_on" | head -2 | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# ASan/UBSan on the J1 program: releasing the handles must not free a buffer a
# view still reads.
# ---------------------------------------------------------------------------
if emit j1_san "$work/j1" --ir=off; then
    if "$cc" -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer \
            -I "$work/j1_san" "$work/j1_san"/*.c -o "$work/j1.san.bin" \
            >"$work/j1.san.cc" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 \
                "$work/j1.san.bin" >"$work/j1.san.out" 2>"$work/j1.san.err"; then
            if grep -Eq 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
                    "$work/j1.san.err"; then
                bad "J1 ASan/UBSan" "$(head -3 "$work/j1.san.err" | tr '\n' ' ')"
            elif cmp -s "$work/j1/prog.exp" "$work/j1.san.out"; then
                ok "J1 ASan/UBSan (no report)"
            else
                bad "J1 ASan output" "$(diff "$work/j1/prog.exp" "$work/j1.san.out" | head -4 | tr '\n' ' ')"
            fi
        else
            bad "J1 ASan run" "$(head -3 "$work/j1.san.err" | tr '\n' ' ')"
        fi
    elif grep -qi 'sanitizer' "$work/j1.san.cc"; then
        ok "J1 ASan/UBSan (skipped: the host compiler has no sanitizer runtime)"
    else
        bad "J1 ASan build" "$(head -3 "$work/j1.san.cc" | tr '\n' ' ')"
    fi
else
    bad "J1 ASan emit" "$(head -2 "$work/j1_san.emit" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# J4: the LANG-27 cascade suite is unchanged (field glue, negatives, runtime,
# ASan and leak checks). It takes the same compiler.
# ---------------------------------------------------------------------------
if ( cd "$root" && TMPDIR="$work" sh test/ast/p_lang27_cascade.sh "$CT" ) \
        >"$work/p27.out" 2>"$work/p27.err"; then
    ok "J4 LANG-27 cascade suite unchanged"
else
    bad "J4 LANG-27 cascade" "$(grep -m3 'FAIL' "$work/p27.out" "$work/p27.err" 2>/dev/null | tr '\n' ' ')"
fi

printf 'lang44_local_container: %d checks, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
