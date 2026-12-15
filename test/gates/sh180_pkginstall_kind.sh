#!/usr/bin/env bash
# sh180_pkginstall_kind.sh - SH-180: PkgInstall is a session-shaped host, not a row.
#
# `PkgInstall` carries 10 fields and 15 instance methods across three trait
# impls; `Pkg.h.ct` builds three per-command stack instances. The type label in
# `selfhost/types.tsv` and the type-cap baseline said `row`, which SH-180's
# audit corrected to `session`. A `row` label lets a behaviour type escape the
# per-method cap, so the label has to agree with the shape (D-048 §5 / D-050).
#
# Usage: bash test/gates/sh180_pkginstall_kind.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
bad() { fail=$((fail + 1)); echo "FAIL sh180: $1" >&2; }
ok()  { echo "ok   $1"; }

kind=$(awk -F'\t' '$1=="pkg" && $2=="PkgInstall" {print $3}' selfhost/types.tsv)
if [ "$kind" = "session" ]; then ok "types.tsv labels PkgInstall a session"; else bad "types.tsv labels PkgInstall '$kind' (want session)"; fi

bkind=$(awk -F'\t' '$1=="pkg" && $2=="PkgInstall" {print $3}' tools/gates/type-cap-baseline.tsv)
if [ "$bkind" = "session" ]; then ok "baseline row labels PkgInstall a session"; else bad "baseline row labels PkgInstall '$bkind' (want session)"; fi

line=$(python3 tools/type_cap_report.py --type PkgInstall 2>&1)
v=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$v" ] && [ "$v" -le 15 ]; then ok "PkgInstall methods $v <= 15"; else bad "PkgInstall methods ${v:-?} > 15 ($line)"; fi
if python3 tools/type_cap_report.py --check >/tmp/sh180-cap.out 2>&1; then ok "type-cap --check green"; else bad "type-cap --check red: $(head -2 /tmp/sh180-cap.out | tr '\n' ' ')"; fi

exit "$fail"
