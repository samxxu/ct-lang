#!/usr/bin/env bash
# SH-174: a directory, FIFO or device as input must be refused up front with a
# clear diagnostic, never a dangling read or a bogus allocation.
set -u
CT=${1:?usage: sh174_nonregular_input.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh174.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh174: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

check_refused() { # <label> <path>
    label=$1
    path=$2
    out=$(cd "$root" && timeout 10 "$CT" "$path" -o "$work/$label.c" 2>&1)
    rc=$?
    if [ "$rc" -eq 124 ]; then
        bad "$label: refused without hanging" "timed out"
    elif [ "$rc" -eq 0 ]; then
        bad "$label: refused without hanging" "exit 0"
    elif printf '%s' "$out" | grep -qiE 'regular file|not a file|directory|unsupported input'; then
        ok "$label: refused with a clear diagnostic"
    else
        bad "$label: refused with a clear diagnostic" "$(printf '%s' "$out" | head -n 1)"
    fi
}

mkdir -p "$work/adir"
check_refused directory "$work/adir"

mkfifo "$work/afifo" 2>/dev/null && check_refused fifo "$work/afifo"

# An ordinary file still compiles.
printf 'int main(void)\n{\n    return 0;\n}\n' >"$work/ok.ct"
if ( cd "$root" && "$CT" "$work/ok.ct" -o "$work/ok.c" ) >"$work/ok.log" 2>&1; then
    ok "an ordinary source file still compiles"
else
    bad "an ordinary source file still compiles" "$(head -n 1 "$work/ok.log")"
fi

echo "sh174: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
