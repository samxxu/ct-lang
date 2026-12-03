#!/bin/sh
# test/errors/selftest.sh - prove run.sh can fail (TEST-28 G5 negative).
#
# run.sh is a gate; a gate that cannot fail is not a gate. This selftest
# builds three throw-away corpora through CT_ERRORS_DIR and checks the driver's
# three verdicts:
#
#   1. control: a rejected fixture with the correct pinned line -> driver OK;
#   2. accepted: a valid program -> driver fails with "accepted";
#   3. wrongpin: a rejected fixture with a line that is not in stderr ->
#      driver fails with "pinned diagnostic not found".
#
# Usage: sh test/errors/selftest.sh <ct-ast>
set -u
ctast=${1:?usage: selftest.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/cterrself.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
export CT_C_BOUNDARY=allow

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL test/errors selftest: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

drive() {   # drive <dir>
    CT_ERRORS_DIR="$work/$1" sh test/errors/run.sh "$ctast"
}

# 1) control: a rejected fixture and the diagnostic it really prints.
mkdir -p "$work/control"
printf 'int main(void) { return 0 }\n' >"$work/control/bad.ct"
out=$("$ctast" compile "$work/control/bad.ct" -o "$work/control/bad.c" 2>&1)
pin=$(printf '%s\n' "$out" | grep -m1 ': error:' | sed 's/.*: error: //')
printf 'error: %s\n' "$pin" >"$work/control/bad.expected-err"
if drive control >"$work/control.log" 2>&1; then
    ok "control: a rejected fixture with the real diagnostic passes"
else
    bad "control" "$(head -3 "$work/control.log")"
fi

# 2) an accepted program must fail the driver.
mkdir -p "$work/accepted"
printf 'int main(void) { return 0; }\n' >"$work/accepted/ok.ct"
printf 'error: any pin\n' >"$work/accepted/ok.expected-err"
if drive accepted >"$work/accepted.log" 2>&1; then
    bad "accepted" "the driver passed a program the compiler accepts"
elif grep -Fq "accepted (expected a rejection)" "$work/accepted.log"; then
    ok "accepted: a program the compiler accepts is not a negative"
else
    bad "accepted" "$(head -3 "$work/accepted.log")"
fi

# 3) a pin that is not in stderr must fail the driver.
mkdir -p "$work/wrongpin"
cp "$work/control/bad.ct" "$work/wrongpin/bad.ct"
printf 'error: this sentence is never printed\n' >"$work/wrongpin/bad.expected-err"
if drive wrongpin >"$work/wrongpin.log" 2>&1; then
    bad "wrongpin" "the driver passed a fixture whose pin is absent"
elif grep -Fq "pinned diagnostic not found" "$work/wrongpin.log"; then
    ok "wrongpin: an absent pinned line fails the driver"
else
    bad "wrongpin" "$(head -3 "$work/wrongpin.log")"
fi

[ "$fail" -eq 0 ] && echo "test/errors selftest: OK"
exit "$fail"
