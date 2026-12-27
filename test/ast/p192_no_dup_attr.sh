#!/usr/bin/env bash
# SH-192: the vt-table trimmer must not stack a second __attribute__((unused))
# onto a definition that already carries one.
#
# The vt-only trim pass prepends `static __attribute__((unused)) ` to a kept
# static definition in a changed vtable product. A definition the emitter had
# already written that way got the prefix twice, so the generated C (and the
# frozen seed) carried `__attribute__((unused)) __attribute__((unused))` on 255
# definitions. This probe emits the compiler C and checks that real product,
# not just the seed snapshot; it also checks the single attribute is still
# there, so the fix cannot pass by dropping the attribute entirely.
#
# Usage: bash test/ast/p192_no_dup_attr.sh <ct-ast>
set -u
CT=${1:?usage: p192_no_dup_attr.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/p192dupattr.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL p192dupattr: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

mkdir -p "$work/gen"
if ! "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct \
        -o "$work/gen" >"$work/emit.log" 2>&1; then
    bad "cannot emit the compiler C" "$(sed -n '1,3p' "$work/emit.log")"
    echo "p192_no_dup_attr: FAIL ($fail failure(s))"
    exit 1
fi

dup=$(cat "$work/gen"/*.c "$work/gen"/*.h 2>/dev/null |
    grep -oF '__attribute__((unused)) __attribute__((unused))' | wc -l | tr -d ' ')
if [ "$dup" = 0 ]; then
    ok "no doubled __attribute__((unused)) in the emitted C"
else
    bad "the emitted C still has $dup doubled __attribute__((unused)) definitions" \
        "$(grep -rnF '__attribute__((unused)) __attribute__((unused))' \
            "$work/gen" | head -n 1)"
fi

# The double came from prepending to definitions that already had the
# attribute. After the fix those definitions must still carry exactly one.
# The baseline emits 890 lines starting with the prefix, 255 of them doubled;
# if the attribute dropped out this count would fall below the 255 trimmed
# definitions.
attr_lines=$(grep -h '^static __attribute__((unused)) ' \
    "$work/gen"/*.c "$work/gen"/*.h 2>/dev/null | wc -l | tr -d ' ')
if [ "$attr_lines" -ge 255 ]; then
    ok "the trim still gives $attr_lines static definitions the attribute"
else
    bad "only $attr_lines static definitions carry the attribute (want >= 255)"
fi

if [ "$fail" -eq 0 ]; then
    echo "p192_no_dup_attr: OK"
    exit 0
fi
echo "p192_no_dup_attr: FAIL ($fail failure(s))"
exit 1
