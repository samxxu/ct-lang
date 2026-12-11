#!/usr/bin/env sh
# PH-77-S1 (PKG-27 follow-up): a bare name falls back to CT_REGISTRY.
#
# PH-77 removed the built-in official pin table and, with it, every name-only
# resolver. A bare name must still fall back to `CT_REGISTRY` (default
# `https://github.com/ct-pkg`, so `std` -> `https://github.com/ct-pkg/std`);
# a `publisher/name` still needs an explicit index, and a URL / local directory
# keeps its own resolver. An unreachable registry must fail with a diagnostic
# and write no lock rather than claim success.
#
# Usage: sh test/ast/p77_bare.sh <ct-ast>
set -u
ctast=${1:?usage: p77_bare.sh <ct-ast>}
# Probes cd into throwaway projects, so pin the compiler down absolutely.
ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast")
work=$(mktemp -d "${TMPDIR:-/tmp}/p77bare.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p77/bare: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if ! command -v git >/dev/null 2>&1; then
    echo "FAIL p77/bare: git is required for the offline fixtures" >&2
    exit 1
fi

mkrepo() { # <dir> <name> <publisher> <version> <tag>
    mkdir -p "$1"
    (
        cd "$1" || exit 1
        git init -q
        printf 'name = %s\npublisher = %s\nversion = %s\nns-root = .\n' \
            "$2" "$3" "$4" >ct.pkg
        printf 'pub int %s_value(void);\nint %s_value(void) { return 1; }\n' \
            "$2" "$2" >"$2.c"
        git add -A
        git -c user.email=p77@test -c user.name=p77 commit -qm one
        git tag "$5"
    )
}

digest_of() { # <dir> -> sha256v2:... of its tree
    d="$work/dig.$$.$(basename "$1")"
    mkdir -p "$d/home" "$d/proj"
    printf 'name = demo\nversion = 0.1.0\n' >"$d/proj/ct.pkg"
    ( cd "$d/proj" && HOME="$d/home" CT_HOME="$d/home" "$ctast" get "$1" \
        >/dev/null 2>&1 ) || return 1
    awk 'NR>1 { print $NF }' "$d/proj/ct.lock" | tail -1
}

proj() { # <dir> [dep]
    mkdir -p "$1"
    printf 'name = demo\nversion = 0.1.0\n%s\n' "${2:-}" >"$1/ct.pkg"
}

mkrepo "$work/repo_off" std ct 0.20.0 v0.20.0 || exit 1
mkrepo "$work/repo_acme" std acme 0.9.9 v0.9.9 || exit 1
mkrepo "$work/repo_hal" hal acme 0.2.0 v0.2.0 || exit 1
# The registry layout `CT_REGISTRY=<root>` expects is `<root>/<name>`.
mkrepo "$work/official/std" std ct 0.20.0 v0.20.0 || exit 1
mkrepo "$work/mirror/std" std ct 0.21.0 v0.21.0 || exit 1
mkdir -p "$work/empty" || exit 1
d_off=$(digest_of "$work/repo_off") || { echo "FAIL p77/bare: cannot digest the official fixture" >&2; exit 1; }
d_acme=$(digest_of "$work/repo_acme") || { echo "FAIL p77/bare: cannot digest the acme fixture" >&2; exit 1; }
d_hal=$(digest_of "$work/repo_hal") || { echo "FAIL p77/bare: cannot digest the hal fixture" >&2; exit 1; }
cat >"$work/index" <<EOF
std 0.20.0 ct file://$work/repo_off v0.20.0 $d_off
std 0.9.9 acme file://$work/repo_acme v0.9.9 $d_acme
hal 0.2.0 acme file://$work/repo_hal v0.2.0 $d_hal
EOF

# --- E77-3a: a bare name falls back to CT_REGISTRY -------------------------
mkdir -p "$work/h1" "$work/p1"
proj "$work/p1"
( cd "$work/p1" && env -u CT_INDEX HOME="$work/h1" CT_HOME="$work/h1" \
    CT_REGISTRY="file://$work/official" \
    "$ctast" get std >"$work/a.out" 2>"$work/a.err" )
if [ $? -eq 0 ] \
   && grep -Eq '^ct/std 0\.20\.0 git file://.*/official/std [0-9a-f]{40} \. sha256v2:[0-9a-f]{64}$' \
        "$work/p1/ct.lock" \
   && [ -f "$work/h1/pkg/ct/std/0.20.0/ct.pkg" ]; then
    ok "bare std resolves through CT_REGISTRY"
else
    bad "bare std through CT_REGISTRY" "$(cat "$work/a.err"; cat "$work/p1/ct.lock" 2>/dev/null)"
fi
if [ -d "$work/h1/.cache/ct-pkg/ct/std/.git" ]; then
    ok "the bare registry name caches under the official publisher ct"
else
    bad "bare std cache" "expected $work/h1/.cache/ct-pkg/ct/std/.git"
fi

# --- a mirror CT_REGISTRY changes the source ------------------------------
mkdir -p "$work/h7" "$work/p7"
proj "$work/p7"
( cd "$work/p7" && env -u CT_INDEX HOME="$work/h7" CT_HOME="$work/h7" \
    CT_REGISTRY="file://$work/mirror" \
    "$ctast" get std >"$work/m.out" 2>"$work/m.err" )
if [ $? -eq 0 ] \
   && grep -Eq '^ct/std 0\.21\.0 git file://.*/mirror/std ' "$work/p7/ct.lock" \
   && [ -f "$work/h7/pkg/ct/std/0.21.0/ct.pkg" ]; then
    ok "a mirror CT_REGISTRY changes the resolved source"
else
    bad "mirror CT_REGISTRY" "$(cat "$work/m.err"; cat "$work/p7/ct.lock" 2>/dev/null)"
fi

# --- E77-3b: a qualified third party is reachable through the index --------
mkdir -p "$work/h2" "$work/p2"
proj "$work/p2"
( cd "$work/p2" && HOME="$work/h2" CT_HOME="$work/h2" \
    "$ctast" get --index "$work/index" acme/std >"$work/b.out" 2>"$work/b.err" )
if [ $? -eq 0 ] \
   && grep -q '^acme/std 0\.9\.9 git ' "$work/p2/ct.lock" \
   && [ -f "$work/h2/pkg/acme/std/0.9.9/ct.pkg" ]; then
    ok "ct get acme/std stores the third-party identity"
else
    bad "ct get acme/std" "$(cat "$work/b.err"; cat "$work/p2/ct.lock" 2>/dev/null)"
fi

# --- a bare name whose registry source is missing fails hard --------------
mkdir -p "$work/h3" "$work/p3"
proj "$work/p3"
if ( cd "$work/p3" && env -u CT_INDEX HOME="$work/h3" CT_HOME="$work/h3" \
        CT_REGISTRY="file://$work/empty" \
        "$ctast" get hal >"$work/c.out" 2>"$work/c.err" ); then
    bad "bare hal" "a missing registry source reported success"
elif grep -Fq "git clone of 'file://$work/empty/hal' failed" "$work/c.err"; then
    ok "a missing registry source fails with a deterministic diagnostic"
else
    bad "bare hal" "$(cat "$work/c.err")"
fi
[ -f "$work/p3/ct.lock" ] && bad "bare hal lock" "a failed get wrote ct.lock"

# --- a qualified third party is not a new bare name ------------------------
mkdir -p "$work/h4" "$work/p4"
proj "$work/p4"
if ( cd "$work/p4" && HOME="$work/h4" CT_HOME="$work/h4" \
        "$ctast" get --index "$work/index" acme/hal >"$work/d.out" 2>"$work/d.err" ) \
   && grep -q '^acme/hal 0\.2\.0 git ' "$work/p4/ct.lock"; then
    ok "ct get acme/hal uses the index"
else
    bad "ct get acme/hal" "$(cat "$work/d.err"; cat "$work/p4/ct.lock" 2>/dev/null)"
fi

# --- a qualified name without an index asks for one ------------------------
mkdir -p "$work/h5" "$work/p5"
proj "$work/p5"
if ( cd "$work/p5" && HOME="$work/h5" CT_HOME="$work/h5" \
        "$ctast" get ct/hal >"$work/e.out" 2>"$work/e.err" ); then
    bad "ct get ct/hal" "expected a non-zero exit"
elif grep -Fq "no built-in official pins" "$work/e.err" \
     && grep -Fq "ct get --index <file> ct/hal" "$work/e.err"; then
    ok "ct/hal is not pinned and asks for an index"
else
    bad "ct get ct/hal" "$(cat "$work/e.err")"
fi

# --- the official spelling is no exception: it needs an index too ----------
mkdir -p "$work/h6" "$work/p6"
proj "$work/p6"
if ( cd "$work/p6" && HOME="$work/h6" CT_HOME="$work/h6" \
        "$ctast" get ct/std@0.20.0 >"$work/f.out" 2>"$work/f.err" ); then
    bad "ct get ct/std@0.20.0" "a qualified official name resolved without an index"
elif grep -Fq "no built-in official pins" "$work/f.err" \
     && grep -Fq "ct get --index <file> ct/std" "$work/f.err"; then
    ok "ct/std@0.20.0 without an index is refused with guidance"
else
    bad "ct get ct/std@0.20.0" "$(cat "$work/f.err")"
fi

# --- a bare name with a range keeps the range -----------------------------
mkdir -p "$work/h8" "$work/p8"
proj "$work/p8"
if ( cd "$work/p8" && env -u CT_INDEX HOME="$work/h8" CT_HOME="$work/h8" \
        CT_REGISTRY="file://$work/official" \
        "$ctast" get std@0.3.2 >"$work/g.out" 2>"$work/g.err" ); then
    bad "ct get std@0.3.2" "a bare name with an unsatisfied range was accepted"
elif grep -Fq "no tag of 'std' satisfies '0.3.2'" "$work/g.err"; then
    ok "a bare name with a range keeps the registry tag selection"
else
    bad "ct get std@0.3.2" "$(cat "$work/g.err")"
fi

# --- E77-1 shape: an index row lands on ct/std and its store --------------
mkdir -p "$work/h9" "$work/p9"
proj "$work/p9"
if ( cd "$work/p9" && HOME="$work/h9" CT_HOME="$work/h9" \
        "$ctast" get --index "$work/index" ct/std@0.20.0 >"$work/i.out" 2>"$work/i.err" ) \
   && grep -Eq '^ct/std 0\.20\.0 git ' "$work/p9/ct.lock" \
   && [ -f "$work/h9/pkg/ct/std/0.20.0/ct.pkg" ]; then
    ok "ct/std locks as ct/std and stores under pkg/ct/std/<ver>"
else
    bad "ct/std identity" "$(cat "$work/i.err"; cat "$work/p9/ct.lock" 2>/dev/null)"
fi

[ "$fail" -eq 0 ] || exit 1
echo "OK p77/bare (bare name via CT_REGISTRY, index-only qualified resolution)"
