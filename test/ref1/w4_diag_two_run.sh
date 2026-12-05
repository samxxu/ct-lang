#!/bin/sh
# test/ref1/w4_diag_two_run.sh - build and run the R4-3 two-session fixture.
#
# The fixture is compiled by ct-ast built from the frozen seed, so the red
# commit (old seed, no `diag_session_*` API) fails to build and the green
# commit (seed re-pinned with the session API) runs it.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
mkdir -p .temp || exit 1
ct=".temp/ref1-w4-ct-ast"
if [ ! -x "$ct" ]; then
    sh selfhost/seed-ct.sh build "$ct" >.temp/ref1-w4-seed.log 2>&1 || {
        echo "w4_diag: the seed did not build: $(tail -2 .temp/ref1-w4-seed.log)"
        exit 1
    }
fi
rm -rf .ctbuild
work=.temp/ref1-w4-diag
rm -rf "$work"; mkdir -p "$work"
if ! "$ct" build -I selfhost/ct-ast test/ref1/w4_diag_two.ct -o "$work/prog" \
        >"$work/build.log" 2>&1; then
    echo "w4_diag: fixture did not build: $(tail -3 "$work/build.log")"
    exit 1
fi
"$work/prog"
rc=$?
[ "$rc" -eq 0 ] || echo "w4_diag: fixture returned $rc"
exit "$rc"
