#!/bin/sh
# SH-175: the package tree digest must frame every record.
#
# The v1 stream was `<rel>\n<mode>f<bytes>` with no length and no terminator,
# so splitting one file at a record-shaped byte sequence kept the digest:
#
#   a.txt = "hello\n" + "b.txt\n0f" + "BBBB"
#     stream = "a.txt\n0f" "hello\n" "b.txt\n0f" "BBBB"
#   a.txt = "hello\n", b.txt = "BBBB"
#     stream = "a.txt\n0f" "hello\n" "b.txt\n0f" "BBBB"
#
# The probe pins three consumers (`ct get --index`, `ct verify`,
# `ct build --locked`) against that swap, asks for the versioned `sha256v2:`
# digest, and checks that a legacy `sha256:` lock/index is recognised and
# explicitly migrated rather than silently trusted.
#
# Usage: CT_AST=<ct-ast> sh test/pkg/sh175_framing.sh [<ct-ast>]
# Exit: 0 every assertion passed, 1 at least one failed.
set -u

ctast=${CT_AST:-${1:-}}
[ -n "$ctast" ] || { echo "usage: CT_AST=<ct-ast> sh test/pkg/sh175_framing.sh" >&2; exit 1; }
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
[ -x "$ctast" ] || { echo "sh175: not executable: $ctast" >&2; exit 1; }

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh175.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }

# mkpkg <dir>: a package tree with a crafted a.txt (+ optional split b.txt).
mkpkg() {
    d=$1
    mkdir -p "$d" || return 1
    printf 'name = victim\npublisher = acme\nversion = 0.1.0\nns-root = .\n' >"$d/ct.pkg"
    if [ "$2" = split ]; then
        printf 'hello\n' >"$d/a.txt"
        printf 'BBBB' >"$d/b.txt"
    else
        printf 'hello\nb.txt\n0fBBBB' >"$d/a.txt"
    fi
    return 0
}

mkrepo() { # <dir>
    ( cd "$1" || exit 1
      git init -q
      git add -A
      git -c user.email=sh175@test -c user.name=sh175 commit -qm one
      git tag v0.1.0 )
}

# digest_of <tree> <label>: install a local tree in a throwaway project and
# print the lock digest it produced.
digest_of() {
    d="$work/dg.$2"
    mkdir -p "$d/home" "$d/proj" || return 1
    printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"
    ( cd "$d/proj" && HOME="$d/home" CT_HOME="$d/home" \
        "$ctast" get "$1" >"$d/out" 2>"$d/err" ) || {
        sed 's/^/    /' "$d/err" >&2
        return 1
    }
    awk 'NR>1 { print $NF; exit }' "$d/proj/ct.lock"
}

mkdir -p "$work/orig" "$work/split" "$work/home" "$work/proj" || exit 1
mkpkg "$work/orig" orig || exit 1
mkpkg "$work/split" split || exit 1
mkrepo "$work/orig" || exit 1
mkrepo "$work/split" || exit 1

echo "== SH-175: split/merge collision =="
d_orig=$(digest_of "$work/orig" orig) || { echo "  FAIL  cannot digest the original tree" >&2; exit 1; }
d_split=$(digest_of "$work/split" split) || { echo "  FAIL  cannot digest the split tree" >&2; exit 1; }
case "$d_orig" in
    sha256v2:*) ok "the tree digest is versioned (sha256v2:)" ;;
    *) bad "digest prefix" "expected sha256v2:, got '$d_orig'" ;;
esac
if [ "$d_orig" != "$d_split" ]; then
    ok "splitting one crafted file changes the tree digest"
else
    bad "split collision" "both trees digest to $d_orig"
fi

# The index publishes the original digest but points at the split tree.
idx="$work/index"
printf 'victim 0.1.0 acme file://%s v0.1.0 %s\n' "$work/split" "$d_orig" >"$idx"
mkdir -p "$work/i.proj" "$work/i.home"
printf 'name = demo\nversion = 0.1.0\n' >"$work/i.proj/ct.pkg"
if ( cd "$work/i.proj" && HOME="$work/i.home" CT_HOME="$work/i.home" \
        "$ctast" get --index "$idx" acme/victim >"$work/i.out" 2>"$work/i.err" ); then
    bad "ct get --index" "the split tree passed the original index digest"
else
    if grep -Fq "does not match the pinned digest" "$work/i.err"; then
        ok "ct get --index rejects the split tree"
    else
        bad "ct get --index" "wrong diagnostic: $(cat "$work/i.err")"
    fi
fi

# Install the original through the index, then replace the store with the split
# bytes. The v1 digest accepted that swap; the v2 digest must not.
idx_good="$work/index.good"
printf 'victim 0.1.0 acme file://%s v0.1.0 %s\n' "$work/orig" "$d_orig" >"$idx_good"
mkdir -p "$work/v.proj" "$work/v.home"
printf 'name = demo\nversion = 0.1.0\n' >"$work/v.proj/ct.pkg"
printf 'int main(void) { return 0; }\n' >"$work/v.proj/main.ct"
if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
        "$ctast" get --index "$idx_good" acme/victim >"$work/v.out" 2>"$work/v.err" ); then
    ok "the original tree installs through its own index row"
else
    bad "index control" "$(cat "$work/v.err")"
fi
store="$work/v.home/pkg/acme/victim/0.1.0"
if [ -d "$store" ]; then
    printf 'hello\n' >"$store/a.txt"
    printf 'BBBB' >"$store/b.txt"
    if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
            "$ctast" verify >"$work/vf.out" 2>"$work/vf.err" ); then
        bad "ct verify" "a split store passed verify"
    elif grep -Fq "does not match ct.lock" "$work/vf.err"; then
        ok "ct verify rejects the split store"
    else
        bad "ct verify" "wrong diagnostic: $(cat "$work/vf.err")"
    fi
    if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
            "$ctast" build main.ct -o "$work/v.proj/app" --locked \
            >"$work/bl.out" 2>"$work/bl.err" ); then
        bad "ct build --locked" "a split store passed --locked"
    elif grep -Fq "does not match ct.lock" "$work/bl.err"; then
        ok "ct build --locked rejects the split store"
    else
        bad "ct build --locked" "wrong diagnostic: $(cat "$work/bl.err")"
    fi
else
    bad "store fixture" "the control install left no store at $store"
fi

echo "== SH-175: legacy sha256: is readable but not trusted =="
# Rewrite the lock's digest to a syntactically valid legacy v1 value; verify
# must name it as legacy and point at the one-time migration.
legacy_lock="$work/v.proj/ct.lock"
awk 'NR==1 { print; next } { $NF="sha256:0000000000000000000000000000000000000000000000000000000000000000"; print }' \
    "$legacy_lock" >"$legacy_lock.tmp" && mv "$legacy_lock.tmp" "$legacy_lock"
if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
        "$ctast" verify >"$work/lv.out" 2>"$work/lv.err" ); then
    bad "legacy lock" "a legacy sha256: lock was silently trusted"
elif grep -Fq "legacy" "$work/lv.err" && grep -Fq "migrate" "$work/lv.err"; then
    ok "ct verify names the legacy lock and the migration"
else
    bad "legacy lock diagnostic" "$(cat "$work/lv.err")"
fi

# Restore the original store (the split swap above) before migrating.
if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
        "$ctast" migrate >"$work/m.out" 2>"$work/m.err" ); then
    if awk 'NR>1 { print $NF; exit }' "$legacy_lock" | grep -Eq '^sha256v2:[0-9a-f]{64}$'; then
        ok "ct migrate re-pins a legacy v2 lock as sha256v2:"
    else
        bad "ct migrate output" "lock digest is still $(awk 'NR>1 { print $NF; exit }' "$legacy_lock")"
    fi
    if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
            "$ctast" verify >"$work/mv.out" 2>"$work/mv.err" ); then
        ok "ct verify accepts the migrated lock"
    else
        bad "ct verify after migrate" "$(cat "$work/mv.err")"
    fi
else
    bad "ct migrate" "$(cat "$work/m.err")"
fi

# Index rows: a legacy digest must be reported, not silently consumed.
legacy_idx="$work/legacy.index"
printf 'victim 0.1.0 acme file://%s v0.1.0 sha256:0000000000000000000000000000000000000000000000000000000000000000\n' \
    "$work/orig" >"$legacy_idx"
if ( cd "$work/v.proj" && HOME="$work/v.home" CT_HOME="$work/v.home" \
        "$ctast" index verify "$legacy_idx" >"$work/li.out" 2>"$work/li.err" ); then
    bad "legacy index" "a legacy sha256: index row was reported legal"
elif grep -Fq "legacy" "$work/li.out"; then
    ok "ct index verify names the legacy digest"
else
    bad "legacy index diagnostic" "$(cat "$work/li.out" "$work/li.err")"
fi
mkdir -p "$work/li.proj" "$work/li.home"
printf 'name = demo\nversion = 0.1.0\n' >"$work/li.proj/ct.pkg"
if ( cd "$work/li.proj" && HOME="$work/li.home" CT_HOME="$work/li.home" \
        "$ctast" get --index "$legacy_idx" acme/victim >"$work/li2.out" 2>"$work/li2.err" ); then
    bad "ct get legacy index" "a legacy sha256: index row was consumed"
elif grep -Fq "legacy" "$work/li2.err"; then
    ok "ct get --index refuses the legacy index row"
else
    bad "ct get legacy index diagnostic" "$(cat "$work/li2.err")"
fi

echo "== SH-175: tree-record shape negatives =="
# A small CT harness calls the same public validator the walk uses. It covers
# an empty path, a duplicate sorted path and an over-TEXT_LIMIT path, none of
# which a filesystem can materialise.
mkdir -p "$work/uc" || exit 1
( cd "$work" && CT_CORE_DIR="$root/lib/core" "$ctast" build --emit-c \
    -I "$root/selfhost/ct-ast" "$root/test/pkg/sh175_paths.ct" \
    -o "$work/uc" >"$work/u.build" 2>&1 )
if [ $? -eq 0 ] && cc -std=c99 -Wall -Wextra -D_DEFAULT_SOURCE \
        -I "$work/uc" -I "$root/selfhost/ct-ast/pkg" -I "$root/lib/core" \
        "$work"/uc/*.c -o "$work/sh175_paths" >>"$work/u.build" 2>&1; then
    if "$work/sh175_paths" >"$work/u.out" 2>"$work/u.err"; then
        ok "record-shape negatives (empty/duplicate/oversized) are rejected"
    else
        bad "record-shape negatives" "$(cat "$work/u.out" "$work/u.err")"
    fi
else
    bad "record-shape harness" "$(tail -n 3 "$work/u.build" | tr '\n' ' ')"
fi

echo
printf 'sh175: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
