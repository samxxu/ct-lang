#!/bin/sh
# SH-193 root-fix fixture: prove g1 is wired into check-all and that the wired
# check is not vacuous. Group 1 greps the wiring (static); group 2 injects an
# untagged free function into a scratch mirror and demands g1's free_fn checker
# turns red on it, then a tagged control that stays green.
# Usage: sh test/gates/sh193_g1_negative.sh <repo-root>
set -u
root=${1:?usage: sh193_g1_negative.sh <repo-root>}
fail=0
ok(){ echo "ok   $1"; }
bad(){ echo "FAIL $1"; fail=$((fail+1)); }

# 1. wiring: check-all must invoke the g1 runner
if grep -q 'check.sh g1' "$root/selfhost/check-all.sh"; then
    ok "check-all wires g1 into the hard chain"
else
    bad "check-all does not call tools/check.sh g1"
fi

# 2. live negative on a scratch mirror (never touches the working tree)
mirror=$(mktemp -d "${TMPDIR:-/tmp}/sh193neg.XXXXXX") || { bad "mktemp"; exit 1; }
mkdir -p "$mirror/selfhost" "$mirror/tools"
cp -R "$root/selfhost/ct-ast" "$mirror/selfhost/" && cp "$root/selfhost/types.tsv" "$mirror/selfhost/" \
    && mkdir -p "$mirror/tools/gates" && cp "$root/tools/gates/free_fn_check.py" "$root/tools/gates/ct-free-baseline.tsv" "$root/tools/p85_inventory.py" "$mirror/tools/gates/" 2>/dev/null \
    || { bad "mirror"; rm -rf "$mirror"; exit 1; }
printf '\nstatic int sh193_neg_probe(int a)\n{\n    return a + 1;\n}\n' >> "$mirror/selfhost/ct-ast/tir/TGraph.h.ct"
if ( cd "$mirror" && python3 tools/gates/free_fn_check.py --root . 2>&1 | grep -q 'sh193_neg_probe' ); then
    ok "untagged free function is flagged by name"
else
    bad "injection not flagged (wired check is vacuous)"
fi
# tagged control: same function with a valid ct-free tag must clear
sed -i '' 's/^static int sh193_neg_probe(/\/* ct-free: pure -- sh193 tagged control fixture *\/* static int sh193_neg_probe(/' "$mirror/selfhost/ct-ast/tir/TGraph.h.ct"
if ( cd "$mirror" && python3 tools/gates/free_fn_check.py --root . 2>&1 | grep -q 'sh193_neg_probe' ); then
    bad "tagged control still red (tag plumbing broken)"
else
    ok "tagged control clears (tag plumbing works)"
fi
rm -rf "$mirror"
[ "$fail" = 0 ] && echo "sh193_g1_negative: OK" || { echo "sh193_g1_negative: $fail failed"; exit 1; }
