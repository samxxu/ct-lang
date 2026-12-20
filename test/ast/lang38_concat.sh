#!/usr/bin/env bash
# LANG-38: `Str.concat(Str) -> String`, and the three `str_` free functions gone.
#
# Claims (LANG-38 §2 S1/S2/S3, J1–J3):
#   1. `Str.concat` / `String.concat` join two byte ranges into one new owning
#      `String`: one malloc, refs = 1, empty / `\0` / length semantics identical
#      to the retired `str_concat`;
#   2. no compatibility alias: `str_concat` / `str_dup` / `str_dup_len` have zero
#      word-boundary hits in `*.ct` / `*.h` / `*.sh` tracked sources;
#   3. the two emit points write `ct_str_alloc(` into generated C (the LANG-36
#      fixtures still pass unchanged).
#
# Usage: bash test/ast/lang38_concat.sh <ct-ast>
set -u
CT=${1:?usage: lang38_concat.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang38.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang38: %s%s\n' "$1" "${2:+: $2}" >&2; }

cat >"$work/c.ct" <<'CT'
int main(void) {
    Str a = "ab";
    Str b = "cd";
    String c = a.concat(b);
    c.println();
    printf("len=%d refs=%d\n", c.len(), c.refs());
    c.release();
    String n = ct_str_alloc("a\0b", 3);
    Str nv = n.as_str();
    String m = nv.concat("X".as_str());
    printf("nul=%d bytes=%d,%d,%d,%d\n", m.len(), m.byte_at(0), m.byte_at(1),
           m.byte_at(2), m.byte_at(3));
    m.release();
    n.release();
    String s = "xy".to_string();
    String t = s.concat("z".as_str());
    t.println();
    t.release();
    s.release();
    String e = "".to_string();
    String ea = e.concat("q".as_str());
    ea.println();
    ea.release();
    e.release();
    return 0;
}
CT
if ! ( cd "$root" && "$CT" build "$work/c.ct" -o "$work/c.bin" ) >"$work/c.log" 2>&1; then
    bad "concat build" "$(head -3 "$work/c.log" | tr '\n' ' ')"
elif ! "$work/c.bin" >"$work/c.out" 2>"$work/c.err"; then
    bad "concat run" "$(head -2 "$work/c.err" | tr '\n' ' ')"
else
    cat >"$work/c.expected" <<'OUT'
abcd
len=4 refs=1
nul=4 bytes=97,0,98,88
xyz
q
OUT
    if cmp -s "$work/c.out" "$work/c.expected"; then
        ok "Str.concat / String.concat: bytes, empty, embedded NUL, refs = 1"
    else
        bad "concat bytes" "$(diff "$work/c.expected" "$work/c.out" | head -4 | tr '\n' ' ')"
    fi
fi

# J1: zero word-boundary residues (pointer to the acceptance greps).
residue=0
for pat in "*.ct" "*.h"; do
    if ( cd "$root" && grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' \
            --include="$pat" lib selfhost test examples docs/snippets ) >"$work/res.$pat" 2>&1; then
        residue=1
        bad "residue $pat" "$(head -2 "$work/res.$pat" | tr '\n' ' ')"
    fi
done
if ( cd "$root" && grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' \
        --include='*.sh' test ) >"$work/res.sh" 2>&1; then
    residue=1
    bad "residue *.sh" "$(head -2 "$work/res.sh" | tr '\n' ' ')"
fi
[ "$residue" -eq 0 ] && ok "zero word-boundary residues in *.ct / *.h / *.sh"

# J2: the two emit points now write `ct_str_alloc(`.
if ( cd "$root" && grep -q 'const char \*lit = "ct_str_alloc("' \
        selfhost/ct-ast/lir/LowerTypes.type.ct ) \
   && ( cd "$root" && grep -qE 'fputs\("ct_str_alloc\(", [A-Za-z_][A-Za-z0-9_]*->env\.out\);' \
        selfhost/ct-ast/emit/EmitWriters.h.ct ); then
    ok "two emit points write ct_str_alloc("
else
    bad "emit points" "LowerTypes.type.ct / EmitWriters.h.ct still name the retired function"
fi

[ "$fail" -eq 0 ] && echo "lang38_concat: OK ($pass checks)"
exit "$fail"
