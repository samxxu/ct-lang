#!/bin/sh
# CI-23 · installer/seed supply-chain negatives.
#   A. seed manifest: corrupt one byte of a copied seed -> the SH-157 verifier
#      must reject it (rc != 0); the pristine copy must pass.
#   B. docs: the recommended install one-liner must be tag-pinned (never the
#      floating branch `main`), and the pinned tag must equal CTC_VERSION, so
#      the piped installer is the installer of the release it installs.
# Usage: sh test/gates/ci23_seed_manifest_test.sh
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
fail=0
ok(){ echo "ok   $1"; }
bad(){ echo "FAIL $1"; fail=$((fail+1)); }

# --- A. seed manifest -----------------------------------------------
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ci23.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -R "$root/bootstrap" "$tmp/bootstrap" || exit 1
seed_first=$(ls "$tmp/bootstrap/ct-ast"/*.c | head -1)
. "$root/selfhost/seed-files.sh" || { echo "cannot load seed-files.sh"; exit 1; }
if seed_verify "$tmp" "bootstrap/ct-ast" "$tmp/bootstrap/MANIFEST.sha256" >/dev/null 2>&1; then
    ok "pristine seed copy verifies"
else
    bad "pristine seed copy rejected"
fi
printf 'X' >> "$seed_first"
if seed_verify "$tmp" "bootstrap/ct-ast" "$tmp/bootstrap/MANIFEST.sha256" >/dev/null 2>&1; then
    bad "one-byte seed corruption still passes the manifest"
else
    ok "one-byte seed corruption rejected (rc!=0)"
fi

# --- B. tag-pinned installer docs ------------------------------------
want=$(awk '/#define CTC_VERSION/ {gsub(/"/,"",$3); print $3; exit}' "$root/selfhost/ct-ast/main.ct")
for f in README.md README.en.md docs/tutorial.md docs/tutorial.en.md; do
    if grep -q "raw.githubusercontent.com/samxxu/ct-lang/main/install.sh" "$root/$f"; then
        bad "$f still recommends the floating main installer"
    elif ! grep -q "raw.githubusercontent.com/samxxu/ct-lang/v${want}/install.sh" "$root/$f"; then
        bad "$f does not pin install.sh to v${want}"
    else
        ok "$f pins install.sh to v${want}"
    fi
done

[ "$fail" = 0 ] && { echo "ci23_seed_manifest: OK"; exit 0; } \
                 || { echo "ci23_seed_manifest: $fail failed"; exit 1; }
