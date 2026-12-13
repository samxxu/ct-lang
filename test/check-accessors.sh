#!/usr/bin/env bash
# S5-01: every pointer-returning accessor candidate is classified and hosted.
set -u
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tab="$root/docs/design/oo-accessors.tsv"
[ -f "$tab" ] || { echo "missing $tab" >&2; exit 1; }
rows=$(tail -n +2 "$tab")
[ -n "$rows" ] || { echo "empty accessor table" >&2; exit 1; }
bad=$(echo "$rows" | awk -F'\t' 'NF<6 || $2=="" || $2=="?" || ($4!="view" && $4!="behavior")')
[ -z "$bad" ] || { echo "invalid rows:" >&2; echo "$bad" >&2; exit 1; }
echo "accessors: OK ($(echo "$rows" | wc -l | tr -d ' ') rows; $(echo "$rows" | awk -F'\t' '{print $4}' | sort | uniq -c | tr '\n' ' '))"
