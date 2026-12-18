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

# SH-181 guardrail batch (2026-12-15): the wrapper itself refuses the same
# shape at the one choke point every harness compiles through.
bad_probe="$inside/probe.ct"
printf '#include <stdio.h>\n\nint main(void)\n{\n    undeclared_helper_x(1);\n    return 0;\n}\n' > "$bad_probe"
out=$(CT_HARNESS_TEMP_ALLOW=1 TMPDIR="$inside" bash "$root/test/c-boundary-wrap.sh" "${1:-/bin/false}" "probe.ct" -o "$outside/probe.c" 2>&1)
rc=$?
if [ "$rc" -ne 2 ]; then
    bad "wrap accepted in-repo TMPDIR (rc=$rc)"
elif ! printf '%s\n' "$out" | grep -q "inside the repository"; then
    bad "wrap refused without the temp-root diagnostic"
fi

# Control: with the real compiler and an outside TMPDIR the wrapper must still
# compile normally (the guard may not over-refuse).
if [ -n "${1:-}" ] && [ -x "$1" ]; then
    printf 'int main(void)\n{\n    return 0;\n}\n' > "$outside/ok.ct"
    if TMPDIR="$outside" bash "$root/test/c-boundary-wrap.sh" "$1" "$outside/ok.ct" -o "$outside/ok.c" >/dev/null 2>&1; then
        :
    else
        bad "wrap blocked a valid outside-TMPDIR compile"
    fi
    checks=5
else
    checks=4
fi

if [ "$fail" -eq 0 ]; then
    echo "sh181_tmp_outside: OK ($checks checks)"
fi
exit "$fail"
