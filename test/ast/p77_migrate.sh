#!/bin/sh
# PH-77-S3 (post-pin): a legacy `std/std` lock is reported, never migrated.
# This build ships no official pin table, so `ct update` stays offline and
# refuses to rewrite the legacy row; `ct verify` only warns about the legacy
# publisher, and `ct install` / `ct build` never rewrite the lock.
#
# Usage: sh test/ast/p77_migrate.sh <ct-ast>
set -u
ctast=${1:?usage: p77_migrate.sh <ct-ast>}
ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast")
work=$(mktemp -d "${TMPDIR:-/tmp}/p77mig.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p77/migrate: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if ! command -v git >/dev/null 2>&1; then
    echo "FAIL p77/migrate: git is required for the fixtures" >&2
    exit 1
fi

digest_of() {
    d="$work/dig.$$.$(basename "$1")"
    mkdir -p "$d/home" "$d/proj"
    printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"
    ( cd "$d/proj" && HOME="$d/home" CT_HOME="$d/home" "$ctast" get "$1" \
        >/dev/null 2>&1 ) || return 1
    awk 'NR>1 { print $NF }' "$d/proj/ct.lock" | tail -1
}

mkrepo() { # <dir> <publisher> <version> <tag>
    mkdir -p "$1"
    (
        cd "$1" || exit 1
        git init -q
        printf 'name = std\npublisher = %s\nversion = %s\nns-root = .\n' "$2" "$3" >ct.pkg
        mkdir -p std
        printf 'pub int add(int a, int b);\nint add(int a, int b) { return a + b; }\n' >std/math.h.ct
        git add -A
        git -c user.email=p77@test -c user.name=p77 commit -qm one
        git tag "$4"
    )
}

mkrepo "$work/old" std 0.3.2 v0.3.2 || exit 1
mkrepo "$work/new" ct 0.20.0 v0.20.0 || exit 1
d_old=$(digest_of "$work/old") || { echo "FAIL p77/migrate: cannot digest the old fixture" >&2; exit 1; }
d_new=$(digest_of "$work/new") || { echo "FAIL p77/migrate: cannot digest the new fixture" >&2; exit 1; }
printf 'std 0.3.2 std file://%s v0.3.2 %s\n' "$work/old" "$d_old" >"$work/old.index"
printf 'std 0.20.0 ct file://%s v0.20.0 %s\n' "$work/new" "$d_new" >"$work/new.index"

# A project that pinned the old official identity through the old index.
mkdir -p "$work/home" "$work/proj"
printf 'name = demo\nversion = 0.1.0\ndep = std@>=0.3.2\n' >"$work/proj/ct.pkg"
printf 'import std::math;\nint main(void) { return add(1, 2) == 3 ? 0 : 1; }\n' >"$work/proj/main.ct"
( cd "$work/proj" && HOME="$work/home" CT_HOME="$work/home" \
    "$ctast" get --index "$work/old.index" std/std >/dev/null 2>"$work/seed.err" ) \
    || { echo "FAIL p77/migrate: cannot seed the legacy lock: $(cat "$work/seed.err")" >&2; exit 1; }

# --- ct verify warns, does not fail ---------------------------------------
( cd "$work/proj" && HOME="$work/home" CT_HOME="$work/home" \
    "$ctast" verify >"$work/v1.out" 2>"$work/v1.err" )
if [ $? -eq 0 ] && grep -Fq "legacy publisher 'std'" "$work/v1.err" \
   && grep -Fq "verified 1 package(s)" "$work/v1.out"; then
    ok "ct verify only warns on the legacy publisher"
else
    bad "ct verify legacy" "$(cat "$work/v1.out" "$work/v1.err")"
fi

# --- the old lock still builds offline ------------------------------------
if ( cd "$work/proj" && HOME="$work/home" CT_HOME="$work/home" \
        "$ctast" build main.ct -o app_old >"$work/b1.out" 2>"$work/b1.err" ) \
   && [ -x "$work/proj/app_old" ]; then
    ok "the legacy lock and store still build offline"
else
    bad "legacy build" "$(cat "$work/b1.err")"
fi
cp "$work/proj/ct.lock" "$work/lock.before"

# --- ct install never rewrites the lock -----------------------------------
( cd "$work/proj" && HOME="$work/home" CT_HOME="$work/home" \
    "$ctast" install >"$work/i1.out" 2>"$work/i1.err" )
if cmp -s "$work/lock.before" "$work/proj/ct.lock"; then
    ok "ct install leaves the legacy lock byte-identical"
else
    bad "ct install lock" "$(diff "$work/lock.before" "$work/proj/ct.lock" | head -4)"
fi

# --- ct update refuses to migrate ------------------------------------------
if ( cd "$work/proj" && HOME="$work/home" CT_HOME="$work/home" \
        CT_INDEX="$work/new.index" "$ctast" update >"$work/u.out" 2>"$work/u.err" ); then
    bad "ct update on a legacy lock" "a legacy std/std row was migrated"
elif grep -Fq "legacy 'std/std' row" "$work/u.err" \
     && grep -Fq "no built-in official pin to migrate it from" "$work/u.err"; then
    ok "ct update reports the legacy row and does not migrate"
else
    bad "legacy update diagnostic" "$(cat "$work/u.out" "$work/u.err")"
fi
if cmp -s "$work/lock.before" "$work/proj/ct.lock"; then
    ok "ct update leaves the legacy lock byte-identical"
else
    bad "legacy lock after update" "$(diff "$work/lock.before" "$work/proj/ct.lock" | head -4)"
fi
if [ ! -f "$work/home/pkg/ct/std/0.20.0/ct.pkg" ]; then
    ok "ct update fetched nothing from the index"
else
    bad "update fetched an index row" "$(find "$work/home/pkg/ct" -type f 2>/dev/null | head -4)"
fi

# --- a lock carrying both identities is refused, not silently doubled -----
mkdir -p "$work/dual" "$work/seed2"
printf 'name = demo\nversion = 0.1.0\n' >"$work/dual/ct.pkg"
printf 'name = demo\nversion = 0.1.0\n' >"$work/seed2/ct.pkg"
# seed a syntactically valid `ct/std` row from the explicit index, without
# touching the project above
if ( cd "$work/seed2" && HOME="$work/home" CT_HOME="$work/home" \
        "$ctast" get --index "$work/new.index" ct/std >/dev/null 2>&1 ); then
    {
        printf '# ct-lock 2\n'
        grep '^std/std ' "$work/lock.before"
        grep '^ct/std ' "$work/seed2/ct.lock"
    } >"$work/dual/ct.lock"
    if ( cd "$work/dual" && HOME="$work/home" CT_HOME="$work/home" \
            CT_INDEX="$work/new.index" "$ctast" update >"$work/d.out" 2>"$work/d.err" ); then
        bad "dual identity" "a lock with both identities was accepted"
    elif grep -Fq "pins both 'std/std' and 'ct/std'" "$work/d.err"; then
        ok "a lock with both identities is refused"
    else
        bad "dual identity" "$(cat "$work/d.err")"
    fi
else
    bad "dual identity fixture" "cannot seed the ct/std row from the index"
fi

# --- ct get refuses to merge a second identity beside the legacy row ------
mkdir -p "$work/getproj"
printf 'name = demo\nversion = 0.1.0\n' >"$work/getproj/ct.pkg"
cp "$work/lock.before" "$work/getproj/ct.lock"
if ( cd "$work/getproj" && HOME="$work/home" CT_HOME="$work/home" \
        "$ctast" get --index "$work/new.index" ct/std >"$work/g.out" 2>"$work/g.err" ); then
    bad "ct get on a legacy lock" "a second official identity was merged in"
elif grep -Fq "remove that row before adding 'ct/std'" "$work/g.err"; then
    ok "ct get refuses to double-write and asks for the stale row to go"
else
    bad "ct get on a legacy lock" "$(cat "$work/g.err")"
fi

[ "$fail" -eq 0 ] || exit 1
echo "OK p77/migrate (std/std reported, no migration, lock never rewritten by install/build)"
