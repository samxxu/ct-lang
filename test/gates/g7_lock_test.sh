#!/bin/sh
# CI-20 / G7 lock fixture (AGENTS 8.3): `bootstrap/MANIFEST.sha256` is this
# project's content lock for the frozen seed. G7 must judge it itself and name
# the lock, instead of relying on check-warnings to stumble into it later. A
# tampered copy must be red with the lock diagnostic; the real tree's manifest
# must verify.
#
# Usage: sh test/gates/g7_lock_test.sh
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/g7lock.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL ci20/g7-lock: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

# The real seed and its manifest agree.
if ( . "$root/selfhost/seed-files.sh"
     seed_verify "$root" bootstrap/ct-ast bootstrap/MANIFEST.sha256 >/dev/null ); then
    ok "the real seed manifest matches bootstrap/ct-ast"
else
    bad "the real seed manifest does not verify"
fi

# Tamper the lock only: the seed bytes stay untouched, so the manifest-to-seed
# comparison is the one thing that can disagree.
copy="$work/repo"
mkdir -p "$copy"
if ! git -C "$root" archive HEAD | tar -x -C "$copy"; then
    bad "cannot archive HEAD"
    exit 1
fi
if ! sed '1s/^./0/' "$copy/bootstrap/MANIFEST.sha256" \
        >"$copy/bootstrap/MANIFEST.sha256.tmp" ||
   ! mv "$copy/bootstrap/MANIFEST.sha256.tmp" "$copy/bootstrap/MANIFEST.sha256"; then
    bad "cannot tamper the manifest copy"
    exit 1
fi

if bash "$copy/tools/check.sh" g7 >"$work/g7.out" 2>&1; then
    bad "G7 stayed green with a tampered seed manifest"
elif grep -q 'seed lock' "$work/g7.out"; then
    ok "G7 rejects a tampered seed manifest with the lock diagnostic"
else
    bad "G7 failed without judging the seed lock" "$(tail -n 3 "$work/g7.out")"
fi

if [ "$fail" -ne 0 ]; then
    echo "FAIL ci20/g7-lock" >&2
    exit 1
fi
echo "OK ci20/g7-lock (clean manifest verifies; tampered copy red on the lock)"
