#!/bin/sh
# SH-230: dogfood_metrics carries five ADT/match quality signals in `--print`.
#
# The claim (D-78 / SH-230 acceptance A1-A3):
#   * A1: the five signals (synthetic_match_cast, tag_elseif_chains,
#         tag_define_copies, payload_adt_enums, payload_match_arms) are in the
#         `--print` table, with the ">=3 branches" wording for the elseif chains;
#   * A2: they are decoupled from the SH-194 libc ratchet (their own columns, not
#         folded into `switch`/`snprintf`);
#   * A3: they are pinned (down-only for the three C-style signals, up-only for
#         the two ADT signals) and a planted regression turns `--check` red.
#
# Usage: sh test/gates/sh230_adt_signals.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

cd "$root" || exit 1
fail=0
bad() { fail=$((fail + 1)); echo "FAIL sh230: $1" >&2; }

hdr=$(python3 tools/dogfood_metrics.py --print 2>/dev/null | head -1)
for sig in synthetic_match_cast tag_elseif_chains tag_define_copies payload_adt_enums payload_match_arms; do
    printf '%s\n' "$hdr" | grep -qF "$sig" || bad "signal '$sig' missing from --print"
done

row=$(python3 tools/dogfood_metrics.py --print 2>/dev/null | awk '$1 == "lir" || $1 == "diag" { print; exit }')
[ -n "$row" ] || bad "no per-domain row in --print"

# A2: the SH-194 libc ratchet columns stay as they were (no signal folded in).
bash tools/check.sh libc-ratchet >/dev/null 2>&1 || bad "libc ratchet regressed"

# A3: the pins live in their own file and the negative injection turns red.
[ -f tools/gates/dogfood-adt-baseline.json ] || bad "missing tools/gates/dogfood-adt-baseline.json"
python3 tools/dogfood_metrics.py --selftest >/dev/null 2>&1 || bad "dogfood_metrics selftest fails"
python3 tools/gates/dogfood_adt_check.py --selftest >/dev/null 2>&1 || bad "the ADT signal gate selftest fails"
python3 tools/gates/dogfood_adt_check.py "$root" >/dev/null 2>&1 || bad "the ADT signal gate is red on the tree"

if [ "$fail" -eq 0 ]; then echo "sh230_adt_signals: OK"; exit 0; fi
echo "sh230_adt_signals: $fail failure(s)" >&2
exit 1
