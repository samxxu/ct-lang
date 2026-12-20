#!/usr/bin/env bash
# SH-198: SEC-09 must select the generated user .c, not ct_runtime.c.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
f=test/security/run.sh
if grep -q 'ls "$d/out/"\\*.c 2>/dev/null | head -1' "$f"; then
    echo "FAIL sh198: SEC-09 still takes the first .c from ls" >&2; exit 1
fi
if ! grep -Fq "! -name 'ct_runtime.c'" "$f" || ! grep -Fq 'LC_ALL=C sort' "$f"; then
    echo "FAIL sh198: SEC-09 selection does not exclude ct_runtime and sort under C locale" >&2; exit 1
fi
echo "ok   sh198 SEC-09 selects the generated user C sample"
