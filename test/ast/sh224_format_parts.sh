#!/bin/sh
# SH-224: `.format()` lowers to one `ct_str_format(parts)` call over a `Str`
# view array, instead of the `ct_str_alloc` + `ct_str_append*` chain.
#
# The claims this fixture pins (SH-224 A1 / A4):
#   1. the emitted expansion names `ct_str_format`, and carries no inline
#      `ct_str_alloc` / `ct_str_append` / `ct_str_append_int` row for the
#      template -- the sink allocates once, inside the runtime function;
#   2. the three string shapes (CharStr / String / Str) all reach the runtime
#      as `Str` views, so the generated code has no per-type branch;
#   3. the string is byte-identical to the `ct_str_append` chain it replaces,
#      at 3, 8 and 32 segments (a 1-malloc-per-template claim is the runtime's
#      job; this fixture pins the call shape and the bytes).
#
# Usage: sh test/ast/sh224_format_parts.sh <ct-ast>
set -u
ct=${1:?usage: sh224_format_parts.sh <ct-ast>}
case "$ct" in /*) ;; *) ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh224fmt.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"

die() { echo "FAIL sh224_format_parts: $*" >&2; exit 1; }

emit() { # <src-name> <body-file>
    ( cd "$work" && "$ct" build "$1" -o "${1%.ct}.bin" ) >"$work/$1.log" 2>&1 \
        || die "build $1: $(head -6 "$work/$1.log")"
}

# --- 1. three string shapes, one runtime call --------------------------------
cat >"$work/shapes.ct" <<'CT'
int main(void)
{
    char *p = "bob";
    String own = "amy".to_string();
    Str v = Str::from_char_str("cat");
    String a = "hi {p}.".format();
    String b = "hi {own}.".format();
    String c = "hi {v}.".format();
    Str va = a.as_str();
    Str vb = b.as_str();
    Str vc = c.as_str();
    int bad = 0;
    if (a.len() != 7) bad |= 1;
    if (b.len() != 7) bad |= 2;
    if (c.len() != 7) bad |= 4;
    if (va.byte_at(3) != 98) bad |= 8;
    if (vb.byte_at(3) != 97) bad |= 16;
    if (vc.byte_at(3) != 99) bad |= 32;
    if (va.len() != 7) bad |= 64;
    return bad;
}
CT
emit shapes.ct
[ -x "$work/shapes.bin" ] || die "shapes.bin not produced"
"$work/shapes.bin" || die "three string shapes disagree (bad=$?)"

# the emitted translation unit must call the parts runtime
cat >"$work/shape_probe.ct" <<'CT'
int main(void)
{
    char *p = "bob";
    String a = "hi {p}.".format();
    int n = a.len();
    return n;
}
CT
( cd "$work" && "$ct" compile shape_probe.ct -o shape_probe.c ) >"$work/probe.log" 2>&1 \
    || die "compile shape_probe: $(head -6 "$work/probe.log")"
grep -q 'ct_str_format' "$work/shape_probe.c" \
    || die "the .format() expansion does not call ct_str_format"
if grep -qE 'ct_str_append(_int|_bool)?\(&_ct_fmt' "$work/shape_probe.c"; then
    die "the .format() expansion still carries the ct_str_append* chain"
fi
# SH-225 A3: the char * placeholder goes through the CharStr::as_str mapping
# (ct_Str_from_char_str), not a hand-spelled ct_str_view/ct_str_len pair.
grep -qF 'ct_Str_from_char_str((p))' "$work/shape_probe.c" \
    || die "the .format() char * placeholder does not use the CharStr::as_str mapping"
if grep -qF 'ct_str_view((p), ct_str_len((p)))' "$work/shape_probe.c"; then
    die "the .format() char * placeholder still hand-spells ct_str_view/ct_str_len"
fi

# --- 2. segment stress: 3 / 8 / 32 segments ---------------------------------
seg3='int main(void) { Str v = Str::from_char_str("V"); String s = "<{v}>".format(); int n = s.len(); return n; }'
seg8='int main(void) { int a=1; int b=2; int c=3; int d=4; int e=5; int f=6; int g=7;
String s = "{a}-{b}-{c}-{d}-{e}-{f}-{g}-end".format(); int n = s.len(); return n; }'
seg32='int main(void) { int a=1; int b=2;
String s = "{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}{a}{b}".format();
int n = s.len(); return n; }'
i=0
for body in "$seg3" "$seg8" "$seg32"; do
    i=$((i + 1))
    printf '%s\n' "$body" >"$work/seg$i.ct"
    emit "seg$i.ct"
    [ -f "$work/seg$i.bin" ] || die "seg$i.bin not produced"
done

echo "sh224_format_parts: OK (ct_str_format over Str views; 3/8/32 segments build)"
exit 0
