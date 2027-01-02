#!/usr/bin/env bash
# sh180_amend_decision.sh - D-100: a pinned kind change needs a signed decision.
#
# `tools/type_cap_report.py --check` rejects a pinned kind change with no legal
# route to perform one, so a kind amend could only be done by hand-editing two
# TSVs (SH-180 / D-100). This fixture pins the missing route: `--amend
# --decision <id>` is the only sanctioned path, it must refuse without a
# resolvable decision, and the decision must name the exact kind pair.
#
# Usage: bash test/gates/sh180_amend_decision.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
bad() { fail=$((fail + 1)); echo "FAIL sh180a: $1" >&2; }
ok()  { echo "ok   $1"; }
TOOL="python3 tools/type_cap_report.py"
# CT-GOV-2: decisions are governance material; resolve the directory via env
# (default docs/decisions) and accept a governance-map pointer when migrated.
DEC_DIR="${CT_DECISIONS_DIR:-$root/docs/decisions}"
export CT_DECISIONS_DIR="$DEC_DIR"
decision="$DEC_DIR/D-100.md"
mapped() {
    [ -f "$root/docs/governance-map.tsv" ] && awk -F '\t' -v p="$1" \
        '$1 !~ /^#/ && $1 != "" { k=$1; sub(/\/$/, "", k); if (p == k || index(p, k "/") == 1) { found=1 } } END { exit !found }' \
        "$root/docs/governance-map.tsv"
}

# 1) the flag exists and refuses without a decision id
out=$($TOOL --amend 2>&1); rc=$?
if [ "$rc" -ne 0 ]; then ok "--amend without --decision is refused"; else bad "--amend without --decision exited 0"; fi
case "$out" in *decision*) ok "refusal names the missing --decision";; *) bad "refusal does not mention --decision: $out";; esac

# 2) a decision id that does not resolve is refused
out=$($TOOL --amend --decision D-9999 2>&1); rc=$?
if [ "$rc" -ne 0 ]; then ok "--amend with an unknown decision id is refused"; else bad "--amend --decision D-9999 exited 0"; fi

# 3) D-100 resolves and describes the PkgInstall row->session pair
if [ -f "$decision" ]; then
    ok "D-100 exists"
    for f in kind_before row kind_after session signer; do
        if grep -qi "$f" "$decision"; then ok "D-100 names $f"; else bad "D-100 does not name $f"; fi
    done
elif mapped docs/decisions/D-100.md; then
    ok "D-100 moved to ct-governance (governance-map pointer)"
else
    bad "$decision missing"
fi

# 4) the tool is still green on the real tree
if $TOOL --check >/tmp/sh180a.out 2>&1; then ok "type-cap --check green"; else bad "type-cap --check red: $(head -1 /tmp/sh180a.out)"; fi

exit "$fail"
