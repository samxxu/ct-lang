#!/usr/bin/env bash
# SH-181 negative: the temp-root guard refuses an in-repo TMPDIR / CT_SHORT_TMP
# (exit 2, diagnostic naming the variable) and accepts an outside or unset one.
# check-ast.sh calls the same helper before it builds anything.
#
# Usage: bash test/ast/sh181_tmp_outside.sh
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
helper="$root/selfhost/tmp-outside.sh"
inside="$root/.temp/sh181-tmp-outside.$$"
outside=$(mktemp -d /tmp/sh181-outside.XXXXXX) || exit 1
mkdir -p "$inside" || exit 1
trap 'rm -rf "$inside" "$outside"' EXIT HUP INT TERM

fail=0
bad() { echo "FAIL sh181: $1" >&2; fail=1; }

out=$(sh "$helper" "$root" TMPDIR "$inside" 2>&1)
rc=$?
if [ "$rc" -ne 2 ]; then
    bad "in-repo TMPDIR not refused (rc=$rc)"
elif ! printf '%s\n' "$out" | grep -q "inside the repository"; then
    bad "in-repo TMPDIR refused without the diagnostic"
fi

if ! sh "$helper" "$root" TMPDIR "$outside"; then
    bad "outside TMPDIR refused"
fi

if ! sh "$helper" "$root" TMPDIR ""; then
    bad "unset TMPDIR refused"
fi

if [ "$fail" -eq 0 ]; then
    echo "sh181_tmp_outside: OK (3 checks)"
fi
exit "$fail"
