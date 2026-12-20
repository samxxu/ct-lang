#!/usr/bin/env bash
# SH-196: TypeInitRewrite cname/fn_cn writes must check remaining capacity.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
f=selfhost/ct-ast/semantics/TypeInitRewrite.type.ct
if ! grep -Eq 'int .*clen;' "$f"; then
    echo "FAIL sh196: no length variable for cname/fn_cn capacity guard" >&2; exit 1
fi
n=$(grep -c 'if (w + clen >= cap) return -1;' "$f")
if [ "$n" -lt 2 ]; then
    echo "FAIL sh196: expected two capacity guards, found $n" >&2; exit 1
fi
echo "ok   sh196 cname/fn_cn capacity guards present ($n)"
