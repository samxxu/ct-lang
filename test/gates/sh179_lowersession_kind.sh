#!/usr/bin/env bash
# sh179_lowersession_kind.sh - SH-179: LowerSession is a session, not a row.
#
# `LowerSession` carries behaviour (86 methods after the four S7-02 batches) and
# seven fields, and it is used per compile through a companion host pair. The
# type label in `selfhost/types.tsv` and the type-cap baseline still said `row`,
# while docs/design/oo-type-spec.tsv:147-style record had ARCH sign
# `kind_before=row kind_after=session action=keep-instance` on 2026-12-12.
#
# Per D-100 / SH-180 the only sanctioned path for a pinned kind change is
# `tools/type_cap_report.py --amend --decision <id>`; this fixture pins the
# resulting labels and the unchanged method pin.
#
# Usage: bash test/gates/sh179_lowersession_kind.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
bad() { fail=$((fail + 1)); echo "FAIL sh179: $1" >&2; }
ok()  { echo "ok   $1"; }

kind=$(awk -F'\t' '$1=="lir" && $2=="LowerSession" {print $3}' selfhost/types.tsv)
if [ "$kind" = "session" ]; then ok "types.tsv labels LowerSession a session"; else bad "types.tsv labels LowerSession '$kind' (want session)"; fi

bkind=$(awk -F'\t' '$1=="lir" && $2=="LowerSession" {print $3}' tools/gates/type-cap-baseline.tsv)
if [ "$bkind" = "session" ]; then ok "baseline row labels LowerSession a session"; else bad "baseline row labels LowerSession '$bkind' (want session)"; fi

line=$(python3 tools/type_cap_report.py --type LowerSession 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 160 ]; then ok "LowerSession methods $v <= 160"; else bad "LowerSession methods ${v:-?} > 160 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/sh179-kind.out 2>&1; then ok "type-cap --check green"; else bad "type-cap --check red: $(head -2 /tmp/sh179-kind.out | tr '\n' ' ')"; fi

exit "$fail"
