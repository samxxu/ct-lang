#!/usr/bin/env bash
# LANG-64: `--line` must anchor every emitted user function on its `.ct` line,
# so a cc diagnostic or debugger frame maps back with zero drift.
set -u
CT=${1:?usage: lang64_line_mapping.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang64.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang64: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

cat >"$work/p.ct" <<'CT'
int twice(int n)
{
    int a;
    a = n * 2;
    return a;
}
int third(int n)
{
    return n / 3;
}
int main(void)
{
    int v;
    v = twice(21) + third(9);
    return v > 0 ? 0 : 1;
}
CT
if ! "$CT" --line "$work/p.ct" -o "$work/p.c" >"$work/log" 2>&1; then
    bad "the --line product builds" "$(head -n 2 "$work/log" | tr '\n' ' ')"
    echo "lang64: $pass passed, $fail failed"; exit 1
fi
ok "the --line product builds"

# Drift per function: the `#line N` immediately above a definition must equal
# the `.ct` line where that function is declared.
drift_bad=$(python3 - "$work/p.ct" "$work/p.c" <<'PY'
import re, sys
src = open(sys.argv[1]).read().splitlines()
want = {}
for i, line in enumerate(src, 1):
    m = re.match(r"\s*int (\w+)\(void\)|\s*int (\w+)\(int", line)
    if m:
        want[(m.group(1) or m.group(2))] = i
out = open(sys.argv[2]).read().splitlines()
bad = []
cur = None
for line in out:
    m = re.match(r'#line (\d+) "', line)
    if m:
        cur = int(m.group(1)); continue
    m = re.search(r"\b(ct_)?(\w+)\(.*\)\s*\{\s*$", line)
    if m and not line.lstrip().startswith(("#", "static void", "if", "for", "while")):
        name = m.group(2)
        if name in want:
            if cur is None or cur != want[name]:
                bad.append("%s: want %d got %s" % (name, want[name], cur))
            cur = None
print("; ".join(bad))
PY
)
if [ -z "$drift_bad" ]; then
    ok "every function entry is anchored on its .ct line"
else
    bad "every function entry is anchored on its .ct line" "$drift_bad"
fi

# The default run (no flag) also anchors, because `line_mode` starts at 1; the
# per-function anchors follow exactly the same switch as the LIR block anchors.
if "$CT" "$work/p.ct" -o "$work/def.c" >"$work/log2" 2>&1; then
    if grep -q '#line 11 "' "$work/def.c"; then
        ok "the default run anchors function entries too"
    else
        bad "the default run anchors function entries too" "no main anchor"
    fi
else
    bad "the default product builds" "$(head -n 2 "$work/log2" | tr '\n' ' ')"
fi

echo "lang64: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
