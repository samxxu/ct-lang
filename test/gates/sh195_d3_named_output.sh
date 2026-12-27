#!/bin/sh
# SH-195 D3 acceptance: the named output is byte-identical.
#
# D3 replaced C-string formatting (`snprintf`) with String/ct_text builders.
# The acceptance says the *named* output must not change.  This fixture emits
# the three corpora that have committed codegen goldens and compares the
# generated C byte-for-byte, normalizing only the compiler version (exactly
# as selfhost/check-codegen-quality.sh does).  A failure is a real D3
# regression: the generated C includes every mangled name and every emitted
# declaration.
#
# Usage: sh test/gates/sh195_d3_named_output.sh <ct-ast> [repo-root]
set -u
CT=${1:?usage: sh195_d3_named_output.sh <ct-ast> [repo-root]}
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${2:-$here}

[ -x "$CT" ] || { echo "FAIL sh195_d3_named_output: not executable: $CT" >&2; exit 2; }
cd "$root" || exit 1
export CT_CORE_DIR="$root/lib/core"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/d3named.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
fail=0
for spec in "greeter examples/01_greeter/greeter.ct" \
            "match_adt examples/53_match_adt/prog.ct" \
            "functor examples/66_functor/prog.ct"; do
    slug=${spec%% *}
    src=${spec#* }
    want="test/goldens/codegen/$slug.c"
    got="$tmp/$slug.c"
    if [ ! -f "$want" ]; then
        echo "FAIL sh195_d3_named_output: missing golden $want" >&2
        fail=$((fail + 1))
        continue
    fi
    if ! "$CT" --c-boundary=allow --emit-c "$src" -o "$got" >"$tmp/$slug.emit" 2>&1; then
        echo "FAIL sh195_d3_named_output: emit $slug failed: $(tail -n 1 "$tmp/$slug.emit")" >&2
        fail=$((fail + 1))
        continue
    fi
    sed -E 's/v[0-9]+\.[0-9]+\.[0-9]+/vX/g' "$got" >"$tmp/$slug.norm"
    if ! cmp -s "$tmp/$slug.norm" "$want"; then
        echo "FAIL sh195_d3_named_output: $slug generated C differs from $want" >&2
        diff -u "$want" "$tmp/$slug.norm" | head -n 12 | sed 's/^/    /' >&2
        fail=$((fail + 1))
    fi
done
if [ "$fail" -ne 0 ]; then
    echo "sh195_d3_named_output: FAIL ($fail)" >&2
    exit 1
fi
echo "sh195_d3_named_output: OK (3 golden corpora byte-identical)"
exit 0
