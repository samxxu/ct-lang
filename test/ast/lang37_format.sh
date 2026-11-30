#!/usr/bin/env bash
# LANG-37: `.format()` is the only template entry; print/println are pass-through.
#
# Claims (LANG-37 §2 S0/S1/S3, J1–J5):
#   1. a literal `.format()` returns a `String` over the whitelisted placeholders
#      (`{{` / `}}`, field paths, Str/String/char*/int/long/bool);
#   2. `print` / `println` no longer parse braces: `"a {x}".println()` prints
#      `a {x}`, and `"{\"a\":1}".println()` is not a malformed template;
#   3. `Str` / `String` `print_to(out)` / `println_to(out)` write raw bytes;
#   4. malformed placeholders on `.format()` report the frozen D035-4 texts, and
#      `.format()` on a variable is `no method`.
#
# Usage: bash test/ast/lang37_format.sh <ct-ast>
set -u
CT=${1:?usage: lang37_format.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang37.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang37: %s%s\n' "$1" "${2:+: $2}" >&2; }

cat >"$work/f.ct" <<'CT'
struct U { int age; String name; }
void show(String s) {
    s.println_to(ct_str_stdout());
}
int main(void) {
    char *who = "Ct";
    int n = 3;
    long big = 7000000000L;
    _Bool yes = 1;
    struct U u;
    u.name = "ann".to_string();
    u.age = 30;
    String a = "hi {who}, {u.name} is {u.age}, n={n}".format();
    show(a);
    a.release();
    String b = "{{b}} {big} {yes}".format();
    show(b);
    b.release();
    String c = "p=100% {n}".format();
    c.print_to(ct_str_stdout());
    c.release();
    "cs".print_to(ct_str_stdout());
    "csn".println_to(ct_str_stdout());
    "|".println();
    "a {n}".println();
    "{\"a\":1}".println();
    u.name.release();
    return 0;
}
CT
if ! ( cd "$root" && "$CT" build "$work/f.ct" -o "$work/f.bin" ) >"$work/f.log" 2>&1; then
    bad "format build" "$(head -3 "$work/f.log" | tr '\n' ' ')"
elif ! "$work/f.bin" >"$work/f.out" 2>"$work/f.err"; then
    bad "format run" "$(head -2 "$work/f.err" | tr '\n' ' ')"
else
    cat >"$work/f.expected" <<'OUT'
hi Ct, ann is 30, n=3
{b} 7000000000 true
p=100% 3cscsn
|
a {n}
{"a":1}
OUT
    if cmp -s "$work/f.out" "$work/f.expected"; then
        ok "format whitelist / escapes / print_to / print pass-through"
    else
        bad "format bytes" "$(diff "$work/f.expected" "$work/f.out" | head -6 | tr '\n' ' ')"
    fi
fi

neg() { # <tag> <src> <text>
    tag=$1; src=$2; want=$3
    if ( cd "$root" && "$CT" build "$src" -o "$work/n.bin" ) >"$work/n.log" 2>&1; then
        bad "$tag" "accepted"
    elif grep -qF "$want" "$work/n.log"; then
        ok "$tag"
    else
        bad "$tag text" "$(head -2 "$work/n.log" | tr '\n' ' ')"
    fi
}
cat >"$work/n1.ct" <<'CT'
int main(void) {
    String s = "{}".format();
    s.release();
    return 0;
}
CT
neg "D035-4 empty" "$work/n1.ct" "malformed template placeholder: empty placeholder '{}'"
cat >"$work/n2.ct" <<'CT'
int main(void) {
    String s = "x {".format();
    s.release();
    return 0;
}
CT
neg "D035-4 unclosed" "$work/n2.ct" "malformed template placeholder: unclosed placeholder"
cat >"$work/n3.ct" <<'CT'
int main(void) {
    Str s = "x";
    String t = s.format();
    t.release();
    return 0;
}
CT
neg "format on a variable" "$work/n3.ct" "no method 'format' for type 'struct Str'"

[ "$fail" -eq 0 ] && echo "lang37_format: OK ($pass checks)"
exit "$fail"
