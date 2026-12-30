#!/bin/sh
# SH-199: `lw_session_new` must check the `calloc` result before dereferencing it.
#
# The claim (SH-199 现象/验收):
#   1. in the source, `if (!w) return 0;` precedes `*w = lw_proto_session;` -- an OOM
#      must not dereference NULL, and `-O2`'s -fdelete-null-pointer-checks must
#      not be handed a dead check to delete;
#   2. the same ordering reaches the generated C (the bootstrap seed is emitted
#      from this source), so the fix is not source-only cosmetics.
#
# Usage: sh test/ast/sh199_null_check_order.sh <ct-ast> [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${2:-$here}

src="$root/selfhost/ct-ast/lir/Lower.h.ct"
[ -f "$src" ] || { echo "FAIL sh199: $src not found" >&2; exit 1; }

# Extract the body of lw_session_new and compare the two line numbers.
body=$(awk '/lw_session_new\(void\)/{f=1} f{print NR": "$0} f&&/^}/{exit}' "$src")

chk_line=$(printf '%s\n' "$body" | grep -n 'if (!w) return 0;' | head -1 | cut -d: -f1)
deref_line=$(printf '%s\n' "$body" | grep -n '\*w = lw_proto_session;' | head -1 | cut -d: -f1)

if [ -z "$chk_line" ] || [ -z "$deref_line" ]; then
    echo "FAIL sh199: could not locate the check ($chk_line) or the deref ($deref_line)" >&2
    exit 1
fi

if [ "$chk_line" -ge "$deref_line" ]; then
    echo "FAIL sh199: 'if (!w) return 0;' is at body line $chk_line, but '*w = lw_proto_session;' is at $deref_line -- the check must come first" >&2
    exit 1
fi

# The seed is generated from this source; a source-only fix would still ship the
# old order in bootstrap/, so check the emitted C too when it is present.
seed="$root/bootstrap/ct-ast/Lower.c"
if [ -f "$seed" ]; then
    sbody=$(awk '/lw_session_new\(void\)/{f=1} f{print} f&&/^}/{exit}' "$seed")
    schk=$(printf '%s\n' "$sbody" | grep -n 'if (!w)' | head -1 | cut -d: -f1)
    sderef=$(printf '%s\n' "$sbody" | grep -n '\*w = lw_proto_session;' | head -1 | cut -d: -f1)
    if [ -n "$schk" ] && [ -n "$sderef" ] && [ "$schk" -ge "$sderef" ]; then
        echo "FAIL sh199: the seed still dereferences before checking (check $schk >= deref $sderef) -- rerun selfhost/gen-seed.sh" >&2
        exit 1
    fi
fi

echo "sh199: OK (calloc result checked before the first dereference)"
exit 0
