#!/usr/bin/env bash
# LANG-69 `ct fmt` MVP (tools-only) red/green fixture.
# Usage: bash test/ast/lang69_fmt.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang69fmt.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang69fmt: %s%s\n' "$1" "${2:+: $2}" >&2; }

python3 - "$tmp/in.ct" <<'PY'
import sys
open(sys.argv[1], 'wb').write(
    b'struct A {  \r\n    int x;   \r\n}\r\n\r\n\r\n'
    b'/* keep  a  */  \r\nint f(void) { return 0; }\r\n')
PY
python3 - "$tmp/in.ct" "$tmp/want" <<'PY'
import sys
data = open(sys.argv[1], 'rb').read().replace(b'\r\n', b'\n').replace(b'\r', b'\n')
lines = [line.rstrip(b' \t') for line in data.split(b'\n')]
while lines and lines[-1] == b'':
    lines.pop()
open(sys.argv[2], 'wb').write(b'\n'.join(lines) + b'\n')
PY

if python3 tools/ct_fmt.py "$tmp/in.ct" >"$tmp/got.ct" 2>"$tmp/err"; then
    ok "format command runs"
else
    bad "format command runs" "$(cat "$tmp/err" | head -3 | tr '\n' ' ')"
fi
if cmp -s "$tmp/got.ct" "$tmp/want"; then ok "canonical output"; else bad "canonical output"; fi
if python3 tools/ct_fmt.py --check "$tmp/in.ct" >/dev/null 2>&1; then
    bad "--check rejects unformatted input"
else
    ok "--check rejects unformatted input"
fi
python3 tools/ct_fmt.py --write "$tmp/in.ct" >/dev/null 2>&1 || true
cp "$tmp/in.ct" "$tmp/once.ct"
python3 tools/ct_fmt.py --write "$tmp/in.ct" >/dev/null 2>&1 || true
if cmp -s "$tmp/in.ct" "$tmp/once.ct"; then ok "idempotent"; else bad "idempotent"; fi
if python3 tools/ct_fmt.py --check "$tmp/in.ct" >/dev/null 2>&1; then ok "--check accepts formatted input"; else bad "--check accepts formatted input"; fi

# FMT-MVP (2026-12-31): pin the frozen MVP-layer edge cases and the rule doc.
python3 - "$tmp/empty.ct" "$tmp/ws.ct" "$tmp/cr.ct" "$tmp/keep.ct" <<'PY'
import sys
open(sys.argv[1], 'wb').write(b'')
open(sys.argv[2], 'wb').write(b' \t\n\t \n')
open(sys.argv[3], 'wb').write(b'int a;\rint b;\r')
open(sys.argv[4], 'wb').write(b'    int x;\t \n"a  b"  \n/* c  */\n')
PY
check_bytes() {
    name=$1; infile=$2; want=$3
    if python3 tools/ct_fmt.py "$infile" >"$tmp/o" 2>"$tmp/e" && cmp -s "$tmp/o" "$want"; then
        ok "$name"
    else
        bad "$name"
    fi
}
printf '' > "$tmp/want_empty"
printf '' > "$tmp/want_ws"
printf 'int a;\nint b;\n' > "$tmp/want_cr"
printf '    int x;\n"a  b"\n/* c  */\n' > "$tmp/want_keep"
check_bytes "empty file stays empty" "$tmp/empty.ct" "$tmp/want_empty"
check_bytes "whitespace-only file becomes empty" "$tmp/ws.ct" "$tmp/want_ws"
check_bytes "CR-only endings become LF" "$tmp/cr.ct" "$tmp/want_cr"
check_bytes "indentation/comment/literal kept" "$tmp/keep.ct" "$tmp/want_keep"

cp "$tmp/in.ct" "$tmp/keep_in.ct" 2>/dev/null || true
printf 'int ok;  \n' > "$tmp/keep_in.ct"
python3 tools/ct_fmt.py --check "$tmp/keep_in.ct" >/dev/null 2>&1
if cmp -s "$tmp/keep_in.ct" <(printf 'int ok;  \n'); then ok "--check does not modify input"; else bad "--check does not modify input"; fi

printf 'int ok;  \n' > "$tmp/atomic.ct"
python3 tools/ct_fmt.py --write "$tmp/atomic.ct" "$tmp/missing.ct" >"$tmp/o" 2>"$tmp/e"
rc=$?
if [ "$rc" -eq 2 ] && ! grep -q 'Traceback' "$tmp/e" && [ -s "$tmp/e" ] && cmp -s "$tmp/atomic.ct" <(printf 'int ok;  \n'); then
    ok "--write validates all inputs before writing (rc=2, no partial write)"
else
    bad "--write validates all inputs before writing" "rc=$rc $(head -2 "$tmp/e" | tr '\n' ' ')"
fi
python3 tools/ct_fmt.py --check "$tmp/missing.ct" >/dev/null 2>"$tmp/e"
rc=$?
if [ "$rc" -eq 2 ] && ! grep -q 'Traceback' "$tmp/e"; then
    ok "missing input is an IO error (rc=2, no traceback)"
else
    bad "missing input is an IO error" "rc=$rc $(head -2 "$tmp/e" | tr '\n' ' ')"
fi

rules="docs/planning/ct-fmt-mvp-rules.md"
if [ -f "$rules" ]; then ok "fmt MVP rule doc exists"; else bad "fmt MVP rule doc exists ($rules missing)"; fi
for marker in "MVP 层" "缩进" "断行" "括号" "幂等" "语义不变"; do
    if [ -f "$rules" ] && grep -q "$marker" "$rules"; then
        ok "rule doc covers: $marker"
    else
        bad "rule doc covers: $marker"
    fi
done

echo "lang69_fmt: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
