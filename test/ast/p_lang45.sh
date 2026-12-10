#!/usr/bin/env bash
# p_lang45.sh - LANG-45 S1 (a): the aggregate-initializer fail-closed buckle.
#
# A method call inside a brace initializer used to stay source text and reach cc
# as C. A flat positional list on an automatic local now goes through the
# structured channel (S1b, test/ast/lang45_agginit_call.sh); every other form
# must be refused here with E-TYPE-002 instead of emitting the call verbatim.
# Forms without a method call keep their legacy behaviour; Vec element lists are
# unaffected.
#
# Usage: bash test/ast/p_lang45.sh /path/to/ct-ast
set -u

ct=${1:?usage: p_lang45.sh /path/to/ct-ast}
work=$(mktemp -d "${TMPDIR:-/tmp}/ctlang45.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*" >&2; }

expect_code() {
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
    # FR-09: code plus a source position.
    if ! grep -Eq ':[0-9]+:[0-9]+: (error|warning): ' "$work/err" "$work/out"; then
        bad "$(basename "$file") reported $code without a file:line:col position"
        return
    fi
    ok
}

cat >"$work/pair.ct" <<'EOF'
struct Pair { int a; int b; };
int make(int x) { return x + 1; }
int main(void) {
    Pair p = { make(1), 2 };
    return p.a + p.b;
}
EOF
if "$ct" "$work/pair.ct" -o "$work/pair.c" >"$work/o" 2>"$work/e"; then
    ok
else
    bad "a method-free brace list was refused: $(head -1 "$work/e")"
fi

# SEC-17 / F06: a handle cannot be forged at all.
cat >"$work/handle.ct" <<'EOF'
int main(void) {
    String s = { "x", 1 };
    return 0;
}
EOF
expect_code E-TYPE-001 "$work/handle.ct"

# LANG-45 S1a: the forms the structured channel (S1b) still refuses -- a
# receiver that is itself a call -- keep failing closed; designated and nested
# lists below do the same.
cat >"$work/pos.ct" <<'EOF'
struct Pair { String a; String b; };
int main(void) {
    String s = "x";
    Pair p = { s, s.to_string().to_string() };
    return 0;
}
EOF
expect_code E-TYPE-002 "$work/pos.ct"

cat >"$work/named.ct" <<'EOF'
struct Pair { String a; String b; };
int main(void) {
    Str s = "x";
    Pair p = { .a = s, .b = s.to_string() };
    return 0;
}
EOF
expect_code E-TYPE-002 "$work/named.ct"

cat >"$work/nest.ct" <<'EOF'
struct Pair { String a; String b; };
struct Third { Pair p; int n; };
int main(void) {
    Str s = "x";
    Third t = { { s, s.to_string() }, 1 };
    return 0;
}
EOF
expect_code E-TYPE-002 "$work/nest.ct"

# A Vec element list is the structured container path, not the legacy raw list.
cat >"$work/vec.ct" <<'EOF'
int main(void) {
    Str s = "x";
    Vec<String> v = { s.to_string(), "y".to_string() };
    int n = v.len();
    v.release();
    return n == 2 ? 0 : 1;
}
EOF
if "$ct" "$work/vec.ct" -o "$work/vec.c" >"$work/o" 2>"$work/e"; then
    ok
else
    bad "a Vec element list regressed: $(head -1 "$work/e")"
fi

echo "p_lang45: $pass ok, $fail failed"
[ "$fail" -eq 0 ]
