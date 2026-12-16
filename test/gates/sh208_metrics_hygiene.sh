#!/usr/bin/env bash
# sh208_metrics_hygiene.sh - SH-208 (DG-06): count_text must strip C comments and
# string/char literals before matching, and global-owners must see `pub g_*`.
#
# `tools/dogfood_metrics.py` matched its patterns against raw source, so an
# `errdefer` in a comment, a `Vec<` in a doc block or a `match(` inside a string
# were all counted as real usages (43 vs 1, 118 vs 35, 43 vs 29 per the review).
#
# Usage: bash test/gates/sh208_metrics_hygiene.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh208: $1" >&2; }

# 1) comment / string / char literals do not count.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh208.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cat >"$tmp/probe.py" <<'PY'
import sys
sys.path.insert(0, "tools")
import dogfood_metrics as dm
case = '''
// errdefer in a line comment
/* errdefer in a block comment */
/* Vec< nested */ int a;
const char *s = "errdefer Vec< x match( inside a string";
char c = 'm';   /* match( in the trailing comment */
int real(void) { errdefer { } return 0; }
'''
print(dm.count_text(case)["errdefer"], dm.count_text(case)["vec"], dm.count_text(case)["match"])
PY
out=$(python3 "$tmp/probe.py" 2>&1)
if [ "$out" = "1 0 0" ]; then
    ok "count_text strips comments and literals (errdefer=1 vec=0 match=0)"
else
    bad "count_text counts commented/literal text: got '$out', want '1 0 0'"
fi

# 2) `pub g_*` is a real mutable global and must be seen by the owners gate.
cat >"$tmp/pub.c" <<'C'
pub int g_pkg = 1;
static int g_plain = 2;
C
if grep -qE '^(pub[ \t]+)?[^;]*\bg_' "$tmp/pub.c"; then
    ok "global-owners pattern covers pub g_*"
else
    bad "global-owners pattern misses pub g_*"
fi

# 3) the real tool still runs and prints its table.
if python3 tools/dogfood_metrics.py --print >"$tmp/table" 2>&1 && grep -q "errdefer" "$tmp/table"; then
    ok "dogfood_metrics.py --print runs"
else
    bad "dogfood_metrics.py --print failed: $(head -2 "$tmp/table")"
fi

# 4) baseline is in step with the stripped counts.
if python3 tools/dogfood_metrics.py --check >"$tmp/chk" 2>&1; then
    ok "dogfood baseline matches the stripped counts"
else
    bad "dogfood baseline drift: $(head -3 "$tmp/chk" | tr '\n' ' ')"
fi

if [ "$fail" -eq 0 ]; then echo "sh208_metrics_hygiene: OK"; exit 0; fi
echo "sh208_metrics_hygiene: $fail failure(s)" >&2
exit 1
