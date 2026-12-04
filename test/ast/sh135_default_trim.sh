#!/usr/bin/env bash
#
# sh135_default_trim.sh - SH-135: the default `ct build` product is pruned to
# the program's runtime keep set, while user units stay whole.
#
# `--emit-c` is a self-consumption product too, but SH-133 already prunes it at
# the amalgam level; this fixture is about the *default* form (`ct build`,
# which emits one `.c`/`.h` per unit and links them). The claims pinned here
# (card §5):
#
#   A1  every built-in unit's `.c` and `.h` is filtered by the same declare/
#       define keep set: the dead `ct_String_len` / `ct_String_slice` /
#       `ct_String_copy` / `ct_String_concat` / `ct_Str_byte_index_of` items
#       are gone (definitions *and* prototypes), and the reached
#       `ct_String_println` / `ct_String_release` / `ct_String_as_str` stay.
#   A2  the executable still prints `Hello, Ct!` and exits 0.
#   A3  cache safety: the built-in layer is re-emitted every run, so editing
#       `main` to add/remove `println()` and rebuilding *in place* makes the
#       built-in `.c` follow; the incremental product is byte-identical to a
#       clean build of the same source. User units are never pruned, so an
#       unused `pub` function survives in the product.
#   A5  `--lib` is the ABI contract surface: it keeps the full built-in body.
#   A7  two builds of the same input into different directories are
#       byte-identical.
#
# Usage: bash test/ast/sh135_default_trim.sh <ct-ast>
# Exit: 0 all assertions pass, 1 otherwise.

set -u

ctast=${1:?usage: sh135_default_trim.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/sh135trim.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh135: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '     %s\n' "$2" >&2; }

# A default build into a named outdir; `-o` names the executable, so the
# outdir carries products only (no binary to compare).
build_default() { # <src> <outdir> <exe>
    mkdir -p "$2" || return 1
    "$ctast" build "$1" --outdir "$2" -o "$3" >"$work/build.log" 2>&1
}

# Screenshot of one outdir's product file set and bytes. The cache directory is
# excluded: its key files embed the absolute outdir and are not product bytes.
cmp_products() { # <label> <dirA> <dirB>
    la=$(cd "$2" && ls *.c *.h 2>/dev/null | LC_ALL=C sort)
    lb=$(cd "$3" && ls *.c *.h 2>/dev/null | LC_ALL=C sort)
    if [ "$la" != "$lb" ]; then
        bad "$1: product file sets differ" "$(printf '%s\n' "$la" | tr '\n' ' ') vs $(printf '%s\n' "$lb" | tr '\n' ' ')"
        return 1
    fi
    for f in $la; do
        if ! cmp -s "$2/$f" "$3/$f"; then
            bad "$1: $f is not byte-identical" "$(diff "$2/$f" "$3/$f" 2>/dev/null | head -n 4 | tr '\n' ' ')"
            return 1
        fi
    done
    ok "$1"
}

# A1: built-in `.c` definitions. The emitted shape is
# `int ct_String_len(struct String *self) {`; a prototype in the same `.c`
# carries the same prefix, which is why the filter must drop both.
dead_defs() { # <dir>
    grep -hE '^(static )?(struct (String|Str)|int|void|char \*) ct_String_(len|slice|copy|concat)\(' \
        "$1"/*.c 2>/dev/null | wc -l | tr -d ' '
}
dead_str_defs() { # <dir>
    grep -hE '^(static )?(struct (String|Str)|int|void|char \*) ct_Str_byte_index_of\(' \
        "$1"/*.c 2>/dev/null | wc -l | tr -d ' '
}
dead_protos() { # <dir>: the dead names anywhere in a generated header
    grep -hE '^(static )?(struct (String|Str)|int|void|char \*) ct_String_(len|slice|copy|concat)\(' \
        "$1"/*.h 2>/dev/null | wc -l | tr -d ' '
}
has_def() { # <dir> <name>
    grep -qE "^(static )?(struct (String|Str)|int|void|char \*) $2\\(" "$1"/*.c 2>/dev/null
}

# ---------------------------------------------------------------- A1/A2
src="$root/test/ast/emit_size/hello_str.ct"
out="$work/hello"
if build_default "$src" "$out" "$work/hello.bin" >/dev/null 2>&1; then
    ok "default build hello_str"
else
    bad "default build hello_str" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

n=$(dead_defs "$out")
[ "$n" = 0 ] && ok "A1 dead ct_String_(len|slice|copy|concat) definitions: 0" \
    || bad "A1 dead ct_String_(len|slice|copy|concat) definitions: 0 ($n)"
n=$(dead_str_defs "$out")
[ "$n" = 0 ] && ok "A1 dead ct_Str_byte_index_of definitions: 0" \
    || bad "A1 dead ct_Str_byte_index_of definitions: 0 ($n)"
n=$(dead_protos "$out")
[ "$n" = 0 ] && ok "A1 dead prototypes in the generated headers: 0" \
    || bad "A1 dead prototypes in the generated headers: 0 ($n)"
if has_def "$out" ct_String_println && has_def "$out" ct_String_release \
   && has_def "$out" ct_String_as_str; then
    ok "A1 reached ct_String_println/release/as_str stay"
else
    bad "A1 reached ct_String_println/release/as_str stay" \
        "println=$(has_def "$out" ct_String_println && echo 1 || echo 0) release=$(has_def "$out" ct_String_release && echo 1 || echo 0) as_str=$(has_def "$out" ct_String_as_str && echo 1 || echo 0)"
fi

if [ -x "$work/hello.bin" ] \
   && got=$("$work/hello.bin" 2>"$work/hello.err") && [ "$got" = "Hello, Ct!" ]; then
    ok "A2 run: stdout 'Hello, Ct!', exit 0"
else
    bad "A2 run: stdout 'Hello, Ct!', exit 0" "$(cat "$work/hello.err" 2>/dev/null | head -n 2 | tr '\n' ' ')"
fi

# ------------------------------------------------- A1b static prototype pairing
# CI-18: the SH-133/135 keep set can trim a static definition while the
# generated declaration survives. GCC reports the orphan as
# "declared 'static' but never defined [-Wunused-function]" (clang does not),
# so the field could only surface on ubuntu-gcc. A static function declaration
# is legal only beside its definition in the same translation unit; a product
# that keeps one without the other is broken regardless of compiler.
dangling_static_protos() { # <dir> -> newline-separated `file: name` list
    for f in "$1"/*.c; do
        [ -f "$f" ] || continue
        protos="$work/protos.tmp"
        defs="$work/defs.tmp"
        sed -nE 's/^static .*[ *]([A-Za-z_][A-Za-z0-9_]*)\([^;]*\);$/\1/p' "$f" \
            | LC_ALL=C sort -u >"$protos"
        sed -nE 's/^static .*[ *]([A-Za-z_][A-Za-z0-9_]*)\([^;]*\) *\{.*$/\1/p' "$f" \
            | LC_ALL=C sort -u >"$defs"
        comm -23 "$protos" "$defs" | sed "s|^|$(basename "$f"): |"
    done
}

box_src="$root/examples/52_box_new/prog.ct"
box_out="$work/box"
if build_default "$box_src" "$box_out" "$work/box.bin" >/dev/null 2>&1; then
    ok "A1b default build examples/52_box_new"
    orphans=$(dangling_static_protos "$box_out")
    if [ -z "$orphans" ]; then
        ok "A1b default build has no static prototype without a definition"
    else
        bad "A1b default build keeps a static prototype without a definition" \
            "$(printf '%s' "$orphans" | tr '\n' ' ')"
    fi
    got=$("$work/box.bin" 2>"$work/box.err") && [ "$got" = "4 4" ] \
        && ok "A1b examples/52_box_new still prints '4 4'" \
        || bad "A1b examples/52_box_new output changed" "$(cat "$work/box.err" 2>/dev/null | head -n 2 | tr '\n' ' ')"
else
    bad "A1b default build examples/52_box_new" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

box_emit="$work/box-emit"
mkdir -p "$box_emit"
if "$ctast" build --emit-c "$box_src" -o "$box_emit" >"$work/box-emit.log" 2>&1; then
    ok "A1b --emit-c examples/52_box_new"
    orphans=$(dangling_static_protos "$box_emit")
    if [ -z "$orphans" ]; then
        ok "A1b --emit-c has no static prototype without a definition"
    else
        bad "A1b --emit-c keeps a static prototype without a definition" \
            "$(printf '%s' "$orphans" | tr '\n' ' ')"
    fi
else
    bad "A1b --emit-c examples/52_box_new" "$(tail -n 3 "$work/box-emit.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------- A3 cache
toggle="$work/toggle.ct"
write_toggle() { # <with-println: 1|0>
    if [ "$1" = 1 ]; then
        cat >"$toggle" <<'EOF'
/* SH-135 A3: the owning String path with println. */
int main(void)
{
    String msg = "Hello, Ct!";
    msg.println();
    msg.release();
    return 0;
}
EOF
    else
        cat >"$toggle" <<'EOF'
/* SH-135 A3: the same path without println (one runtime item less). */
int main(void)
{
    String msg = "Hello, Ct!";
    msg.release();
    return 0;
}
EOF
    fi
}

inc="$work/cache"
clean_a="$work/clean-a"
clean_b="$work/clean-b"
write_toggle 1
if build_default "$toggle" "$inc" "$work/cache-a.bin" >/dev/null 2>&1; then
    ok "A3 cold build (println present)"
else
    bad "A3 cold build (println present)" "$(tail -n 2 "$work/build.log" | tr '\n' ' ')"
fi
if has_def "$inc" ct_String_println; then
    ok "A3 cold build keeps ct_String_println"
else
    bad "A3 cold build keeps ct_String_println"
fi
mkdir -p "$clean_a"
build_default "$toggle" "$clean_a" "$work/cache-a2.bin" >/dev/null 2>&1

# Remove `println()`: the source stamp must move past a same-second rebuild.
sleep 1
write_toggle 0
if build_default "$toggle" "$inc" "$work/cache-b.bin" >/dev/null 2>&1; then
    ok "A3 incremental rebuild after removing println: rc 0"
else
    bad "A3 incremental rebuild after removing println: rc 0" \
        "$(tail -n 2 "$work/build.log" | tr '\n' ' ')"
fi
if has_def "$inc" ct_String_println; then
    bad "A3 removing println drops ct_String_println from the built-in .c" \
        "it is still defined (a stale or untrimmed product)"
else
    ok "A3 removing println drops ct_String_println from the built-in .c"
fi
mkdir -p "$clean_b"
build_default "$toggle" "$clean_b" "$work/cache-b2.bin" >/dev/null 2>&1
cmp_products "A3 incremental (no println) == clean build" "$inc" "$clean_b"

# Add it back: the other direction must also be reflected without a clean.
sleep 1
write_toggle 1
if build_default "$toggle" "$inc" "$work/cache-c.bin" >/dev/null 2>&1; then
    ok "A3 incremental rebuild after re-adding println: rc 0"
else
    bad "A3 incremental rebuild after re-adding println: rc 0" \
        "$(tail -n 2 "$work/build.log" | tr '\n' ' ')"
fi
if has_def "$inc" ct_String_println; then
    ok "A3 re-adding println restores ct_String_println"
else
    bad "A3 re-adding println restores ct_String_println"
fi
cmp_products "A3 incremental (println again) == clean build" "$inc" "$clean_a"

# ---------------------------------------------------------------- A3 user units
user_src="$root/test/ast/sh135/user_unit.ct"
user_out="$work/user"
if build_default "$user_src" "$user_out" "$work/user.bin" >/dev/null 2>&1; then
    ok "A3 user-unit build"
else
    bad "A3 user-unit build" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi
if grep -q 'sh135_user_unused' "$user_out"/*.c 2>/dev/null; then
    ok "A3 user units stay whole (unused pub function survives)"
else
    bad "A3 user units stay whole (unused pub function survives)" \
        "the emitted user .c does not name sh135_user_unused"
fi
if has_def "$user_out" ct_String_println; then
    ok "A3 user-unit build still prunes the built-in layer"
else
    bad "A3 user-unit build still prunes the built-in layer"
fi

# ---------------------------------------------------------------- A5 --lib
lib_out="$work/lib"
mkdir -p "$lib_out"
if ( cd "$root/test/ast/lib_contract/a" \
        && CT_CORE_DIR="$root/lib/core" CT_C_BOUNDARY=allow \
           "$ctast" build --lib -I . lib/x.h.ct --outdir "$lib_out" ) \
        >"$work/lib.log" 2>&1; then
    ok "A5 --lib build"
else
    bad "A5 --lib build" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
fi
if has_def "$lib_out" ct_String_len && grep -q '^int ct_String_len(struct String \*);' "$lib_out/String_.h" 2>/dev/null; then
    ok "A5 --lib keeps the full built-in surface (ct_String_len definition + prototype)"
else
    bad "A5 --lib keeps the full built-in surface (ct_String_len definition + prototype)" \
        "definition=$(has_def "$lib_out" ct_String_len && echo 1 || echo 0) prototype=$(grep -c 'ct_String_len' "$lib_out/String_.h" 2>/dev/null || echo 0)"
fi

# ---------------------------------------------------------------- A7 determinism
d1="$work/det-1"
d2="$work/det-2"
build_default "$src" "$d1" "$work/det-1.bin" >/dev/null 2>&1
build_default "$src" "$d2" "$work/det-2.bin" >/dev/null 2>&1
cmp_products "A7 two outdirs are byte-identical" "$d1" "$d2"

echo
if [ "$fail" -eq 0 ]; then
    printf 'sh135-default-trim: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'sh135-default-trim: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
