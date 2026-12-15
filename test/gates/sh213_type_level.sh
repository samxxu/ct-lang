#!/usr/bin/env bash
# sh213_type_level.sh - SH-213: `ck_type_text` is a sanctioned file-level helper.
#
# The SH-213 fix moved the recursive body of `ck_type_text` back to a file-level
# static (a method body cannot call itself under the bootstrapper) and the host
# method delegates. `type_level_check` counts that as one same-module free
# instance function on `grammar/ExprTypesHost`, which is exactly what the fix
# intends, so the ratchet must carry the row rather than report it as new debt.
#
# Usage: bash test/gates/sh213_type_level.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
bad() { fail=$((fail + 1)); echo "FAIL sh213tl: $1" >&2; }
ok()  { echo "ok   $1"; }

# 1) the pinned row exists and names the one helper.
row=$(awk -F'\t' '$1=="grammar" && $2=="ExprTypesHost" {print $0}' tools/gates/type-level-baseline.tsv)
if [ -n "$row" ]; then ok "type-level baseline pins ExprTypesHost"; else bad "type-level baseline has no ExprTypesHost row"; fi
n=$(printf '%s\n' "$row" | cut -f4)
if [ "${n:-x}" = "1" ]; then ok "ExprTypesHost free_instance pinned at 1"; else bad "ExprTypesHost free_instance pinned at '${n:-?}' (want 1)"; fi

# 2) the checker is green on the real tree.
if python3 tools/gates/type_level_check.py --root . >/tmp/sh213tl.out 2>&1; then
    ok "type_level_check green"
else
    bad "type_level_check red: $(head -1 /tmp/sh213tl.out)"
fi

# 3) the helper is still a file-level static delegating from the host method.
if grep -q 'static const char \*ck_type_text(struct ExprTypesHost' selfhost/ct-ast/grammar/ExprTypes.h.ct; then
    ok "ck_type_text is still a file-level static core"
else
    bad "ck_type_text is no longer a file-level static core"
fi

exit "$fail"
