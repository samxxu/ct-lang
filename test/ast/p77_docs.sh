#!/usr/bin/env sh
# PH-77-S0 (post-pin): the consumption contract is written down -- the official
# identity is `ct/std` with `publisher = ct`, but this build has no built-in pin
# table and never resolves a name: the docs must say an explicit source is
# required and the AGENTS package table must point at the same store layout.
#
# Usage: sh test/ast/p77_docs.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
guide="$root/docs/package-guide.md"
agents="$root/AGENTS.md"
# CT-GOV-2: decisions are governance material (env override + pointer table).
dec_dir="${CT_DECISIONS_DIR:-$root/docs/decisions}"
decision="$dec_dir/D-010.md"
fail=0

ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p77/docs: $1" >&2; fail=1; }
mapped() {
    [ -f "$root/docs/governance-map.tsv" ] && awk -F '\t' -v p="$1" \
        '$1 !~ /^#/ && $1 != "" { k=$1; sub(/\/$/, "", k); if (p == k || index(p, k "/") == 1) { found=1 } } END { exit !found }' \
        "$root/docs/governance-map.tsv"
}

for f in "$guide" "$agents"; do
    [ -f "$f" ] || { echo "FAIL p77/docs: missing $f" >&2; exit 1; }
done

if grep -Fq 'publisher = ct' "$guide" \
   && grep -Fq '没有内置官方 pin 表' "$guide"; then
    ok "package-guide documents the official identity and the removed pin table"
else
    bad "package-guide identity / pin removal"
fi

if grep -Fq '裸名' "$guide" && grep -Fq '硬错' "$guide" \
   && grep -Fq '必须显式索引' "$guide"; then
    ok "package-guide states the three name shapes"
else
    bad "package-guide name shapes"
fi

if grep -Fq 'ct get --index <file> ct/std@0.20.0' "$guide"; then
    ok "package-guide names the explicit-index std command"
else
    bad "package-guide explicit std command"
fi

if grep -Fq '$CT_HOME/pkg/ct/std/<version>/' "$agents" \
   && grep -Fq '不内置官方 pin 表' "$agents" \
   && grep -Fq '显式索引' "$agents" && grep -Fq 'ct/std' "$agents"; then
    ok "AGENTS package table uses ct/std and forbids name-only resolution"
else
    bad "AGENTS package table"
fi

dec_ok=0
if [ -f "$decision" ]; then
    grep -Fq 'publisher = ct' "$decision" && dec_ok=1
elif mapped docs/decisions/D-010.md; then
    dec_ok=1
    ok "D-010 moved to ct-governance (governance-map pointer)"
fi
if [ "$dec_ok" -eq 1 ] && grep -Fq 'D-010' "$guide"; then
    ok "D-010 is linked from the guide"
else
    bad "D-010 link"
fi

if grep -Fq '只查内置 pin 表' "$guide" \
   || grep -Fq '裸名仅在索引唯一时可用' "$guide"; then
    bad "package-guide still documents a removed name-resolution rule"
fi

[ "$fail" -eq 0 ] || exit 1
echo "OK p77/docs (official identity, no pin table, explicit-source contract)"
