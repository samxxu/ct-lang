#!/usr/bin/env bash
# LANG-76: generic type applications in type positions (`Node<T> *`,
# `Vec<Tree<T>>`) and recursive generic structs.
#
# A1: `Node<T> *` parses inside its own template body and at a use site.
# A2: `Vec<Tree<T>>` parses and instantiates.
# A3: a recursive self-referential generic `Tree<T>` emits and runs.
# A4: invalid type applications keep their existing diagnostics.
#
# Usage: bash test/ast/lang76_generic_type_application.sh <ct-ast>
set -u
CT=${1:?usage: lang76_generic_type_application.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd "$(dirname "$CT")" && pwd)/$(basename "$CT") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
core="$root/lib/core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang76.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang76: $1${2:+: $2}" >&2; }

# ------------------------------------------------------- A1 Node<T> * field --
p="$tmp/a1"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
struct Node<T> {
    T value;
    Node<T> *next;
}

int main(void)
{
    Node<int> a;
    Node<int> b;
    b.value = 2;
    b.next = 0;
    a.value = 1;
    a.next = &b;
    printf("node %d %d\n", a.value, a.next->value);
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build -o a1.bin main.ct ) >"$tmp/a1.log" 2>&1 \
   && [ "$("$p/a1.bin")" = "node 1 2" ]; then
    ok "A1: Node<T> * parses, emits and runs"
else
    bad "A1 Node<T> *" "$(head -3 "$tmp/a1.log" | tr '\n' ' ')"
fi

# ------------------------------------------- A2/A3 Vec<Tree<T>> / Tree<T> --
p="$tmp/a3"
mkdir -p "$p/out"
cat >"$p/main.ct" <<'CT'
struct Tree<T> {
    T value;
    Vec<Tree<T>> children;
}

int main(void)
{
    Tree<int> root;
    Tree<int> leaf;
    int total;

    leaf.value = 9;
    leaf.children.h = 0;
    root.value = 5;
    root.children.h = 0;
    root.children.push(leaf);
    total = root.value + root.children.get(0).value;
    printf("tree %d %d %d\n", root.value, root.children.get(0).value, total);
    root.children.release();
    return 0;
}
CT
if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build --emit-c -o out main.ct ) >"$tmp/a2.log" 2>&1; then
    ok "A2: Vec<Tree<T>> parses and instantiates"
    if grep -q "struct Vec_Tree__int" "$p/out/main.c" \
       && grep -q "struct Tree_int" "$p/out/main.c"; then
        ok "A2/A3: recursive generic instances are emitted"
    else
        bad "A2/A3 emitted shape" "missing Tree_int or Vec_Tree__int"
    fi
    if ( cd "$p" && CT_CORE_DIR="$core" "$CT" build -o a3.bin main.ct ) >"$tmp/a3.log" 2>&1 \
       && [ "$("$p/a3.bin")" = "tree 5 9 14" ]; then
        ok "A3: recursive Tree<T> runs"
    else
        bad "A3 Tree<T> run" "$(head -3 "$tmp/a3.log" | tr '\n' ' ')"
    fi
else
    bad "A2/A3 build" "$(head -3 "$tmp/a2.log" | tr '\n' ' ')"
fi

# ------------------------------------------ A4 invalid type applications ----
neg_case() {
    label=$1
    src=$2
    want=$3
    d="$tmp/$label"
    mkdir -p "$d"
    printf '%s\n' "$src" >"$d/main.ct"
    if ( cd "$d" && CT_CORE_DIR="$core" "$CT" check main.ct ) >"$d/log" 2>&1; then
        bad "A4 $label" "unexpectedly accepted"
    elif grep -qF "$want" "$d/log"; then
        ok "A4: $label keeps its diagnostic"
    else
        bad "A4 $label" "$(grep -m1 'error:' "$d/log" || head -1 "$d/log")"
    fi
}
neg_case under_arity 'struct Pair<T, U> { T a; U b; }
int main(void) { Pair<int> p; p.a = 1; return 0; }' \
    "generic struct 'Pair' takes 2 type arguments, 1 given"
neg_case over_arity 'struct G<T> { T v; }
int main(void) { G<int, char> g; g.v = 1; return 0; }' \
    "generic struct 'G' takes 1 type arguments, 2 given"

echo "lang76: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
