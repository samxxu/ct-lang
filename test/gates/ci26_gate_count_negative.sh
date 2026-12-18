#!/bin/sh
# CI-26 / D-45 negative fixture: a spelled hard-gate count must be red.
#
# `selfhost/check-install.sh` once spelled a stale gate total while the chain
# had grown, turning ubuntu-gcc red for a reason no code change caused. check-docs.py now
# scans every tracked .sh/.py/.yml for a spelled count and demands it match the
# `run_gate` total. This fixture proves that check is not vacuous.
#
# Usage: sh test/gates/ci26_gate_count_negative.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/ci26gate.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL ci26/gate-count: $1" >&2; fail=1; }

gates=$(python3 - "$root" <<'PY'
import re, sys
script = open(sys.argv[1] + "/selfhost/check-all.sh").read()
print(len(re.findall(r'^\s*run_gate\s+"', script, re.M)))
PY
)
if [ -z "$gates" ] || [ "$gates" -le 0 ]; then
    bad "could not count run_gate calls"
    exit 1
fi

# Control: the real tree is green.
if python3 "$root/test/docs/check-docs.py" >"$work/real.log" 2>&1; then
    ok "the real tree's gate count is coherent ($gates hard gates)"
else
    bad "the real tree is already red: $(grep -m1 'hard gates' "$work/real.log")"
fi

# Injection: a script that spells a wrong number is caught by name.
wrong=$((gates + 1))
mkdir -p "$work/repo"
git -C "$root" archive HEAD | tar -x -C "$work/repo" || { bad "cannot archive HEAD"; exit 1; }
cp "$root/test/docs/check-docs.py" "$work/repo/test/docs/check-docs.py"
printf '#!/bin/sh\n# injected by ci26_gate_count_negative.sh\necho "%s hard gates"\n' "$wrong" \
    >"$work/repo/selfhost/ci26_probe.sh"
if python3 "$work/repo/test/docs/check-docs.py" >"$work/neg.log" 2>&1; then
    bad "a spelled count of $wrong was accepted"
elif grep -q 'ci26_probe.sh' "$work/neg.log"; then
    ok "a spelled count of $wrong is red and names the file"
else
    bad "red without naming the injected file" "$(tail -n 2 "$work/neg.log" | tr '\n' ' ')"
fi

if [ "$fail" -ne 0 ]; then
    echo "FAIL ci26/gate-count" >&2
    exit 1
fi
echo "OK ci26/gate-count (control green; a spelled count is red and named)"
