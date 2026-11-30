#!/usr/bin/env bash
# LANG-32 S1 / D-035 D1: R2 -- a string literal in *receiver* position falls
# back to a compile-time `Str` view, but only when no visible `char *` host
# offers the method. `char *` wins wherever D-036 binds one, so the NUL
# semantics of `CharStr` are never redefined.
#
# The claims this fixture pins (issue §5 S1, D-035 D1/D5/D6):
#   1. `ct compile` accepts `"hello".println()` (no `char *` host in the single
#      TU path) and the run writes the literal bytes;
#   2. `ct build` keeps `char *` first: `"a\0b".print()` writes **one** byte and
#      the product still calls `ct_str_emit_cstr(`; `"abc".len()` /
#      `"a\0b".len()` stay `ct_str_len` with NUL-terminated counts (1 for the
#      embedded NUL, not 3);
#   3. a plain `char *` variable is unchanged: `ct build` works through
#      `CharStr`, `ct compile` keeps the historical `no method ... 'char *'`;
#   4. the literal falls back to `Str` in `ct compile` too (`"abc".len()` is 3);
#   5. no `Str` method and no `char *` binding -> D035-5, not a generic miss;
#   6. freestanding: the layer is proven not loaded first, then a literal
#      receiver reports D035-6 (second line);
#   7. compile / build / check agree on exit code for the same source.
#
# Usage: bash test/ast/lang32_r2.sh <ct-ast>
set -u
CT=${1:?usage: lang32_r2.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang32r2.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang32r2: %s%s\n' "$1" "${2:+: $2}" >&2; }

# ct-ast resolves the built-in layer from the repository root, so every mode is
# driven from there (the fixture sources stay in $work).
compile() { # <src> <out.c> [extra flags...]
    src=$1; outc=$2; shift 2
    ( cd "$root" && "$CT" compile "$@" "$src" -o "$outc" )
}
build_emit() { # <src> <outdir>
    mkdir -p "$2"
    ( cd "$root" && "$CT" build --emit-c "$1" -o "$2" )
}
cc_run() { # <c-file> <bin> <out>; 0 when cc and the run both succeed
    "$cc" -Wall -Wextra -std=c99 -I "$(dirname "$1")" "$1" -o "$2" 2>"$2.cc" || return 1
    [ -s "$2.cc" ] && return 2
    "$2" >"$3" 2>"$3.err"
}
cc_mod_run() { # <moddir> <bin> <out>; build mode emits one .c per unit
    "$cc" -Wall -Wextra -std=c99 -I "$1" "$1"/*.c -o "$2" 2>"$2.cc" || return 1
    [ -s "$2.cc" ] && return 2
    "$2" >"$3" 2>"$3.err"
}

# ---------------------------------------------------------------------------
# 1. `ct compile`: the literal receiver falls back to `Str`
# ---------------------------------------------------------------------------
cat >"$work/hello.ct" <<'CT'
int main(void) {
    "hello".println();
    return 0;
}
CT
if ! compile "$work/hello.ct" "$work/hello.c" >"$work/hello.log" 2>&1; then
    bad "ct compile literal println" "$(head -2 "$work/hello.log")"
elif ! cc_run "$work/hello.c" "$work/hello.bin" "$work/hello.out"; then
    bad "compile product" "$(head -2 "$work/hello.bin.cc" 2>/dev/null)"
elif ! printf 'hello\n' | cmp -s - "$work/hello.out"; then
    bad "compile run output" "$(od -An -c "$work/hello.out" | head -2 | tr '\n' ' ')"
else
    ok "ct compile: literal println -> Str view (hello\\n)"
fi
# D1.4: the emitted view takes its length from `sizeof`, never `strlen`.
if [ -f "$work/hello.c" ]; then
    if grep -q 'strlen' "$work/hello.c"; then
        bad "emitted view" "the product calls strlen"
    elif grep -q 'Str_println(&((struct Str)' "$work/hello.c"; then
        ok "emitted view: Str_println(&((struct Str){ ... sizeof ... }))"
    else
        bad "emitted view" "no address-taken Str view next to Str_println"
    fi
fi

# `Str` methods that `char *` never had are reachable from the literal too.
cat >"$work/len.ct" <<'CT'
int main(void) {
    int n = "abc".len();
    printf("%d\n", n);
    return 0;
}
CT
if compile "$work/len.ct" "$work/len.c" >"$work/len.log" 2>&1 \
   && cc_run "$work/len.c" "$work/len.bin" "$work/len.out" \
   && printf '3\n' | cmp -s - "$work/len.out"; then
    ok "ct compile: \"abc\".len() -> 3 (Str.len, not a char* miss)"
else
    bad "ct compile Str-only method" "$(head -2 "$work/len.log" 2>/dev/null)$(od -An -c "$work/len.out" 2>/dev/null | head -1)"
fi

# ---------------------------------------------------------------------------
# 2./3. `ct build`: `char *` stays first (D-036 D4.1 regression)
# ---------------------------------------------------------------------------
cat >"$work/bytes.ct" <<'CT'
int main(void) {
    "a\0b".print();
    printf(" %d\n", "a\0b".len());
    return 0;
}
CT
rm -rf "$work/bytes.mod"
if ! build_emit "$work/bytes.ct" "$work/bytes.mod" >"$work/bytes.log" 2>&1; then
    bad "ct build (char* priority)" "$(head -2 "$work/bytes.log")"
else
    if grep -rq 'ct_str_emit_cstr(' "$work/bytes.mod"; then
        ok "build product keeps ct_str_emit_cstr( (char* candidate wins)"
    else
        bad "build product" "ct_str_emit_cstr( is gone: the literal no longer uses CharStr"
    fi
    if grep -rq 'ct_str_len(' "$work/bytes.mod"; then
        ok "build product keeps ct_str_len( for \"a\\0b\".len()"
    else
        bad "build product" "ct_str_len( is gone"
    fi
    if cc_mod_run "$work/bytes.mod" "$work/bytes.bin" "$work/bytes.out" \
       && printf 'a 1\n' | cmp -s - "$work/bytes.out"; then
        ok "build run: \"a\\0b\" is one byte and len is 1 (NUL semantics intact)"
    else
        bad "build run" "$(od -An -c "$work/bytes.out" 2>/dev/null | head -2 | tr '\n' ' ')"
    fi
fi

# A plain `char *` variable never converts to `Str`.
cat >"$work/cvar.ct" <<'CT'
int main(void) {
    char *p = "hello";
    p.println();
    return 0;
}
CT
if ! build_emit "$work/cvar.ct" "$work/cvar.mod" >"$work/cvar.log" 2>&1; then
    bad "ct build char* variable" "$(head -2 "$work/cvar.log")"
elif cc_mod_run "$work/cvar.mod" "$work/cvar.bin" "$work/cvar.out" \
     && printf 'hello\n' | cmp -s - "$work/cvar.out"; then
    ok "char* variable: unchanged in build mode (CharStr)"
else
    bad "char* variable build run" "$(od -An -c "$work/cvar.out" 2>/dev/null | head -1)"
fi
if compile "$work/cvar.ct" "$work/cvar.c" >"$work/cvar.clog" 2>&1; then
    bad "char* variable compile" "the variable was converted to Str"
elif grep -qF "no method 'println' for type 'char *'" "$work/cvar.clog"; then
    ok "char* variable: compile mode keeps the historical 'char *' miss"
else
    bad "char* variable compile text" "$(head -2 "$work/cvar.clog")"
fi

# ---------------------------------------------------------------------------
# 4. compile-mode `Str` semantics for an embedded NUL: LANG-35 makes the
#    receiver a C format string, so the NUL-terminated view stops at '\0' even
#    when no `char *` host exists (the pre-LANG-35 "write len bytes" rule is
#    superseded by S3's documented truncation).
# ---------------------------------------------------------------------------
cat >"$work/cnul.ct" <<'CT'
int main(void) {
    "a\0b".print();
    return 0;
}
CT
if compile "$work/cnul.ct" "$work/cnul.c" >"$work/cnul.log" 2>&1 \
   && cc_run "$work/cnul.c" "$work/cnul.bin" "$work/cnul.out" \
   && printf 'a' | cmp -s - "$work/cnul.out"; then
    ok "ct compile: no CharStr -> Str format view stops at NUL (a)"
else
    bad "ct compile embedded NUL" "$(od -An -c "$work/cnul.out" 2>/dev/null | head -2 | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# 5. `Str` present, no such method, no `char *` binding -> D035-5
# ---------------------------------------------------------------------------
cat >"$work/miss.ct" <<'CT'
int main(void) {
    "x".nope();
    return 0;
}
CT
if compile "$work/miss.ct" "$work/miss.c" >"$work/miss.log" 2>&1; then
    bad "D035-5" "a literal receiver with no host method compiled"
elif grep -qF "no method 'nope' on a string literal: not a 'Str' method and no visible 'char *' binding; bind the literal to 'char *' or 'Str' first" "$work/miss.log"; then
    ok "D035-5: no Str method and no char* binding names the bind-first fix"
else
    bad "D035-5 text" "$(head -2 "$work/miss.log")"
fi

# ---------------------------------------------------------------------------
# 6. freestanding: layer not loaded, then D035-6
# ---------------------------------------------------------------------------
cat >"$work/fsprobe.ct" <<'CT'
int main(void) {
    Str s = "x";
    s.println();
    return 0;
}
CT
if compile "$work/fsprobe.ct" "$work/fsprobe.c" --freestanding >"$work/fsprobe.log" 2>&1; then
    bad "freestanding layer probe" "the built-in Str impl resolved under --freestanding"
elif grep -qF "no method 'println' for type 'Str'" "$work/fsprobe.log"; then
    ok "freestanding: the built-in layer is not loaded (probed before D035-6)"
else
    bad "freestanding layer probe text" "$(head -2 "$work/fsprobe.log")"
fi
cat >"$work/fslit.ct" <<'CT'
int main(void) {
    "x".println();
    return 0;
}
CT
if compile "$work/fslit.ct" "$work/fslit.c" --freestanding >"$work/fslit.log" 2>&1; then
    bad "D035-6 freestanding" "a literal receiver compiled under --freestanding"
elif grep -qF "a string literal receiver needs the built-in 'Str' view; it is not available in a freestanding build" "$work/fslit.log"; then
    ok "D035-6 (second line): freestanding literal receiver names the missing view"
    # REV F8: the second line points at the literal's `"` (2:5), like D035-5,
    # instead of falling back to column 1.
    if grep -qF "$work/fslit.ct:2:5: error: a string literal receiver" "$work/fslit.log"; then
        ok "D035-6 position: the literal's quote column"
    else
        bad "D035-6 position" "$(head -1 "$work/fslit.log")"
    fi
else
    bad "D035-6 text" "$(head -2 "$work/fslit.log")"
fi

# ---------------------------------------------------------------------------
# 7. compile / build / check agree on exit code (D5)
# ---------------------------------------------------------------------------
cre=0; bre=0; kre=0
compile "$work/hello.ct" "$work/hello2.c" >/dev/null 2>&1 || cre=$?
build_emit "$work/hello.ct" "$work/hello2.mod" >/dev/null 2>&1 || bre=$?
( cd "$root" && "$CT" check "$work/hello.ct" ) >/dev/null 2>&1 || kre=$?
if [ "$cre" -eq 0 ] && [ "$bre" -eq 0 ] && [ "$kre" -eq 0 ]; then
    ok "compile / build / check: the same literal receiver is accepted in all three"
else
    bad "mode agreement" "compile=$cre build=$bre check=$kre"
fi

# ---------------------------------------------------------------------------
# 8. REV F1: redundant grouping parentheses and comments around the receiver
#    are expression facts (the parser strips both), so compile / build /
#    check must agree; the template receiver must not fake a freestanding miss
# ---------------------------------------------------------------------------
modes_agree() { # <tag> <src> <expected build-run output>
    tag=$1; src=$2; want=$3; cre=0; bre=0; kre=0
    compile "$src" "$work/$tag.c" >"$work/$tag.c.log" 2>&1 || cre=$?
    build_emit "$src" "$work/$tag.mod" >"$work/$tag.b.log" 2>&1 || bre=$?
    ( cd "$root" && "$CT" check "$src" ) >"$work/$tag.k.log" 2>&1 || kre=$?
    if [ "$cre" -eq 0 ] && [ "$bre" -eq 0 ] && [ "$kre" -eq 0 ]; then
        # REV F9: a green `--emit-c` is not a build. Compile the emitted build
        # module with cc and run it too; an undeclared `ct_str_emit_raw` (the
        # missing core/shim dependency) then turns red here instead of hiding
        # behind an exit-0 emit.
        if ! cc_mod_run "$work/$tag.mod" "$work/$tag.mbin" "$work/$tag.mout"; then
            bad "F1 $tag build module cc" "$(head -3 "$work/$tag.mbin.cc" 2>/dev/null | tr '\n' ' ')"
            return 1
        fi
        if [ -n "$want" ] && ! printf '%s\n' "$want" | cmp -s - "$work/$tag.mout"; then
            bad "F1 $tag build module run" "$(od -An -c "$work/$tag.mout" 2>/dev/null | head -2 | tr '\n' ' ')"
            return 1
        fi
        ok "F1 $tag: compile / build / check accept, and the build module cc+runs"
        return 0
    fi
    bad "F1 $tag mode agreement" "compile=$cre build=$bre check=$kre $(head -1 "$work/$tag.c.log" 2>/dev/null)"
    return 1
}
cat >"$work/paren.ct" <<'CT'
int main(void) {
    ("b").println();
    return 0;
}
CT
if modes_agree paren "$work/paren.ct" "b"; then
    if grep -q 'Str_println(&((struct Str){ (char \*)"b"' "$work/paren.c" \
       && cc_run "$work/paren.c" "$work/paren.bin" "$work/paren.out" \
       && printf 'b\n' | cmp -s - "$work/paren.out"; then
        ok "F1 paren: the parenthesised literal materialises the Str view and runs"
    else
        bad "F1 paren emit/run" "$(grep -n 'println' "$work/paren.c" | tail -2 | tr '\n' ' ')"
    fi
fi
cat >"$work/paren_t.ct" <<'CT'
int main(void) {
    int n = 1;
    String s = ("x {n}").format();
    s.println_to(ct_str_stdout());
    s.release();
    return 0;
}
CT
if modes_agree paren_t "$work/paren_t.ct" "x 1"; then
    if grep -q "not available in a freestanding build" "$work/paren_t.c.log"; then
        bad "F1 paren format" "a non-freestanding program reported the freestanding miss"
    elif grep -q 'ct_str_alloc("x "' "$work/paren_t.c" \
         && grep -q 'ct_str_append_int(' "$work/paren_t.c" \
         && cc_run "$work/paren_t.c" "$work/paren_t.bin" "$work/paren_t.out" \
         && printf 'x 1\n' | cmp -s - "$work/paren_t.out"; then
        ok "F1 paren format: expands and runs (no false freestanding diagnostic)"
    else
        bad "F1 paren format emit/run" "$(head -2 "$work/paren_t.c.log" | tr '\n' ' ')"
    fi
fi
cat >"$work/t_cmt.ct" <<'CT'
int main(void) {
    "a"./* c */println();
    return 0;
}
CT
if modes_agree t_cmt "$work/t_cmt.ct" "a"; then
    if grep -q 'Str_println(&((struct Str){ (char \*)"a"' "$work/t_cmt.c" \
       && cc_run "$work/t_cmt.c" "$work/t_cmt.bin" "$work/t_cmt.out" \
       && printf 'a\n' | cmp -s - "$work/t_cmt.out"; then
        ok "F1 comment: a comment before the method name loads the receiver host and runs"
    else
        bad "F1 comment emit/run" "$(grep -n 'println' "$work/t_cmt.c" | tail -2 | tr '\n' ' ')"
    fi
fi

[ "$fail" -eq 0 ] && echo "lang32_r2: OK ($pass checks)"
exit "$fail"
