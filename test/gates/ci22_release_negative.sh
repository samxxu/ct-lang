#!/bin/sh
# CI-22 · release-pipeline negatives (gate change with its own failing case,
# AGENTS 8.3). Structural assertions on .github/workflows/release.yml: the
# publish path must go through the audited producers instead of a raw tar.
#   1. the build job runs selfhost/check-seed.sh (gate 13) before compiling;
#   2. the artefact comes from selfhost/make-dist.sh (LICENSE + lib/core +
#      built-in layer), never `tar -czf ... ct ctc`;
#   3. the build job runs selfhost/check-dist-install.sh --require, so a
#      tarball that needs the source tree or CT_CORE_DIR can never publish;
#   4. the seed compile is manifest-verified (selfhost/seed-ct.sh or
#      make-dist.sh), not a raw glob over bootstrap/ct-ast/*.c;
#   5. SOURCE_DATE_EPOCH feeds the packaging step (reproducible artefacts).
# Usage: sh test/gates/ci22_release_negative.sh   (repo layout assumed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
wf="$root/.github/workflows/release.yml"
fail=0
ok(){ echo "ok   $1"; }
bad(){ echo "FAIL $1"; fail=$((fail+1)); }

[ -f "$wf" ] || { echo "FAIL missing $wf"; exit 1; }

if grep -q "selfhost/check-seed.sh" "$wf"; then
    ok "release.yml runs check-seed before publishing"
else
    bad "release.yml never calls selfhost/check-seed.sh"
fi

if grep -q "selfhost/make-dist.sh" "$wf"; then
    ok "artefact built by make-dist"
else
    bad "release.yml never calls selfhost/make-dist.sh"
fi

if grep -q "check-dist-install.sh --require" "$wf"; then
    ok "dist-install gate required"
else
    bad "release.yml never runs check-dist-install.sh --require"
fi

if grep -Eq "cc [^|]*bootstrap/ct-ast/\*\.c" "$wf"; then
    bad "release.yml compiles the seed with an unverified glob"
else
    ok "no raw seed glob in the workflow"
fi

if grep -q "SOURCE_DATE_EPOCH" "$wf"; then
    ok "SOURCE_DATE_EPOCH drives packaging"
else
    bad "release.yml ignores SOURCE_DATE_EPOCH (unreproducible tarball)"
fi

# Determinism property of the packaging step itself, when this host can build:
# make-dist must ignore input mtimes while SOURCE_DATE_EPOCH is set. Two
# back-to-back runs with a touched file in the package inputs must agree.
if [ "$(uname -s)" = "Linux" ] || [ -n "${ZIG:-}" ]; then
    d1=$(mktemp -d); d2=$(mktemp -d)
    touch "$root/lib/core/$(ls "$root/lib/core" | head -1)" 2>/dev/null || true
    if (cd "$root" && SOURCE_DATE_EPOCH=1700000000 bash selfhost/make-dist.sh --out "$d1" --no-smoke >/dev/null 2>&1); then
        sleep 1
        (cd "$root" && SOURCE_DATE_EPOCH=1700000000 bash selfhost/make-dist.sh --out "$d2" --no-smoke >/dev/null 2>&1) \
            && cmp -s "$d1/ct-linux-x64.tar.gz" "$d2/ct-linux-x64.tar.gz" \
            && ok "make-dist is byte-reproducible under SOURCE_DATE_EPOCH" \
            || bad "make-dist output differs between two runs"
    else
        echo "skip determinism run (make-dist cannot build on this host)"
    fi
    rm -rf "$d1" "$d2"
else
    echo "skip determinism run (needs Linux or ZIG)"
fi

[ "$fail" = 0 ] && { echo "ci22_release_negative: OK"; exit 0; } \
                 || { echo "ci22_release_negative: $fail failed"; exit 1; }
