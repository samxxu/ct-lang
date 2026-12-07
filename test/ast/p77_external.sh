#!/usr/bin/env sh
# PH-77-S4 (post-pin): there is no external-index alignment to check any more.
#
# The probe used to compare the built-in `std` pin against the published
# ct-pkg/index row over the network. This build has no pin table, so the
# external alignment check is retired: instead the probe proves the offline
# contract -- a bare name falls back to a local `CT_REGISTRY`, a qualified
# `ct/std` still needs an explicit source, and an explicit index row still
# resolves. No network is used, and the probe does not skip in an offline
# sandbox.
#
# Usage: sh test/ast/p77_external.sh <ct-ast>
set -u
ctast=${1:?usage: p77_external.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
work=$(mktemp -d "${TMPDIR:-/tmp}/p77ext.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p77/ext: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if ! command -v git >/dev/null 2>&1; then
    echo "FAIL p77/ext: git is required for the offline index fixture" >&2
    exit 1
fi

mkrepo() { # <dir>
    mkdir -p "$1"
    (
        cd "$1" || exit 1
        git init -q
        printf 'name = std\npublisher = ct\nversion = 0.20.0\nns-root = .\n' >ct.pkg
        printf 'pub int std_value(void);\nint std_value(void) { return 1; }\n' >std.c
        git add -A
        git -c user.email=p77@test -c user.name=p77 commit -qm one
        git tag v0.20.0
    )
}
mkrepo "$work/repo" || { echo "FAIL p77/ext: cannot build the fixture repo" >&2; exit 1; }
# PKG-27 registry layout: `<CT_REGISTRY>/<name>` is the git source of a bare
# name, so `file://<root>` + `<root>/std` is the official `std` source here.
mkdir -p "$work/registry"
cp -R "$work/repo" "$work/registry/std" || exit 1
# Read the real tree digest from a local one-package lock (the same algorithm
# as ct.lock), so the explicit-index case reaches the store.
idxproj="$work/idxproj"; home="$work/home"
mkdir -p "$idxproj" "$home"
printf 'name = demo\nversion = 0.1.0\n' >"$idxproj/ct.pkg"
( cd "$idxproj" && HOME="$home" CT_HOME="$home" "$ctast" get "$work/repo" \
    >/dev/null 2>&1 ) || { echo "FAIL p77/ext: cannot seed from the local repo" >&2; exit 1; }
real=$(awk 'NR>1 { print $NF }' "$idxproj/ct.lock" | tail -1)
cat >"$work/index" <<EOF
std 0.20.0 ct file://$work/repo v0.20.0 $real
EOF
rm -rf "$idxproj/ct.lock"

# --- PKG-27: a bare name falls back to CT_REGISTRY (offline) --------------
mkdir -p "$work/h1" "$work/p1"; printf 'name = demo\nversion = 0.1.0\n' >"$work/p1/ct.pkg"
if ( cd "$work/p1" && env -u CT_INDEX HOME="$work/h1" CT_HOME="$work/h1" \
        CT_REGISTRY="file://$work/registry" \
        "$ctast" get std >"$work/a.out" 2>"$work/a.err" ) \
   && grep -Eq '^ct/std 0\.20\.0 git file://.*/registry/std ' "$work/p1/ct.lock" \
   && [ -f "$work/h1/pkg/ct/std/0.20.0/ct.pkg" ]; then
    ok "bare std falls back to CT_REGISTRY without touching the network"
else
    bad "bare std" "$(cat "$work/a.err"; cat "$work/p1/ct.lock" 2>/dev/null)"
fi

# --- no name-only resolution: qualified ct/std ------------------------------
mkdir -p "$work/h2" "$work/p2"; printf 'name = demo\nversion = 0.1.0\n' >"$work/p2/ct.pkg"
if ( cd "$work/p2" && HOME="$work/h2" CT_HOME="$work/h2" \
        "$ctast" get ct/std@0.20.0 >"$work/b.out" 2>"$work/b.err" ); then
    bad "ct/std without index" "a qualified official name resolved without a source"
elif grep -Fq "no built-in official pins" "$work/b.err"; then
    ok "ct/std without an index is refused without touching the network"
else
    bad "ct/std without index" "$(cat "$work/b.err")"
fi

# --- an explicit index row is still the resolution path --------------------
mkdir -p "$work/h3" "$work/p3"; printf 'name = demo\nversion = 0.1.0\n' >"$work/p3/ct.pkg"
if ( cd "$work/p3" && HOME="$work/h3" CT_HOME="$work/h3" \
        "$ctast" get --index "$work/index" ct/std >"$work/c.out" 2>"$work/c.err" ) \
   && grep -q '^ct/std 0\.20\.0 git ' "$work/p3/ct.lock" \
   && [ -f "$work/h3/pkg/ct/std/0.20.0/ct.pkg" ]; then
    ok "an explicit index row resolves ct/std offline"
else
    bad "explicit index" "$(cat "$work/c.err"; cat "$work/p3/ct.lock" 2>/dev/null)"
fi

[ "$fail" -eq 0 ] || exit 1
echo "OK p77/ext (bare name via CT_REGISTRY, ct/std needs a source, explicit index only)"
