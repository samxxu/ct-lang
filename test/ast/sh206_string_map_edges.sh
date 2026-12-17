#!/bin/sh
# SH-206 regression: String/Map<String,V> boundary guards and live accounting.
#
# Two fixtures:
#   1. sh206_str_map_edges: Map::at / Map::put / String::byte_index_of_from must
#      refuse a pointer-less or negative-length Str without dereferencing it;
#   2. sh206_map_live: a Map<String,V> key copy is a counted live buffer, so
#      retain -> remove -> release leaves ct_str_live_count() at its base.
# Both are run as built executables with a 10s timeout (an unguarded
# negative-length needle loops forever).  Red state: fixture 1 segfaults,
# fixture 2 prints live=-1.  Usage: sh test/ast/sh206_string_map_edges.sh <ct-ast>
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
ct=${1:-}
[ -x "$ct" ] || { echo "usage: sh206_string_map_edges.sh <ct-ast>" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh206.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh206: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

run_fixture() { # <name> <fixture> <expected output line>
    name=$1; fixture=$2; want=$3
    mkdir -p "$work/$name"
    if ! ( cd "$work/$name" && CT_CORE_DIR="$root/lib/core" TMPDIR="$work" \
            "$ct" build "$fixture" -o "$work/$name/prog" ) >"$work/$name/build.log" 2>&1; then
        bad "$name: the fixture did not build" "$(tail -3 "$work/$name/build.log")"
        return
    fi
    if ! timeout 10 "$work/$name/prog" >"$work/$name/out" 2>"$work/$name/err"; then
        bad "$name: the fixture crashed or did not finish" "$(tail -3 "$work/$name/err")"
        return
    fi
    if grep -Fq "$want" "$work/$name/out"; then
        ok "$name: $want"
    else
        bad "$name: expected '$want'" "$(cat "$work/$name/out")"
    fi
}

run_fixture "str-map-edges" "$root/test/ast/sh206_str_map_edges/prog.ct" "ok=1 live=0"
run_fixture "map-live" "$root/test/ast/sh206_map_live/prog.ct" "live=0"

echo "sh206: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
