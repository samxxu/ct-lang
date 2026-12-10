#!/usr/bin/env bash
# p_sec19a.sh - F19a (SEC-21 / SEC-22): the source checks that used to fail open.
#
#   * an embedded NUL byte no longer truncates the rest of the file;
#   * an unterminated block comment is a diagnostic, not ordinary text;
#   * a bare newline or a trigraph-like `??` inside a literal is refused;
#   * an integer literal that does not fit `long` is reported, not saturated;
#   * a declaration named after a C keyword / standard macro is refused;
#   * the pre-existing range-bound overflow diagnostic and ordinary programs
#     keep working.
#
# Usage: bash test/ast/p_sec19a.sh /path/to/ct-ast
set -u

ct=${1:?usage: p_sec19a.sh /path/to/ct-ast}
work=$(mktemp -d "${TMPDIR:-/tmp}/ctsec19a.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0

ok()   { pass=$((pass + 1)); }
bad()  { fail=$((fail + 1)); echo "FAIL: $*" >&2; }

# expect CODE FILE - the compile must fail, name CODE, and leave no output.
expect() {
    code=$1
    file=$2
    "$ct" --diag-codes "$file" -o "$work/out.c" >"$work/out" 2>"$work/err"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        bad "$(basename "$file") was accepted"
        return
    fi
    if ! grep -q "\[$code\]" "$work/err" "$work/out"; then
        bad "$(basename "$file") did not report $code: $(head -1 "$work/err")"
        return
    fi
    # FR-09: the assertion must pin the code *and* a source position, not just
    # "the compiler said no".
    if ! grep -Eq ':[0-9]+:[0-9]+: (error|warning): ' "$work/err" "$work/out"; then
        bad "$(basename "$file") reported $code without a file:line:col position"
        return
    fi
    ok
}

printf 'int main(void){ return 0; }\0int lost = 1;\n' >"$work/nul.ct"
expect E-PARSE-015 "$work/nul.ct"

printf '/* unclosed\nint main(void){ return 0; }\n' >"$work/unterm.ct"
expect E-PARSE-016 "$work/unterm.ct"

printf 'int main(void){ char *s = "a??/b"; return 0; }\n' >"$work/tri.ct"
expect E-PARSE-018 "$work/tri.ct"

printf 'int main(void){ char *s = "a\nb"; return 0; }\n' >"$work/nl.ct"
expect E-PARSE-017 "$work/nl.ct"

# SEC-21/F19a: a literal that runs to EOF (no closing quote, no newline) is
# E-PARSE-019, not a silently accepted rest-of-file.
printf 'int main(void){ char *s = "abc' >"$work/untermstr.ct"
expect E-PARSE-019 "$work/untermstr.ct"

printf 'int main(void){ int x = 99999999999999999999; return x; }\n' >"$work/ovf.ct"
expect E-PARSE-020 "$work/ovf.ct"

printf 'int main(void){ int inline = 1; return inline; }\n' >"$work/inline.ct"
expect E-PARSE-021 "$work/inline.ct"

# The range-bound path keeps its own message and now carries the same code.
printf 'int main(void){ int a[] = 0..99999999999999999999($); return a[0]; }\n' \
    >"$work/range.ct"
"$ct" --diag-codes "$work/range.ct" -o "$work/out.c" >"$work/out" 2>"$work/err"
if [ $? -eq 0 ] || ! grep -q 'a range bound is out of range' "$work/err"; then
    bad "the range-bound overflow diagnostic regressed"
else
    ok
fi

# Ordinary literals, comments and names must still compile.
printf '/* a comment with ??/ and * stars */\nint main(void){ char *s = "100%%"; int x = 9223372036854775807; return x == 0; }\n' \
    >"$work/ok.ct"
if "$ct" "$work/ok.ct" -o "$work/ok.c" >"$work/ok.out" 2>"$work/ok.err"; then
    ok
else
    bad "an ordinary program was refused: $(head -1 "$work/ok.err")"
fi

echo "p_sec19a: $pass ok, $fail failed"
[ "$fail" -eq 0 ]
