#!/bin/sh
# THREAD-1 / T1 · documentation-contract assertions.
#
# The "a handle must not be shared by two threads" rule is deliberately a
# contract, not a language feature.  This script pins the two halves of that
# decision:
#
#   1. docs/threading-contract.md still states the rule, the move/deep-copy
#      escape hatches, the no-retain-sharing rule, the recommended
#      `int worker(void *context)` ABI, and the refusal to add Send/Sync;
#   2. the compiler sources contain no `Send`/`Sync` type or keyword, so the
#      contract cannot silently turn into an enforced marker.
#
# It does not compile anything; run.sh owns the executable probes.
#
# Usage: sh test/thread/contract_check.sh
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1

fail=0
ok()  { printf '  ok    %s\n' "$1"; }
bad() { printf '  FAIL  %s: %s\n' "$1" "$2"; fail=$((fail + 1)); }

doc=docs/threading-contract.md
[ -f "$doc" ] || { bad "contract doc" "$doc is missing"; exit 1; }

need() {
    if grep -Fq -- "$2" "$doc"; then
        ok "doc: $1"
    else
        bad "doc" "$1 (missing '$2' in $doc)"
    fi
}

need "one handle, one thread"        '同一句柄不得被两个线程同时持有'
need "cross-thread = move or copy"   '跨线程只能'
need "no retain-sharing"             '不得用 `retain()` 把同一句柄'
need "recommended entry ABI"         'int worker(void *context);'
need "no Send/Sync marker"           '不做 `Send` / `Sync` 标记'
need "no shared own handle"          '不把 `own` 句柄同时给两个线程'
need "current atomics are seq_cst"   '当前一律 **seq_cst**'

shim=test/thread/thread_shim.h
if grep -Fq 'typedef void *(*CtThreadFn)(void *context);' "$shim"; then
    ok "shim: typed fn-pointer + void *context ABI"
else
    bad "shim" "CtThreadFn is not the documented (void *context) entry shape"
fi

# The seed is the shipped compiler; selfhost is its source.  Neither may know
# a Send/Sync concept.  `-w` keeps substrings such as "Async" out of the count.
hits=$(grep -RInwE 'Send|Sync' selfhost/ct-ast bootstrap/ct-ast \
        --include='*.ct' --include='*.c' --include='*.h' 2>/dev/null | wc -l | tr -d ' ')
if [ "$hits" = "0" ]; then
    ok "compiler: no Send/Sync type or keyword"
else
    bad "compiler" "$hits Send/Sync mention(s) in selfhost/ct-ast or bootstrap/ct-ast"
fi

[ "$fail" -eq 0 ]
