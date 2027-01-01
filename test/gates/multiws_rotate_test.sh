#!/usr/bin/env bash
# MULTIWS-ROTATE (D-135): single-seat cross-domain rotation fixtures.
#   - ws-scope resolves domain from the task row (--task / DEV_LOOP_TASK_ID);
#   - dev-loop scheduling order (multi first, then W1..W7) + fixed-domain mode;
#   - role header injection per task domain;
#   - failure/pending yielding (skip to other ready tasks; all blocked -> stop).
set -euo pipefail
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"

# 1) ws-scope selftest (includes task-row domain resolution fixtures)
python3 "$root/tools/gates/ws_scope_check.py" --selftest

# 2) ws-scope domain = task-row domain, not DEV_LOOP_DOMAIN
tmp="$(mktemp -d "${TMPDIR:-/tmp}/multiws_rotate.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/docs/planning" "$tmp/selfhost/ct-ast/tir" "$tmp/selfhost/ct-ast/symbols"
cp "$root/docs/planning/workspace-map.tsv" "$tmp/docs/planning/workspace-map.tsv"
git -C "$tmp" init -q
printf 'T-W3\tissues/ci/multi-workspace-parallelism.md\tprobe\t-\t-\t0\tlow\tW3\n' \
    > "$tmp/docs/planning/dev-queue.tsv"
touch "$tmp/selfhost/ct-ast/tir/probe.ct"
git -C "$tmp" add -A
# task row says W3; a bogus DEV_LOOP_DOMAIN=W2 must not override the task row.
DEV_LOOP_DOMAIN=W2 python3 "$root/tools/gates/ws_scope_check.py" "$tmp" \
    --task T-W3 >/dev/null
touch "$tmp/selfhost/ct-ast/symbols/probe.ct"
git -C "$tmp" add -A
if DEV_LOOP_DOMAIN=W2 python3 "$root/tools/gates/ws_scope_check.py" "$tmp" \
    --task T-W3 >/dev/null 2>&1; then
    echo "FAIL: task-row domain W3 should reject symbols/ (W2)" >&2
    exit 1
fi
echo "multiws-rotate: task-row domain resolution OK"

# 3) dev-loop scheduler / role header / yielding selftest
# HALT in the fixture repo keeps an old dev-loop from entering its loop if
# --selftest is not implemented (red fixture must fail fast, not hang).
mkdir -p "$tmp/.temp"
: > "$tmp/.temp/dev-loop-HALTED"
out="$(DEV_LOOP_REPO="$tmp" bash "$root/tools/dev-loop.sh" --selftest)"
echo "$out" | grep -q "dev-loop selftest: OK"
echo "multiws-rotate: dev-loop selftest OK"
