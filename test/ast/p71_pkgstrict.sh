#!/bin/sh
# PH-71-R3: package-level strict is opt-in via `ct.pkg` (`strict = on`).
# With it on, `ct verify` rejects a dev-override (dir) lock row even without the
# CLI flag; without it, that gate does not fire (the CLI flag still does).
#
# SH-176: `ct verify` now hashes the tree a `dir` row actually contributes to
# the build, so the fixture seeds its lock through `ct get` (a real digest and
# a real local tree) instead of a hand-written row with a placeholder `-`
# digest. An intact dev-override tree must verify; `strict` is the policy that
# refuses the row form itself.
#
# Usage: sh test/ast/p71_pkgstrict.sh <ct-ast>
set -u
ctast=${1:?usage: p71_pkgstrict.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p71pk.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0

mkdir -p "$work/home" "$work/p" "$work/dev/src"
cat > "$work/dev/ct.pkg" <<'PKG'
name = p
publisher = ct
version = 0.1.0
ns-root = src
PKG
cat > "$work/dev/src/p.h.ct" <<'HDR'
pub int twice(int x);
int twice(int x) { return 2 * x; }
HDR
cat > "$work/p/ct.pkg" <<'PKG'
name = demo
version = 0.1.0
strict = on
dep = ../dev@^0.1.0
PKG
( cd "$work/p" && HOME="$work/home" CT_HOME="$work/home" \
    "$ctast" get ../dev >"$work/get.out" 2>"$work/get.err" ) || {
    echo "FAIL p71/pkgstrict: cannot seed the dir-row fixture" >&2
    sed 's/^/  /' "$work/get.err" | head -4 >&2
    exit 1
}

out=$work/on.out
( cd "$work/p" && HOME="$work/home" CT_HOME="$work/home" "$ctast" verify ) >"$out" 2>&1
if [ $? -eq 0 ] || ! grep -q "dev override (dir row)" "$out"; then
    echo "FAIL p71/pkgstrict: manifest strict=on did not gate verify" >&2
    sed 's/^/  /' "$out" | head -4 >&2
    fail=1
fi

cat > "$work/p/ct.pkg" <<'PKG'
name = demo
version = 0.1.0
dep = ../dev@^0.1.0
PKG
out=$work/off.out
( cd "$work/p" && HOME="$work/home" CT_HOME="$work/home" "$ctast" verify ) >"$out" 2>&1
if [ $? -ne 0 ] || grep -q "dev override (dir row)" "$out"; then
    echo "FAIL p71/pkgstrict: an intact dir row no longer verifies without strict" >&2
    sed 's/^/  /' "$out" | head -4 >&2
    fail=1
fi

out=$work/cli.out
( cd "$work/p" && HOME="$work/home" CT_HOME="$work/home" "$ctast" verify --strict ) >"$out" 2>&1
if [ $? -eq 0 ] || ! grep -q "dev override (dir row)" "$out"; then
    echo "FAIL p71/pkgstrict: CLI --strict no longer gates" >&2
    sed 's/^/  /' "$out" | head -4 >&2
    fail=1
fi

[ "$fail" -eq 0 ] || exit 1
echo "OK p71/pkgstrict (manifest opt-in + CLI)"
