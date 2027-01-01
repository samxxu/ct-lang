#!/usr/bin/env bash
# LANG-69 FMT-CT: `ct fmt` subcommand fixture (Ct formatter, D-76/D-77).
#
# Usage: bash test/ast/lang69_fmt_ct.sh <ct-ast-binary>
# Exit: 0 pass, 1 fail.
set -u
ct=${1:?usage: lang69_fmt_ct.sh <ct-ast-binary>}
case "$ct" in /*) ;; *) ct="$(pwd)/$ct" ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang69fmtct.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang69fmtct: %s%s\n' "$1" "${2:+: $2}" >&2; }

cat > "$tmp/in.ct" <<'EOF'


struct A{
int x;
int y;
}

int f(int a,int b){if(a){return b;}else{return a;}}

int g(void) {
    int i;
    for(i=0;i<3;i++){ // loop
        f( i , 1 );
    }
    switch (i) {
    case 1:
    i++;
    break;
    default:
    break;
    }
    match (i) {
        0 => { i++; }
        1 => 2,
    }
    int a = {1,
      2,
      3};
    int e = {};
    Vec < int > v;
    printf("%d { } //", i);
    return '}';
}
EOF
cat > "$tmp/want.ct" <<'EOF'
struct A {
    int x;
    int y;
}

int f(int a, int b)
{
    if (a) {
        return b;
    } else {
        return a;
    }
}

int g(void)
{
    int i;
    for (i=0; i<3; i++) { // loop
        f(i, 1);
    }
    switch (i) {
        case 1:
            i++;
            break;
        default:
            break;
    }
    match (i) {
        0 => {
            i++;
        }
        1 => 2,
    }
    int a = { 1,
        2,
        3
    };
    int e = {};
    Vec<int> v;
    printf("%d { } //", i);
    return '}';
}
EOF

if "$ct" fmt "$tmp/in.ct" > "$tmp/got.ct" 2> "$tmp/err"; then
    ok "ct fmt runs"
else
    bad "ct fmt runs" "$(head -3 "$tmp/err" | tr '\n' ' ')"
fi
if cmp -s "$tmp/got.ct" "$tmp/want.ct"; then
    ok "layout rules (indent/brace/spacing/switch/match/init)"
else
    bad "layout rules (indent/brace/spacing/switch/match/init)"
    diff -u "$tmp/want.ct" "$tmp/got.ct" | head -20 >&2
fi
"$ct" fmt "$tmp/got.ct" > "$tmp/got2.ct" 2>/dev/null
if cmp -s "$tmp/got.ct" "$tmp/got2.ct"; then ok "idempotent"; else bad "idempotent"; fi

# MVP layer: CRLF/CR, trailing blanks, EOF, whitespace-only -> empty.
printf 'struct A {  \r\n    int x;   \r\n}\r\n\r\n' > "$tmp/mvp.ct"
printf 'struct A {\n    int x;\n}\n' > "$tmp/mvp.want"
if "$ct" fmt "$tmp/mvp.ct" > "$tmp/mvp.got" 2>/dev/null && cmp -s "$tmp/mvp.got" "$tmp/mvp.want"; then
    ok "MVP layer (CRLF/trailing/EOF)"
else
    bad "MVP layer (CRLF/trailing/EOF)"
fi
printf ' \t\n\t \n' > "$tmp/ws.ct"
if "$ct" fmt "$tmp/ws.ct" > "$tmp/ws.got" 2>/dev/null && [ ! -s "$tmp/ws.got" ]; then
    ok "whitespace-only becomes empty"
else
    bad "whitespace-only becomes empty"
fi

# Comments, strings, chars and preprocessor continuation lines stay verbatim.
cat > "$tmp/keep.ct" <<'EOF'
#include <stdio.h>
#define M(a) do { \
  a++; \
} while (0)
// line { comment
/* block
   comment  */
int k(void)
{
    printf("%d { } //", 1);
    return '}';
}
EOF
"$ct" fmt "$tmp/keep.ct" > "$tmp/keep.got" 2>/dev/null
if cmp -s "$tmp/keep.ct" "$tmp/keep.got"; then
    ok "comments/strings/preprocessor preserved"
else
    bad "comments/strings/preprocessor preserved"
    diff -u "$tmp/keep.ct" "$tmp/keep.got" | head -20 >&2
fi

# --check/- -write modes and atomic input validation.
cp "$tmp/in.ct" "$tmp/chk.ct"
"$ct" fmt --check "$tmp/chk.ct" >/dev/null 2>&1
rc=$?
if [ "$rc" -eq 1 ] && cmp -s "$tmp/chk.ct" "$tmp/in.ct"; then
    ok "--check rejects unformatted input without writing"
else
    bad "--check rejects unformatted input without writing" "rc=$rc"
fi
"$ct" fmt --write "$tmp/chk.ct" >/dev/null 2>&1
rc=$?
if [ "$rc" -eq 0 ] && cmp -s "$tmp/chk.ct" "$tmp/want.ct"; then
    ok "--write rewrites in place"
else
    bad "--write rewrites in place" "rc=$rc"
fi
if "$ct" fmt --check "$tmp/chk.ct" >/dev/null 2>&1; then
    ok "--check accepts formatted input"
else
    bad "--check accepts formatted input"
fi
printf 'int ok;  \n' > "$tmp/atomic.ct"
"$ct" fmt --write "$tmp/atomic.ct" "$tmp/missing.ct" >"$tmp/o" 2>"$tmp/e"
rc=$?
if [ "$rc" -eq 2 ] && [ -s "$tmp/e" ] && ! grep -q 'Traceback' "$tmp/e" \
   && cmp -s "$tmp/atomic.ct" <(printf 'int ok;  \n'); then
    ok "--write validates all inputs before writing (rc=2, no partial write)"
else
    bad "--write validates all inputs before writing" "rc=$rc"
fi
"$ct" fmt --check "$tmp/missing.ct" >/dev/null 2>"$tmp/e"
rc=$?
if [ "$rc" -eq 2 ] && [ -s "$tmp/e" ]; then
    ok "missing input is an I/O error (rc=2)"
else
    bad "missing input is an I/O error" "rc=$rc"
fi
"$ct" fmt --write --check "$tmp/in.ct" >/dev/null 2>&1
rc=$?
if [ "$rc" -eq 2 ]; then ok "conflicting modes are rejected"; else bad "conflicting modes are rejected" "rc=$rc"; fi

# B3/L2: a multi-line brace initializer whose elements are brace initializers
# keeps one element per line (checker FMT-CT round 1 regression).
cat > "$tmp/nest.ct" <<'EOF'
struct Row { int a; int b; };
static const struct Row rows[] = {
    { 1, 2 },
    { 3, 4 }
};
EOF
cat > "$tmp/nest.want" <<'EOF'
struct Row {
    int a;
    int b;
};
static const struct Row rows[] = {
    { 1, 2 },
    { 3, 4 }
};
EOF
if "$ct" fmt "$tmp/nest.ct" > "$tmp/nest.got" 2>/dev/null && cmp -s "$tmp/nest.got" "$tmp/nest.want"; then
    ok "nested multi-line brace initializer keeps one element per line"
else
    bad "nested multi-line brace initializer keeps one element per line"
    diff -u "$tmp/nest.want" "$tmp/nest.got" | head -20 >&2
fi

# LANG-69 FMT-LOCK2: the M3/Wave0/LANG-74 new syntax surface -- methods blocks
# (plain and generic), `unsafe` functions/blocks, and Wave0 leading-dot
# `.Variant` shorthand (after `=`, `return`, comma and inside call arguments),
# plus field-designator spacing in brace initializers.
cat > "$tmp/newsyn.ct" <<'EOF'
struct Pair { int a; int b; };
struct Counter { int n; }
methods Counter {
pub unsafe static int make(int x){ return x + 1; }
}
methods<T> Box<T> {
static Box<T> make(T v){ Box<T> b; b.v = v; return b; }
}
unsafe int danger(int x){ return x + 1; }
int pick(E e, int k)
{
unsafe { int n = 1; k = k + n; }
unsafe { }
unsafe { unsafe { } }
E x = .A(1);
Pair p = { .a = 1, .b = 2 };
int y = pick(.B(), k);
Option<int> o = .Some(2);
int v = match (e) {
.A(n) => n,
1 | 2 => 3,
_ => 0,
};
return .A(v);
}
EOF
cat > "$tmp/newsyn.want" <<'EOF'
struct Pair {
    int a;
    int b;
};
struct Counter {
    int n;
}
methods Counter {
    pub unsafe static int make(int x)
    {
        return x + 1;
    }
}
methods<T> Box<T> {
    static Box<T> make(T v)
    {
        Box<T> b;
        b.v = v;
        return b;
    }
}
unsafe int danger(int x)
{
    return x + 1;
}
int pick(E e, int k)
{
    unsafe {
        int n = 1;
        k = k + n;
    }
    unsafe {}
    unsafe {
        unsafe {}
    }
    E x = .A(1);
    Pair p = { .a = 1, .b = 2 };
    int y = pick(.B(), k);
    Option<int> o = .Some(2);
    int v = match (e) {
        .A(n) => n,
        1 | 2 => 3,
        _ => 0,
    };
    return .A(v);
}
EOF
if "$ct" fmt "$tmp/newsyn.ct" > "$tmp/newsyn.got" 2>/dev/null && cmp -s "$tmp/newsyn.got" "$tmp/newsyn.want"; then
    ok "new syntax (methods/unsafe/Wave0 .Variant/designators) layout"
else
    bad "new syntax (methods/unsafe/Wave0 .Variant/designators) layout"
    diff -u "$tmp/newsyn.want" "$tmp/newsyn.got" | head -30 >&2
fi
"$ct" fmt "$tmp/newsyn.got" > "$tmp/newsyn.got2" 2>/dev/null
if cmp -s "$tmp/newsyn.got" "$tmp/newsyn.got2"; then
    ok "new syntax idempotent"
else
    bad "new syntax idempotent"
fi

# Semantics invariant: formatting changes no token, so the emitted C for the
# same path is byte-identical before and after --write.
cat > "$tmp/sem.ct" <<'EOF'
struct Pair { int a; int b; };
static int add(struct Pair p) { return p.a + p.b; }
int main(void) { struct Pair p = { 2, 3 }; printf("%d\n", add(p)); return 0; }
EOF
mkdir -p "$tmp/o1" "$tmp/o2"
"$ct" build --emit-c "$tmp/sem.ct" -o "$tmp/o1" >/dev/null 2>&1
"$ct" fmt --write "$tmp/sem.ct" >/dev/null 2>&1
"$ct" build --emit-c "$tmp/sem.ct" -o "$tmp/o2" >/dev/null 2>&1
if [ -s "$tmp/o1/sem.c" ] && [ -s "$tmp/o2/sem.c" ]; then
    grep -vE '^/\* .*:[0-9]+ \*/$' "$tmp/o1/sem.c" > "$tmp/s1.c"
    grep -vE '^/\* .*:[0-9]+ \*/$' "$tmp/o2/sem.c" > "$tmp/s2.c"
    if cmp -s "$tmp/s1.c" "$tmp/s2.c"; then
        ok "semantic invariant (emitted C identical modulo source-line markers)"
    else
        bad "semantic invariant (emitted C identical modulo source-line markers)"
    fi
else
    bad "semantic invariant (emitted C emitted before/after fmt)"
fi

echo "lang69_fmt_ct: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
