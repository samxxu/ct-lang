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
want=$(python3 - "$tmp/in.ct" <<'PY'
import sys
data = open(sys.argv[1], 'rb').read().replace(b'\r\n', b'\n').replace(b'\r', b'\n')
lines = [line.rstrip(b' \t') for line in data.split(b'\n')]
while lines and lines[-1] == b'':
    lines.pop()
sys.stdout.buffer.write(b'\n'.join(lines) + b'\n')
PY
)
if python3 tools/ct_fmt.py "$tmp/in.ct" >"$tmp/got.ct" 2>"$tmp/err"; then
    ok "format command runs"
else
    bad "format command runs" "$(cat "$tmp/err" | head -3 | tr '\n' ' ')"
fi
if cmp -s "$tmp/got.ct" <(printf '%s' "$want"); then ok "canonical output"; else bad "canonical output"; fi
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

echo "lang69_fmt: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
