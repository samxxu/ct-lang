#!/bin/sh
# SH-209 DG-09: the string pool is an instance, not a stateful pseudo-namespace.
#
# `ast/StrPool.type.ct` used to hold a zero-field `StrPoolNs` whose five static
# methods read and wrote the file-scope `static struct StrPool g_strpool`.
# `check-naming.py` sees a `*Ns` row and assumes it is pure, so a namespace
# carrying state was invisible to the naming gate, and source-audit H3 pinned
# the global. This slice turns the pool into a real instance whose owner is
# `struct StrPool` and whose process-lifetime handle is a pointer.
#
# The probe has two halves:
#   * the static shape (tools/strpool_instance_check.py): no `StrPoolNs`, no
#     `g_*` data global, the four entries are `impl StrPool` instance methods
#     over `self->`;
#   * the built compiler still behaves: a literal-heavy fixture still compiles
#     and runs, and the compiler's own emitted pool unit keeps the instance
#     hand behind the accessor.
#
# `check-ast.sh` runs it after the compiler it just built (gate 8), so the
# static half never depends on a stale seed.
#
# Usage: sh test/ast/p209_strpool_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209strpool.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/strpool_instance: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/strpool_instance_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (namespace, data global, static entry, stateless entry)"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/strpool_instance_check.py --check >"$work/check.out" 2>&1; then
    ok "StrPool instance shape ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "StrPool instance shape" "$(sed -n '1,8p' "$work/check.out")"
fi

# The compiler under test: the argument, else the frozen seed.
ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_strpool_instance: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# Behaviour: a literal-heavy fixture (string literals plus a template concat)
# still compiles, links and prints the bytes it declares. Fixtures under
# test/ast are C-boundary rows, so the probe passes `--c-boundary=allow`
# exactly as the check-ast allow wrapper does.
fixture=test/ast/46_long_init
if "$ct" --c-boundary=allow "$fixture/prog.ct" -o "$work/prog.c" \
        >"$work/prog.out" 2>"$work/prog.err" \
   && ${CC:-cc} -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog.bin" \
        >"$work/cc.out" 2>"$work/cc.err" \
   && "$work/prog.bin" >"$work/prog.run" 2>&1 \
   && cmp -s "$work/prog.run" "$fixture/prog.expected.out"; then
    ok "literal-heavy fixture compiles and runs ($fixture)"
else
    bad "literal-heavy fixture" "$(head -4 "$work/prog.err" "$work/cc.err" "$work/prog.run" 2>/dev/null)"
fi

# The emitted pool unit. The frozen seed is byte-for-byte the C the source
# emits (gate 13), and check-ast hands it to the white-box probes as the
# emitted tree, so the seed is where the instance shape becomes visible.
src="$root/bootstrap/ct-ast/StrPool.c"
hdr="$root/bootstrap/ct-ast/StrPool.h"
if [ ! -f "$src" ] || [ ! -f "$hdr" ]; then
    bad "emitted pool unit" "bootstrap/ct-ast/StrPool.{c,h} is missing"
# The handle may be a file-scope pointer (`static struct ast_StrPool *
# g_strpool;`) or, when the accessor is the only reader, a function-local
# one; both spell a pointer, never the pool itself.
elif ! grep -qE '^ *(static struct )?ast_StrPool \* \w+;' "$src"; then
    bad "emitted pool unit" \
        "$(grep -nE 'StrPool \*' "$src" | head -3)"
elif grep -qE 'ast_StrPoolNs_' "$src" "$hdr"; then
    bad "emitted pool unit" "$(grep -nE 'ast_StrPoolNs_' "$src" "$hdr" | head -3)"
elif grep -qE 'ast_StrPool_(begin|put|end|at)\(void\)' "$src" "$hdr"; then
    bad "emitted pool unit" "the builder entries are still namespace statics"
elif ! grep -qE 'ast_StrPool_(begin|put|end|at)\(struct ast_StrPool \*' "$src" "$hdr"; then
    bad "emitted pool unit" \
        "$(grep -nE 'ast_StrPool_(begin|put|end|at)' "$src" "$hdr" | head -4)"
else
    ok "emitted pool unit: pointer handle + instance methods, no namespace"
fi

[ "$fail" -eq 0 ] && echo "p209_strpool_instance: OK"
exit "$fail"
