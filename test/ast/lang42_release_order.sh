#!/usr/bin/env bash
# LANG-42 (D34-8 档2): a "returns a borrowed view" function releases its local
# owners on the return edge -- after the `__ct_sretN` write and before the
# `return` -- on every exit, in both the AST and the LIR path.
#
# Claims (LANG-42 §3 J1/J4 + the SH-106 probe extension):
#   1. J1 ordering -- in the emitted C of `param_of` / `name_of`, the owner
#      `release` line comes after the `__ct_sretN = ...` line and before the
#      `return __ct_sretN;` line; no `release` of that owner is printed after
#      the return (the old placement was unreachable dead code);
#   2. the view itself is usable in the caller (the local owners are not the
#      view's owner: a by-value parameter keeps the caller's reference, and a
#      field/global owner outlives the frame), so the program runs clean;
#   3. J1 both paths -- `--ir=on` and `--ir=off` emit the same C byte for byte;
#   4. ASan/UBSan -- the run reports nothing (a wrong release order would be a
#      use-after-free of the view).
#
# Usage: bash test/ast/lang42_release_order.sh <ct-ast>
set -u
CT=${1:?usage: lang42_release_order.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang42.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang42: %s%s\n' "$1" "${2:+: $2}" >&2; }

mkdir -p "$work/prog"
cat >"$work/prog/prog.ct" <<'CT'
struct P { String name; }

/* A local owner that the returned view does not borrow: its release must run
   before the return, after the `__ct_sretN` write. */
Str name_of(struct P *p)
{
    String scratch = "x".to_string();
    return p->name.as_str();
}

/* A by-value parameter is the view's owner. The callee's retained reference
   must be released before the return; the caller's reference keeps the view
   alive. This is the shape that used to print the release after the return. */
Str param_of(String s)
{
    String scratch = "y".to_string();
    return s.as_str();
}

/* A second exit: the early return releases the owners declared so far. */
Str early(struct P *p, int c)
{
    String a = "a".to_string();
    if (c) {
        return p->name.as_str();
    }
    String b = "b".to_string();
    return p->name.as_str();
}

int main(void)
{
    struct P p;
    Str v;
    Str w;
    p.name = "hello".to_string();
    v = name_of(&p);
    w = param_of("world");
    printf("%c %c\n", v.byte_at(0), w.byte_at(0));
    v = early(&p, 1);
    printf("%c\n", v.byte_at(0));
    v = early(&p, 0);
    printf("%c\n", v.byte_at(0));
    p.name.release();
    return 0;
}
CT
cat >"$work/prog.exp" <<'OUT'
h w
h
h
OUT

emit() { # <tag> <mode>
    local tag=$1 mode=$2
    rm -rf "$work/$tag"
    mkdir -p "$work/$tag"
    ( cd "$root" && "$CT" build "$mode" --emit-c --no-line "$work/prog/prog.ct" \
        -o "$work/$tag" ) >"$work/$tag.emit" 2>&1
}

# order <tag> <func> <owner>...: assert every release of these owners sits
# between the `__ct_sretN = ...` write and the `return __ct_sretN;` line, and
# that each owner is released exactly once inside the function body.
order() {
    local tag=$1 fn=$2
    shift 2
    python3 - "$work/$tag/prog.c" "$fn" "$@" <<'PY'
import re, sys
path, fn = sys.argv[1], sys.argv[2]
owners = sys.argv[3:]
lines = open(path, encoding="utf-8").read().splitlines()
start = None
for i, line in enumerate(lines):
    if re.match(r"^[A-Za-z_].*\b" + re.escape(fn) + r"\s*\(", line) and "{" in line:
        start = i
        break
if start is None:
    sys.exit("no definition for " + fn)
end = None
for i in range(start + 1, len(lines)):
    if lines[i] == "}":
        end = i
        break
if end is None:
    sys.exit("no closing brace for " + fn)
body = lines[start:end + 1]
sret = None
ret = None
for i, line in enumerate(body):
    if sret is None and "__ct_retval" in line and "=" in line and "release" not in line:
        sret = i
    if ret is None and re.match(r"\s*return __ct_retval", line):
        ret = i
if sret is None or ret is None:
    sys.exit("no return-temp materialisation/return in " + fn)
for owner in owners:
    rel = [i for i, line in enumerate(body)
           if "ct_String_release(&" + owner + ")" in line]
    if len(rel) != 1:
        sys.exit("%s: expected one release, found %d" % (owner, len(rel)))
    if not (sret < rel[0] < ret):
        sys.exit("%s: release at %d, sret at %d, return at %d"
                 % (owner, rel[0], sret, ret))
PY
    local st=$?
    if [ "$st" -eq 0 ]; then
        ok "J1 $tag $fn (release after the sret write, before the return)"
    else
        bad "J1 $tag $fn" "ordering assertion failed (see stderr)"
    fi
}

for mode in off on; do
    tag="emit_$mode"
    if emit "$tag" "--ir=$mode"; then
        order "$tag" ct_name_of scratch
        order "$tag" ct_param_of scratch s
    else
        bad "emit $mode" "$(head -3 "$work/$tag.emit" | tr '\n' ' ')"
    fi
done

if diff -r -q "$work/emit_off" "$work/emit_on" >/dev/null 2>&1; then
    ok "J1 AST/LIR paths emit the same C"
else
    bad "J1 AST/LIR" "$(diff -r -q "$work/emit_off" "$work/emit_on" | head -2 | tr '\n' ' ')"
fi

# ---- run the program (the views stay valid) ------------------------------
rm -rf .ctbuild
if ( cd "$root" && "$CT" build "$work/prog/prog.ct" -o "$work/prog.bin" ) \
        >"$work/prog.build" 2>&1; then
    if "$work/prog.bin" >"$work/prog.out" 2>"$work/prog.err"; then
        if cmp -s "$work/prog.exp" "$work/prog.out"; then
            ok "run (views usable, owners released)"
        else
            bad "run output" "$(diff "$work/prog.exp" "$work/prog.out" | head -6 | tr '\n' ' ')"
        fi
    else
        bad "run" "$(head -2 "$work/prog.err" | tr '\n' ' ')"
    fi
else
    bad "build" "$(head -3 "$work/prog.build" | tr '\n' ' ')"
fi

# ---- ASan/UBSan on the same program --------------------------------------
rm -rf "$work/progsan"
mkdir -p "$work/progsan"
if ( cd "$root" && "$CT" build --ir=off --emit-c --no-line "$work/prog/prog.ct" \
        -o "$work/progsan" ) >"$work/progsan.emit" 2>&1; then
    if "$cc" -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer \
            -I "$work/progsan" "$work/progsan"/*.c -o "$work/progsan.bin" \
            >"$work/progsan.cc" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 \
                "$work/progsan.bin" >"$work/progsan.out" 2>"$work/progsan.err"; then
            if grep -Eq 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
                    "$work/progsan.err"; then
                bad "ASan/UBSan" "$(head -3 "$work/progsan.err" | tr '\n' ' ')"
            elif cmp -s "$work/prog.exp" "$work/progsan.out"; then
                ok "ASan/UBSan (no report)"
            else
                bad "ASan output" "$(diff "$work/prog.exp" "$work/progsan.out" | head -4 | tr '\n' ' ')"
            fi
        else
            bad "ASan run" "$(head -3 "$work/progsan.err" | tr '\n' ' ')"
        fi
    elif grep -qi 'sanitizer' "$work/progsan.cc"; then
        ok "ASan/UBSan (skipped: the host compiler has no sanitizer runtime)"
    else
        bad "ASan build" "$(head -3 "$work/progsan.cc" | tr '\n' ' ')"
    fi
else
    bad "ASan emit" "$(head -2 "$work/progsan.emit" | tr '\n' ' ')"
fi

printf 'lang42_release_order: %d checks, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
