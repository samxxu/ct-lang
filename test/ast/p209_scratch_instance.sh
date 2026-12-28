#!/bin/sh
# SH-209 DG-09 (2nd slice): the scratch pool is an instance (D-116 A').
#
# `source/Sh.h.ct` used to hold `static Vec<char *> g_scratch` -- the
# run-scoped path pool -- behind a zero-field `ScratchNs` whose statics read
# and wrote it (invisible to `check-naming.py`'s `ns_behavior=0`).
#
# The probe has two halves:
#   * the static shape (tools/scratch_instance_check.py): no `ScratchNs`, no
#     file-scope pool, one `impl Scratch` block whose entries are INSTANCE
#     methods (private `die`/`keep` included), `Scratch::get()` the only
#     static accessor -- the A' shape D-116 fixes after the ctc `static`
#     receiver defect;
#   * the built compiler still behaves: a fixture whose `#line` directives go
#     through `Scratch::stable_path` / `c_string` still compiles and runs, and
#     the compiler's own emitted `Sh` unit keeps the instance.
#
# `check-ast.sh` runs it after the compiler it just built (gate 8).
#
# Usage: sh test/ast/p209_scratch_instance.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209scratch.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/scratch_instance: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/scratch_instance_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest (namespace, global, static helper, static entry, split blocks, missing get())"
else
    bad "checker selftest" "$(sed -n '1,6p' "$work/selftest.out")"
fi

if python3 tools/scratch_instance_check.py --check >"$work/check.out" 2>&1; then
    ok "Scratch instance shape ($(tr '\n' ';' <"$work/check.out" | sed 's/;*$//'))"
else
    bad "Scratch instance shape" "$(sed -n '1,8p' "$work/check.out")"
fi

# The compiler under test: the argument, else the frozen seed.
ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_scratch_instance: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# Behaviour: `#line` anchoring runs through the scratch pool
# (`stable_path` / `c_string`), so a literal-heavy fixture under `--line`
# still compiles, links and prints what it declares.
fixture=test/ast/46_long_init
if "$ct" --c-boundary=allow --line "$fixture/prog.ct" -o "$work/prog.c" \
        >"$work/prog.out" 2>"$work/prog.err" \
   && ${CC:-cc} -Wall -Wextra -std=c99 "$work/prog.c" -o "$work/prog.bin" \
        >"$work/cc.out" 2>"$work/cc.err" \
   && "$work/prog.bin" >"$work/prog.run" 2>&1 \
   && cmp -s "$work/prog.run" "$fixture/prog.expected.out"; then
    ok "line-anchored fixture compiles and runs ($fixture)"
else
    bad "line-anchored fixture" "$(head -4 "$work/prog.err" "$work/cc.err" "$work/prog.run" 2>/dev/null)"
fi

# The emitted pool unit: `Scratch::get()` is a handle, the entries take the
# instance, and no `ScratchNs` survives in the product.
src="$root/bootstrap/ct-ast/Sh.c"
hdr="$root/bootstrap/ct-ast/Sh.h"
if [ ! -f "$src" ] || [ ! -f "$hdr" ]; then
    bad "emitted scratch unit" "bootstrap/ct-ast/Sh.{c,h} is missing"
elif grep -qE 'ScratchNs' "$src" "$hdr"; then
    bad "emitted scratch unit" "$(grep -nE 'ScratchNs' "$src" "$hdr" | head -3)"
elif ! grep -qE 'ct_source_Scratch_scratch_alloc\(struct source_Scratch \*, int size\);' \
        "$src" "$hdr"; then
    # D-116: the prototype and the call must agree on the receiver; the
    # `static` form lost it on one side only (the ctc issue).
    bad "emitted scratch unit" \
        "$(grep -nE 'ct_source_Scratch_scratch_(dup|alloc)\(' "$src" "$hdr" | head -4)"
elif ! grep -qE 'ct_source_Scratch_scratch_alloc\(struct source_Scratch \*self, int size\)' "$src"; then
    bad "emitted scratch unit" \
        "$(grep -nE 'ct_source_Scratch_scratch_alloc\(struct' "$src" | head -3)"
else
    ok "emitted scratch unit: instance handle + instance methods, no namespace"
fi

[ "$fail" -eq 0 ] && echo "p209_scratch_instance: OK"
exit "$fail"
