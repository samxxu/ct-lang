#!/usr/bin/env bash
# LANG-53 S1: the user section may not carry an `extern` declaration for a
# `ct_` symbol that no file of the product defines.
#
# The baseline (v1.3.0) declares `extern void ct_String_Drop_drop(void *)` and
# `extern void ct_U16String_Drop_drop(void *)` in every user unit whose module
# plan saw the struct, even when the built-in owner unit is dead and the
# runtime amalgam therefore never writes the body. This fixture pins the
# "declaration and definition share one source" rule:
#
#   A1  every `extern` declaration of a `ct_` symbol in the product has a
#       definition in the same product (all `.c` of the shape);
#   A2  `hello_lit` / `hello_str` carry no `ct_U16String_Drop_drop` declaration
#       and no `ct_String_Drop_drop` declaration without its definition.
#
# The whitelist is the C host (libc): a helper whose name does not start with
# `ct_` is not ours and is not checked.
#
# Usage: bash test/ast/lang53_u2.sh <ct-ast>
set -u
ctast=${1:?usage: lang53_u2.sh <ct-ast>}
case "$ctast" in /*) ;; *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang53u2.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang53-u2: %s%s\n' "$1" "${2:+: $2}" >&2; }

emit() { # <fixture> <shape> <dir>
    mkdir -p "$3" || return 1
    "$ctast" build --emit-c="$2" "$1" -o "$3" >"$3/emit.log" 2>&1
}

# Every `ct_` symbol defined in any .c of the product. The emitter writes a
# definition as `... sym(args) {` on one line and a prototype as `... sym(args);`,
# so a `ct_` declarator line that ends in `;` is never a definition.
defined_names() { # <dir> <outfile>
    : >"$2"
    for f in "$1"/*.c; do
        [ -f "$f" ] || continue
        awk '
            /^[ \t]*(static[ \t]+)?[A-Za-z_].*ct_[A-Za-z0-9_]+[ \t]*\(/ {
                if ($0 ~ /;[ \t]*$/) next
                if (match($0, /ct_[A-Za-z0-9_]+\(/))
                    print substr($0, RSTART, RLENGTH - 1)
            }
        ' "$f" >>"$2"
    done
    LC_ALL=C sort -u "$2" -o "$2"
}

# Extern declarations of `ct_` symbols with no definition anywhere in the
# product; prints `<file>:<line>: <symbol>`.
dangling_externs() { # <dir> <outfile>
    defined_names "$1" "$work/defs.$$.txt"
    : >"$2"
    for f in "$1"/*.c; do
        [ -f "$f" ] || continue
        awk -v defs="$work/defs.$$.txt" '
            BEGIN { while ((getline l < defs) > 0) d[l] = 1 }
            /^extern[ \t]/ && /;[ \t]*$/ {
                line = $0
                if (match(line, /ct_[A-Za-z0-9_]+\(/)) {
                    sym = substr(line, RSTART, RLENGTH - 1)
                    if (!(sym in d)) printf "%s:%d: %s\n", FILENAME, FNR, sym
                }
            }
        ' "$f" >>"$2"
    done
}

fixtures="test/ast/emit_size/hello_str.ct test/ast/emit_size/hello_lit.ct test/ast/emit_size/trait_vtbl.ct"

for fx in $fixtures; do
    base=$(basename "$fx" .ct)
    for shape in multi single; do
        dir="$work/$base-$shape"
        if ! emit "$root/$fx" "$shape" "$dir"; then
            bad "$base/$shape emits" "$(tail -n 2 "$dir/emit.log" | tr '\n' ' ')"
            continue
        fi
        dangling_externs "$dir" "$work/dangle.txt"
        if [ -s "$work/dangle.txt" ]; then
            bad "$base/$shape: every extern has a definition" \
                "$(head -n 3 "$work/dangle.txt" | tr '\n' ' ')"
        else
            ok "$base/$shape: every extern has a definition"
        fi
    done
done

# A2: the named U2 declarations are gone from both hello fixtures, every shape.
for base in hello_lit hello_str; do
    for shape in multi single; do
        dir="$work/$base-$shape"
        [ -d "$dir" ] || continue
        n=$(grep -h 'ct_U16String_Drop_drop' "$dir"/*.c 2>/dev/null | wc -l | tr -d ' ')
        if [ "$n" -eq 0 ]; then
            ok "$base/$shape: no ct_U16String_Drop_drop declaration"
        else
            bad "$base/$shape: no ct_U16String_Drop_drop declaration" "$n line(s)"
        fi
    done
done

echo
if [ "$fail" -eq 0 ]; then
    printf 'lang53-u2: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'lang53-u2: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
