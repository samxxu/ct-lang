#!/usr/bin/env bash
# SH-170: deeply nested unary / cast / left-assoc input must be refused with a
# diagnostic, never a stack overflow (SIGSEGV).
set -u
CT=${1:?usage: sh170_recursion_depth.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
work=$(mktemp -d "${TMPDIR:-/tmp}/sh170.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh170: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

run() { # <name> <expr>
    name=$1
    expr=$2
    printf 'int main(void)\n{\n    int x = 1;\n    return %s;\n}\n' "$expr" >"$work/$name.ct"
    ( ulimit -s 8192 2>/dev/null; "$CT" "$work/$name.ct" -o "$work/$name.c" ) >"$work/$name.log" 2>&1
    rc=$?
    if [ "$rc" -ge 128 ]; then
        bad "$name: no stack overflow" "killed by signal $((rc - 128))"
    elif [ "$rc" -eq 0 ]; then
        ok "$name: deeply nested input is accepted or refused cleanly (no crash)"
    elif grep -qE 'nest|depth|too deep|recursion' "$work/$name.log"; then
        ok "$name: refused with a depth diagnostic"
    else
        bad "$name: refused with a depth diagnostic" "$(head -n 1 "$work/$name.log")"
    fi
}

run unary_not "$(python3 -c 'print("!"*6000 + "1")')"
run unary_neg "$(python3 -c 'print("-"*6000 + "1")')"
run cast_chain "$(python3 -c 'print("(int)"*6000 + "1")')"
run add_chain "$(python3 -c 'print("1" + "+1"*6000)')"

echo "sh170: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
