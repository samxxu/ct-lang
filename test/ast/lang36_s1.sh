#!/usr/bin/env bash
# LANG-36 S1 probe: owning-field aggregates as built-in container elements.
#
# A struct whose field is an owning `String` is a `Vec` / `Map` element, and so
# is `Option<String>`. Declaring the container, pushing / putting / setting /
# getting / walking / removing and releasing it must compile in both modes
# (build and single-TU compile), produce the right values, and leave
# `ct_str_live_count()` at its baseline: the compiler writes the element glue
# field by field when the element type states no `retain` / `release` pair of
# its own.
#
# J7 (LANG-28 acceptance 1): the recursive `Vec<JsonNode>` /
# `Map<String, JsonNode>` payload closes and the generated C compiles.
#
# Usage: bash test/ast/lang36_s1.sh <ct-ast>
set -u
CT=${1:?usage: lang36_s1.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
CC=${CC:-cc}
export CT_CORE_DIR="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/l36s1.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL lang36-s1: $1" >&2; }

fx=test/ast/lang36

build_case() {
    name=$1
    src=$fx/$name.ct
    want=$fx/$name.expected.out
    mkdir -p "$tmp/bd_$name"
    if ! ( cd "$tmp/bd_$name" && "$CT" build "$root/$src" -o "$tmp/$name" ) \
            >"$tmp/$name.log" 2>&1; then
        bad "$name build" "$(head -2 "$tmp/$name.log")"
        return
    fi
    if ! "$tmp/$name" >"$tmp/$name.out" 2>"$tmp/$name.err"; then
        bad "$name run" "$(head -2 "$tmp/$name.err")"
        return
    fi
    if ! cmp -s "$tmp/$name.out" "$want"; then
        bad "$name output" "diff: $(diff "$want" "$tmp/$name.out" | head -3 | tr '\n' ' ')"
        return
    fi
    ok
    echo "  ok    lang36/$name build"
}

compile_case() {
    name=$1
    src=$fx/$name.ct
    want=$fx/$name.expected.out
    if ! "$CT" "$src" -o "$tmp/$name.c" >"$tmp/$name.log" 2>&1; then
        bad "$name compile" "$(head -2 "$tmp/$name.log")"
        return
    fi
    if ! "$CC" -std=c99 "$tmp/$name.c" -o "$tmp/$name.cbin" >"$tmp/$name.cc" 2>&1; then
        bad "$name compile-cc" "$(head -2 "$tmp/$name.cc")"
        return
    fi
    if ! "$tmp/$name.cbin" >"$tmp/$name.out" 2>"$tmp/$name.err"; then
        bad "$name compile-run" "$(head -2 "$tmp/$name.err")"
        return
    fi
    if ! cmp -s "$tmp/$name.out" "$want"; then
        bad "$name compile-output" \
            "diff: $(diff "$want" "$tmp/$name.out" | head -3 | tr '\n' ' ')"
        return
    fi
    ok
    echo "  ok    lang36/$name compile"
}

build_case vec_node
build_case map_node
build_case vec_opt_str
build_case vec_nested
build_case json_tree
build_case vec_gadt

compile_case vec_node
compile_case map_node
compile_case vec_opt_str
compile_case vec_nested
compile_case json_tree
compile_case vec_gadt

# J7: the recursive payload only needs the emitted C to compile; keep the
# fixture out of the linking path so it stays a layout probe.
if "$CT" "$fx/json_tree.ct" -o "$tmp/json_tree.c" >"$tmp/jt.log" 2>&1 \
   && "$CC" -std=c99 -c "$tmp/json_tree.c" -o "$tmp/json_tree.o" >"$tmp/jt.cc" 2>&1; then
    ok
    echo "  ok    lang36/json_tree.c compiles"
else
    bad "json_tree.c" "$(head -2 "$tmp/jt.log" "$tmp/jt.cc" 2>/dev/null | tr '\n' ' ')"
fi

echo "lang36_s1: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
