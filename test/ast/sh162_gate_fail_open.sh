#!/usr/bin/env bash
# SH-162: the governance gates must fail closed when their inputs vanish.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh162.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh162: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

mk() { # copy the tree parts the gates read
    d=$1
    mkdir -p "$d/docs/spec" "$d/docs" "$d/tools/gates"
    cp AGENTS.md "$d/AGENTS.md"
    cp docs/spec/ai-coding-workflow.md "$d/docs/spec/"
    # CT-GOV-2: g0 no longer pins docs/session-map.md, so the fixture omits it
    # deliberately (test 5 proves g0 stays green without it).
    cp tools/check.sh "$d/tools/"
    cp tools/gates/spec_pin.py "$d/tools/gates/"
}

# 1. a missing in-repo spec copy is a failure, not a skip
mk "$work/nospec"
rm -f "$work/nospec/docs/spec/ai-coding-workflow.md"
if ( cd "$work/nospec" && SYNC_AGENTS=/nonexistent bash tools/check.sh g9 ) >"$work/nospec.log" 2>&1; then
    bad "g9 fails when the in-repo spec copy is missing"
else
    ok "g9 fails when the in-repo spec copy is missing"
fi

# 2. a tampered spec copy is red
mk "$work/badspec"
printf '\n<!-- tampered -->\n' >>"$work/badspec/docs/spec/ai-coding-workflow.md"
if ( cd "$work/badspec" && bash tools/check.sh g9 ) >"$work/badspec.log" 2>&1; then
    bad "g9 fails on a tampered spec copy"
else
    ok "g9 fails on a tampered spec copy"
fi

# 3. a fake spec version in the block header is red
mk "$work/fakever"
sed -i.bak 's/<!-- spec:begin version=[^ ]*/<!-- spec:begin version=9.9.9-FAKE/' "$work/fakever/AGENTS.md"
if ( cd "$work/fakever" && bash tools/check.sh g9 ) >"$work/fakever.log" 2>&1; then
    bad "g9 fails on a mismatched pinned version"
else
    ok "g9 fails on a mismatched pinned version"
fi

# 4. g0 must not pass silently when no spec source is available at all
mk "$work/nosync"
rm -f "$work/nosync/docs/spec/ai-coding-workflow.md"
if ( cd "$work/nosync" && SYNC_AGENTS=/nonexistent bash tools/check.sh g0 ) >"$work/nosync.log" 2>&1; then
    bad "g0 fails when no spec source is available"
else
    ok "g0 fails when no spec source is available"
fi

# 5. g0 still passes from the in-repo copy when sync-agents is unavailable
mk "$work/repocopy"
if ( cd "$work/repocopy" && SYNC_AGENTS=/nonexistent bash tools/check.sh g0 ) >"$work/repocopy.log" 2>&1; then
    ok "g0 passes from the in-repo spec copy"
else
    bad "g0 passes from the in-repo spec copy" "$(tail -n 2 "$work/repocopy.log" | tr '\n' ' ')"
fi

echo "sh162: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
