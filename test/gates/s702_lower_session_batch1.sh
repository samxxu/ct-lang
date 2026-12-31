#!/usr/bin/env bash
# s702_lower_session_batch1.sh - S7-02 LowerSession batch 1 (CleanupPlanner).
#
# SH-179 / type-cap: `lir/LowerSession` method face 160 > pin. Batch 1 moves the
# 21 CleanupPlanner-owned methods onto their own companion host so the face
# drops by 21 while the tables stay with the session.
#
# Usage: bash test/gates/s702_lower_session_batch1.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2

fail=0
bad() { fail=$((fail + 1)); echo "FAIL s702b1: $1" >&2; }
ok() { echo "ok   $1"; }

# 1) the companion unit exists and owns the cleanup methods.
COMP=selfhost/ct-ast/lir/CleanupPlanner.type.ct
if [ ! -f "$COMP" ]; then
    bad "the CleanupPlanner companion unit is missing ($COMP)"
else
    if grep -qE '^pub struct LwCleanupOps[[:space:]]*\{' "$COMP"; then
        ok "LwCleanupOps host is declared"
    else
        bad "LwCleanupOps host is not declared in $COMP"
    fi
    if grep -qE '^(impl|methods) LwCleanupOps[[:space:]]*\{' "$COMP"; then
        ok "LwCleanupOps carries an impl"
    else
        bad "LwCleanupOps has no impl in $COMP"
    fi
fi

# 2) none of the 21 methods stay on `impl LowerSession` in that unit.
#    Battle `s702-lowersession` ruling B: 11 stateful -> LwCleanupOps,
#    8 stateless -> CleanupPlanner statics, 2 trait -> impl for LwCleanupOps.
left=$(python3 - "$COMP" <<'PYEOF'
import re, sys
src = open(sys.argv[1], encoding='utf-8').read().split('\n')
names = {'lw_active','lw_add_cleanups_to_block','lw_add_cleanups_to_stmt','lw_add_tail_to_block',
         'lw_block_within','lw_break_id','lw_chain','lw_drop_base','lw_func_has_cleanup',
         'lw_loop_id','lw_materialise','lw_jump_cleanups','lw_push_break','lw_push_loop',
         'lw_return_cleanups','lw_sb_release_stmt','lw_sb_tail','lw_tail_cleanups',
         'lw_lir_mentions','lw_lir_returns','lw_active_for_return'}
inside = False
n = 0
for line in src:
    if re.match(r'^(?:methods |impl (?:LwCleanupRec for )?)LowerSession \{$', line):
        inside = True; continue
    if inside and line == '}':
        inside = False; continue
    if inside:
        m = re.match(r'^    (?:pub )?(?:static )?(?:int|void|const char \*)\s*\**\s*(\w+)\(', line)
        if m and m.group(1) in names: n += 1
print(n)
PYEOF
)
if [ "${left:-0}" = "0" ]; then
    ok "no CleanupPlanner method left on impl LowerSession"
else
    bad "$left CleanupPlanner method(s) still declared on impl LowerSession"
fi

# 2b) the 8 stateless helpers live as statics on the CleanupPlanner namespace.
st=$(grep -cE '^    pub static int (lw_(active|chain|drop_base|add_tail_to_block|break_id|loop_id|push_break|push_loop))\(' "$COMP" 2>/dev/null || true)
if [ "${st:-0}" = "8" ]; then ok "8 stateless helpers are CleanupPlanner statics"; else bad "$st/8 stateless helpers on CleanupPlanner"; fi

# 3) the capacity face moved: type-cap stays green and LowerSession <= 139.
if python3 tools/type_cap_report.py --check >/tmp/s702b-cap.out 2>&1; then
    ok "type-cap --check green"
else
    bad "type-cap --check is red: $(head -2 /tmp/s702b-cap.out | tr '\n' ' ')"
fi
line=$(python3 tools/type_cap_report.py --type LowerSession 2>&1)
n=$(printf '%s\n' "$line" | sed -nE 's/.*methods=([0-9]+).*/\1/p')
if [ -n "$n" ] && [ "$n" -le 139 ]; then
    ok "LowerSession methods $n <= 139"
else
    bad "LowerSession methods ${n:-?} > 139 ($line)"
fi

exit "$fail"
