#!/usr/bin/env bash
# S5-02: every file-scope g_* has exactly one owner in oo-global-owners.tsv.
set -u
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tab="$root/docs/design/oo-global-owners.tsv"
[ -f "$tab" ] || { echo "missing $tab" >&2; exit 1; }
actual=$(grep -rhoE '^static [^;]*\bg_[a-z][a-z0-9_]*' "$root/selfhost/ct-ast" --include='*.ct' | grep -oE 'g_[a-z][a-z0-9_]*$' | sort -u)
rows=$(tail -n +2 "$tab" | cut -f1 | sort -u)
[ "$actual" = "$rows" ] || { echo "owner table does not match the g_* set" >&2; diff <(echo "$actual") <(echo "$rows") | head; exit 1; }
bad=$(tail -n +2 "$tab" | awk -F'\t' 'NF<6 || $5=="" || $5=="ARCH-TBD"' )
[ -z "$bad" ] || { echo "rows without an owner:" >&2; echo "$bad" >&2; exit 1; }
echo "global owners: OK ($(echo "$rows" | wc -l | tr -d ' ') unique g_*)"
