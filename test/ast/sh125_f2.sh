#!/bin/sh
# SH-125 F2: the built-in layer is identified by where it came from, not by the
# spelling of its directory.
#
# `find_builtin()` already treats `CT_CORE_DIR` as authoritative; what used to
# trail behind was the *layer marker*: whether a unit may declare `Vec` / `Map`
# / `Drop` and touch the string units' raw `ptr` was decided with
# `strstr(path, "lib/core/...")`. A copy of the layer under any other name was
# therefore rejected as a user unit. F2 keys those allowances off the lookup's
# provenance (the file `find_builtin` resolved) plus its leaf name.
#
# Pinned here:
#   1. `CT_CORE_DIR=<dir not ending in lib/core>` builds and runs the container
#      and string examples (greeter: String/Vec; 52_box_new: Box template);
#   2. the layer is not found by accident: the same run with both keys unset
#      fails when cwd has no `lib/core`;
#   3. a `CT_CORE_DIR` that points at a missing directory is still a hard error;
#   4. the repository's own `./lib/core` is still auto-discovered;
#   5. an explicit `CT_CORE_DIR` wins over `./lib/core` (the launcher only sets
#      the key when it is unset, so this is the one ordering to pin);
#   6. a `CT_CORE_DIR` ending in `lib/core` keeps working (old spelling);
#   7. the legacy `CT_STD_DIR` key keeps resolving, with its one warning, and
#      gains the same provenance rule.
#
# Usage: sh test/ast/sh125_f2.sh <ct-ast>
set -u
ctast=${1:?usage: sh125_f2.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh125f2.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL sh125/f2: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

greeter="$root/examples/01_greeter/greeter.ct"
greeter_want="$root/examples/01_greeter/greeter.expected.out"
box="$root/examples/52_box_new/prog.ct"
box_want="$root/examples/52_box_new/prog.expected.out"

# A layer copy whose directory does NOT end in `lib/core`.
layer="$work/share/ct/core"
mkdir -p "$work/share/ct" || exit 1
cp -R "$root/lib/core" "$layer" || exit 1

# build <name> <cwd> <source> <none|core|std> <layer dir>
build() {
    name=$1 cwd=$2 src=$3 mode=$4 dir=$5
    case "$mode" in
        none) ( cd "$cwd" && env -u CT_CORE_DIR -u CT_STD_DIR \
                    "$ctast" build "$src" -o "$work/$name.bin" ) >"$work/$name.log" 2>&1 ;;
        core) ( cd "$cwd" && env -u CT_STD_DIR CT_CORE_DIR="$dir" \
                    "$ctast" build "$src" -o "$work/$name.bin" ) >"$work/$name.log" 2>&1 ;;
        std)  ( cd "$cwd" && env -u CT_CORE_DIR CT_STD_DIR="$dir" \
                    "$ctast" build "$src" -o "$work/$name.bin" ) >"$work/$name.log" 2>&1 ;;
    esac
}

# expect_run <label> <name> <expected.out>
expect_run() {
    label=$1 name=$2 want=$3
    if [ ! -x "$work/$name.bin" ]; then
        bad "$label" "no binary; log: $(head -3 "$work/$name.log" | tr '\n' ' ')"
        return
    fi
    "$work/$name.bin" >"$work/$name.out" 2>&1
    if cmp -s "$want" "$work/$name.out"; then
        ok "$label"
    else
        bad "$label" "$(diff -u "$want" "$work/$name.out" | head -8 | tr '\n' ' ')"
    fi
}

# 1. Renamed layer directory: the string and container examples build and run.
build c1 "$work" "$greeter" core "$layer"
expect_run "renamed CT_CORE_DIR builds greeter (String/Vec)" c1 "$greeter_want"
build c2 "$work" "$box" core "$layer"
expect_run "renamed CT_CORE_DIR builds 52_box_new (Box template)" c2 "$box_want"

# 2. The success above came from the key, not from a lucky fallback.
build c3 "$work" "$greeter" none ""
if [ -x "$work/c3.bin" ]; then
    bad "unset keys + no ./lib/core must not find the layer" "build produced a binary"
else
    ok "unset keys + no ./lib/core does not find the renamed layer"
fi

# 3. A missing CT_CORE_DIR is still a hard error, not a silent fallback.
build c4 "$work" "$greeter" core "$work/no-such-layer"
if [ -x "$work/c4.bin" ] || ! grep -q "CT_CORE_DIR points to a missing directory" "$work/c4.log"; then
    bad "missing CT_CORE_DIR is a hard error" "$(head -3 "$work/c4.log" | tr '\n' ' ')"
else
    ok "missing CT_CORE_DIR is a hard error"
fi

# 4. The repository's own ./lib/core is still auto-discovered.
build c5 "$root" "examples/01_greeter/greeter.ct" none ""
expect_run "repo ./lib/core still auto-discovered" c5 "$greeter_want"

# 5. Explicit CT_CORE_DIR wins over ./lib/core: corrupt the explicit copy and
#    build from the repository root. The diagnostic must name the explicit copy,
#    and the good ./lib/core must not cover for it.
badlayer="$work/explicit/core"
mkdir -p "$work/explicit" || exit 1
cp -R "$root/lib/core" "$badlayer" || exit 1
printf '\nint broken_layer_marker(\n' >>"$badlayer/Vec.h.ct"
build c6 "$root" "examples/01_greeter/greeter.ct" core "$badlayer"
if [ -x "$work/c6.bin" ] || ! grep -qF "$badlayer/Vec.h.ct" "$work/c6.log"; then
    bad "explicit CT_CORE_DIR wins over ./lib/core" "$(head -3 "$work/c6.log" | tr '\n' ' ')"
else
    ok "explicit CT_CORE_DIR wins over ./lib/core"
fi

# 6. The old `lib/core`-suffixed location keeps working.
compat="$work/alt/lib/core"
mkdir -p "$work/alt/lib" || exit 1
cp -R "$root/lib/core" "$compat" || exit 1
build c7 "$work" "$greeter" core "$compat"
expect_run "CT_CORE_DIR ending in lib/core still works" c7 "$greeter_want"

# 7. CT_STD_DIR: same lookup rule and provenance, one deprecation warning.
legacy="$work/legacy/core"
mkdir -p "$work/legacy" || exit 1
cp -R "$root/lib/core" "$legacy" || exit 1
build c8 "$work" "$greeter" std "$legacy"
if grep -q "CT_STD_DIR is deprecated; use CT_CORE_DIR" "$work/c8.log"; then
    expect_run "legacy CT_STD_DIR resolves a renamed layer (warned)" c8 "$greeter_want"
else
    bad "legacy CT_STD_DIR did not warn" "$(head -3 "$work/c8.log" | tr '\n' ' ')"
fi

# 8. Compile mode (one C translation unit) asks the same lookup and applies the
#    same provenance; its product stays self-contained.
cc=${CC:-cc}
compile_run() {
    name=$1 src=$2 want=$3
    ( cd "$work" && env -u CT_STD_DIR CT_CORE_DIR="$layer" \
            "$ctast" "$src" -o "$work/$name.c" ) >"$work/$name.log" 2>&1
    if [ ! -s "$work/$name.c" ]; then
        bad "compile mode builds a renamed-layer product ($name)" \
            "$(head -3 "$work/$name.log" | tr '\n' ' ')"
        return
    fi
    if ! "$cc" -std=c99 "$work/$name.c" -o "$work/$name.bin" \
            >"$work/$name.cc.log" 2>&1; then
        bad "compile-mode C compiles ($name)" \
            "$(head -3 "$work/$name.cc.log" | tr '\n' ' ')"
        return
    fi
    "$work/$name.bin" >"$work/$name.out" 2>&1
    if cmp -s "$want" "$work/$name.out"; then
        ok "compile mode builds and runs a renamed-layer product ($name)"
    else
        bad "compile-mode output ($name)" \
            "$(diff -u "$want" "$work/$name.out" | head -8 | tr '\n' ' ')"
    fi
}
compile_run c9 "$greeter" "$greeter_want"
compile_run c10 "$box" "$box_want"

# 9. The fourth lookup step: the input's sibling `../lib/core` still resolves
#    (nothing in cwd, both keys unset).
sib="$work/sibling"
mkdir -p "$sib/examples" "$sib/lib" || exit 1
cp -R "$root/lib/core" "$sib/lib/core" || exit 1
cp "$greeter" "$sib/examples/app.ct" || exit 1
( cd "$work" && env -u CT_CORE_DIR -u CT_STD_DIR \
        "$ctast" build "$sib/examples/app.ct" -o "$work/c11.bin" ) \
    >"$work/c11.log" 2>&1
expect_run "input-sibling ../lib/core still resolves" c11 "$greeter_want"

[ "$fail" -eq 0 ] || exit 1
echo "OK sh125/f2 (builtin layer provenance: CT_CORE_DIR/CT_STD_DIR/default, rename-safe)"
