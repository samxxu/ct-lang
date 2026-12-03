#!/usr/bin/env bash
# SH-126 B3 CcCommand: pin the `--emit-c` suggested line on stdout, token for
# token. The module layer decides which layer units and include roots take part;
# CcCommand owns the order and the shell quoting. Without this fixture the two
# inline compositions could drift while every behavioural case stayed green.
#
# Usage: bash test/ast/sh126_cc_stdout.sh <ct-ast>
# Exit: 0 all lines match, 1 a mismatch or a failed build.
set -u
CT=${1:?usage: sh126_cc_stdout.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ccstdout.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL %s: %s\n' "$1" "$2"; }

# case <label> <dir-name> <expected-after-@OUT@> <args...>
case_line() {
    label=$1
    dir=$2
    want=$3
    shift 3
    out="$tmp/$dir"
    mkdir -p "$out" || { bad "$label" "cannot create $out"; return; }
    if ! "$CT" build --emit-c "$@" -o "$out" >"$tmp/$dir.out" 2>"$tmp/$dir.err"; then
        bad "$label" "build failed: $(cat "$tmp/$dir.err")"
        return
    fi
    got=$(sed "s|$out|@OUT@|g" "$tmp/$dir.out")
    if [ "$got" = "$want" ]; then
        ok "$label"
    else
        bad "$label" "want: $want / got: $got"
    fi
}

case_line "plain" "plain" \
    "'cc' -std=c99 -I '@OUT@' '@OUT@/prog.c' '-o' 'a.out'" \
    test/ast/02_expr/prog.ct
case_line "gnu99" "gnu99" \
    "'cc' -std=gnu99 -I '@OUT@' '@OUT@/prog.c' '-o' 'a.out'" \
    --std=gnu99 test/ast/02_expr/prog.ct
case_line "layer-Vec" "vec" \
    "'cc' -std=c99 -I '@OUT@' '@OUT@/Vec.c' '@OUT@/prog.c' '-o' 'a.out'" \
    test/ast/142_vec_api/prog.ct
case_line "layer-Str-String" "str" \
    "'cc' -std=c99 -I '@OUT@' '@OUT@/Vec.c' '@OUT@/Str.c' '@OUT@/String.c' '@OUT@/prog.c' '-o' 'a.out'" \
    test/ast/230_str_embedded_nul/prog.ct

# The printed line must be one line and must not have run the compiler.
lines=$(wc -l <"$tmp/plain.out" | tr -d ' ')
if [ "$lines" = "1" ]; then
    ok "one line"
else
    bad "one line" "got $lines lines"
fi

echo "cc stdout: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
