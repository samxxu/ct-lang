#!/usr/bin/env bash
# SH-160: p85/free_fn scanner must see all free-function forms, extra .ct,
# and function definitions hidden in a .shim.h.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh160.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/selfhost/ct-ast/demo"
printf '/* ct-free: entry -- fixture main */\nint main(void) { return 0; }\n' >"$tmp/selfhost/ct-ast/main.ct"
cat >"$tmp/selfhost/ct-ast/demo/Demo.h.ct" <<'CT'
pub struct Demo {
    int n;
}
__attribute__((unused)) int attributed(int x) { return x; }
pub int generic<T>(T x) { return 0; }
pub Vec<int> vec_ret(void) { Vec<int> v; return v; }
pub int withfn(int (*cb)(int), int x) { return cb(x); }
CT
printf 'int shadow_fn(void)\n{\n    return 0;\n}\n' >"$tmp/selfhost/ct-ast/demo/Shadow.ct"
mkdir -p "$tmp/selfhost/ct-ast/demo"
printf 'static int shim_fn(void) { return 0; }\n' >"$tmp/selfhost/ct-ast/demo/Shim.shim.h"
printf '# baseline: 0000000\n' >"$tmp/base.tsv"
out=$(python3 tools/gates/free_fn_check.py --root "$tmp" --baseline "$tmp/base.tsv" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then
    echo "FAIL sh160: free_fn_check accepted hidden scanner targets" >&2; exit 1
fi
for name in attributed generic vec_ret withfn shadow_fn shim_fn; do
    if printf '%s' "$out" | grep -q "$name"; then :; else
        echo "FAIL sh160: scanner missed $name" >&2; exit 1
    fi
done
echo "ok   sh160 scanner sees attribute/generic/Vec/fnptr/extra.ct/shim"
