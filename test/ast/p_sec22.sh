#!/usr/bin/env bash
# p_sec22.sh - SEC-22/F19a (v1.2, plan B): generated-C name robustness.
#
#   * every declaration-name introduction point rejects the six GNU spellings
#     (`__attribute__`, `__asm__`, ...) with E-PARSE-021;
#   * the wider reserved family (`__*` / `_[A-Z]*`) warns W-NAME-002;
#   * two source names that land on one C name are E-PARSE-022, in one unit and
#     across units of one `ct build` (before `cc` is called);
#   * the frozen naming contract stays: `namespace` first keeps `a_b_c` +
#     `a_b_a_b_c`, and two units may each carry a `static helper`.
#
# Usage: bash test/ast/p_sec22.sh /path/to/ct-ast
set -u

ct=${1:?usage: p_sec22.sh /path/to/ct-ast}
work=$(mktemp -d "${TMPDIR:-/tmp}/ctsec22.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0

ok()   { pass=$((pass + 1)); }
bad()  { fail=$((fail + 1)); echo "FAIL: $*" >&2; }

# expect_hard CODE FILE - the compile must fail, name CODE, and leave no output.
expect_hard() {
    code=$1
    file=$2
    rm -f "$work/out.c"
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
    # FR-09: pin the source position as well as the code.
    if ! grep -Eq ':[0-9]+:[0-9]+: (error|warning): ' "$work/err" "$work/out"; then
        bad "$(basename "$file") reported $code without a file:line:col position"
        return
    fi
    if [ -e "$work/out.c" ]; then
        bad "$(basename "$file") reported $code but still wrote an artefact"
        return
    fi
    ok
}

# expect_warn CODE FILE - a warning carries CODE (compile mode exits 0).
expect_warn() {
    code=$1
    file=$2
    "$ct" --diag-codes "$file" -o "$work/out.c" >"$work/out" 2>"$work/err"
    if ! grep -q "\[$code\]" "$work/err" "$work/out"; then
        bad "$(basename "$file") did not report $code: $(head -1 "$work/err")"
        return
    fi
    ok
}

# expect_ok FILE - an ordinary program must still compile.
expect_ok() {
    file=$1
    if "$ct" "$file" -o "$work/ok.c" >"$work/ok.out" 2>"$work/ok.err"; then
        ok
    else
        bad "$(basename "$file") was refused: $(head -1 "$work/ok.err")"
    fi
}

# 1. Two source names, one C name, in one unit (root first, then the namespace).
cat >"$work/same_unit.ct" <<'EOF'
int a_b_c(void) { return 1; }
namespace a::b;
pub int c(void) { return 2; }
EOF
expect_hard E-PARSE-022 "$work/same_unit.ct"

# 2. Frozen contract: namespace first emits `a_b_c` + `a_b_a_b_c`, no clash.
cat >"$work/ns_first.ct" <<'EOF'
namespace a::b;
pub int c(void) { return 2; }
int a_b_c(void) { return 1; }
EOF
expect_ok "$work/ns_first.ct"

# 3. Cross-unit: the same two names in one `ct build` must fail before `cc`.
mkdir -p "$work/ns/a/b"
cat >"$work/ns/a/b/b2_ns.ct" <<'EOF'
namespace a::b;
pub int c(void) { return 7; }
EOF
cat >"$work/ns/b2_root.ct" <<'EOF'
int a_b_c(void) { return 1; }
int main(void) { return a_b_c() - 1; }
EOF
(
    cd "$work/ns" &&
    "$ct" build a/b/b2_ns.ct b2_root.ct --ns-root . --diag-codes -o "$work/ns/x.exe"
) >"$work/ns.out" 2>"$work/ns.err"
rc=$?
if [ "$rc" -eq 0 ]; then
    bad "the cross-unit C-name clash was accepted"
elif ! grep -q "\[E-PARSE-022\]" "$work/ns.err" "$work/ns.out"; then
    bad "the cross-unit clash did not report E-PARSE-022: $(head -1 "$work/ns.err")"
elif grep -q "'cc'" "$work/ns.out" "$work/ns.err"; then
    bad "the cross-unit clash reached cc instead of failing in the compiler"
else
    ok
fi

# 4. Two units may each carry a `static helper`.
mkdir -p "$work/two"
cat >"$work/two/a.ct" <<'EOF'
static int helper(void) { return 1; }
int main(void) { return helper() - 1; }
EOF
cat >"$work/two/b.ct" <<'EOF'
static int helper(void) { return 2; }
pub int other(void) { return helper(); }
EOF
(
    cd "$work/two" &&
    "$ct" build a.ct b.ct -o "$work/two.exe"
) >"$work/two.out" 2>"$work/two.err"
if [ $? -eq 0 ] && "$work/two.exe"; then
    ok
else
    bad "two static helpers in two units were refused: $(head -1 "$work/two.err")"
fi

# 5. The six GNU spellings are hard errors at every introduction point.
printf 'int __attribute__ = 1;\n' >"$work/gnu_global.ct"
expect_hard E-PARSE-021 "$work/gnu_global.ct"

printf 'int f(int __asm__) { return __asm__; }\n' >"$work/gnu_param.ct"
expect_hard E-PARSE-021 "$work/gnu_param.ct"

printf 'struct S { int __typeof__; };\n' >"$work/gnu_field.ct"
expect_hard E-PARSE-021 "$work/gnu_field.ct"

printf 'struct __restrict { int x; };\n' >"$work/gnu_tag.ct"
expect_hard E-PARSE-021 "$work/gnu_tag.ct"

printf 'typedef int __volatile__;\n' >"$work/gnu_typedef.ct"
expect_hard E-PARSE-021 "$work/gnu_typedef.ct"

printf 'int main(void) { int __inline__ = 1; return __inline__; }\n' >"$work/gnu_local.ct"
expect_hard E-PARSE-021 "$work/gnu_local.ct"

# 6. `b2_id_inline` keeps its keyword rejection.
printf 'int main(void) { int inline = 1; return inline; }\n' >"$work/inline.ct"
expect_hard E-PARSE-021 "$work/inline.ct"

# 7. The wider reserved family warns; ordinary code is untouched.
printf 'int __foo = 1;\nint _Bar = 2;\n' >"$work/reserved.ct"
expect_warn W-NAME-002 "$work/reserved.ct"
# FR-09: compile-mode text keeps the legacy position spelling (`file:line:`);
# `ct check` upgrades the finding and carries a column, so the code+pos
# assertion uses that channel rather than changing the frozen default text.
"$ct" check --diag-codes "$work/reserved.ct" >"$work/reserved.check.out" 2>"$work/reserved.check.err"
if [ $? -eq 0 ]; then
    bad "reserved.ct: ct check accepted a reserved name"
elif ! grep -Fq "[W-NAME-002]" "$work/reserved.check.err"; then
    bad "reserved.ct: ct check did not report W-NAME-002"
elif ! grep -Eq ':[0-9]+:[0-9]+: error: ' "$work/reserved.check.err"; then
    bad "reserved.ct: ct check reported W-NAME-002 without a file:line:col position"
else
    ok
fi

# 8. A tag and an unrelated ordinary name still coexist.
cat >"$work/tag_ok.ct" <<'EOF'
struct T { int x; };
int U(void) { return 1; }
EOF
expect_ok "$work/tag_ok.ct"

echo "p_sec22: $pass ok, $fail failed"
[ "$fail" -eq 0 ]
