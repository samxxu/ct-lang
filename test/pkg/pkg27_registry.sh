#!/usr/bin/env bash
# PKG-27: a bare name falls back to CT_REGISTRY (default https://github.com/ct-pkg).
#
# PH-77 removed every name-only resolver, including the `CT_REGISTRY` fallback
# that `pkgo_git_url` still implements; `ct get std` died in `pkgo_get_spec`
# before the registry URL was ever built. This probe pins the restored routing
# and its boundaries:
#   A1  `ct get std` with CT_REGISTRY=<file-url> stores ct/std/<ver> and locks
#       the `<registry>/std` source;
#   A2  another CT_REGISTRY changes the source, and the cache key carries the
#       default publisher `ct` (`~/.cache/ct-pkg/ct/std`, not `.../std`);
#   A3  a bare name with a range still picks a tag from the registry;
#   A4  `ct get ct/std` without an index keeps its explicit-index error;
#   A5  an explicit URL and a local directory keep their old routing;
#   A6  a registry that cannot be reached fails before ct.lock is written and
#       leaves an existing lock byte-identical;
#   A7  with no CT_REGISTRY, the URL handed to git is exactly
#       https://github.com/ct-pkg/std (a stub git records argv and fails) and
#       the failure is reported, never faked as success.
#
# Everything is staged under mktemp -d and the fixtures are local git repos, so
# the probe needs no network and never writes the worktree. `CT_AST` is
# required; a missing binary is an explicit failure, never a skip (D-010-C).
#
# Usage:
#   CT_AST=/path/to/ct-ast bash test/pkg/pkg27_registry.sh

set -u

root="$(cd "$(dirname "$0")/../.." && pwd)"
ct="${CT_AST:-}"

if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    printf 'pkg27-registry: CT_AST must name an executable ct-ast (got %s)\n' \
        "${ct:-<empty>}" >&2
    exit 1
fi
# Cases cd into throwaway projects, so pin the compiler down absolutely.
ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct")

work="$(mktemp -d "${TMPDIR:-/tmp}/ct-pkg27reg.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if ! command -v git >/dev/null 2>&1; then
    printf 'pkg27-registry: FAIL (git is required for the offline fixtures)\n' >&2
    exit 1
fi

home="$work/home1"
cthome="$work/cthome1"
mkdir -p "$home" "$cthome" "$work/home2" "$work/cthome2" "$work/home6" "$work/cthome6" \
    "$work/home7" "$work/cthome7" \
    "$work/repos" "$work/official" "$work/mirror" "$work/urlrepo" || exit 1

fail=0
ok()  { printf '  ok    %s\n' "$*"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s\n' "$*"; }

# One fixture repo: name/publisher/version, one source file, one tag.
mkrepo() { # <dir> <name> <publisher> <version> <tag> <value>
    mkdir -p "$1" || exit 1
    (
        cd "$1" || exit 1
        git init -q
        printf 'name = %s\npublisher = %s\nversion = %s\nns-root = .\n' \
            "$2" "$3" "$4" >ct.pkg
        printf 'int %s_value(void) { return %s; }\n' "$2" "$6" >"$2.c"
        git add -A
        git -c user.email=pkg27@test -c user.name=pkg27 commit -qm one
        git tag "$5"
    )
}

mkrepo "$work/official/std" std ct 0.20.0 v0.20.0 20
mkrepo "$work/official/other" other ct 0.20.0 v0.20.0 21
mkrepo "$work/mirror/std" std ct 0.21.0 v0.21.0 22
mkrepo "$work/urlrepo/extra" extra ct 0.1.0 v0.1.0 7
mkrepo "$work/repos/local" local ct 0.1.0 v0.1.0 9

# A project per case; one shared HOME/CT_HOME keeps the store readable across
# cases while each ct.lock stays isolated.
for n in 1 2 3 4 5 6 7; do
    mkdir -p "$work/p$n" || exit 1
    printf 'name = demo\nversion = 0.1.0\n' >"$work/p$n/ct.pkg"
done

# run_get <project> <registry-or-empty> <args...>
run_get() {
    p=$1
    reg=$2
    shift 2
    if [ -n "$reg" ]; then
        ( cd "$p" || exit 1
          env -u CT_INDEX CT_REGISTRY="$reg" HOME="$home" CT_HOME="$cthome" \
              GIT_TERMINAL_PROMPT=0 GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file \
              "$ct" "$@" )
    else
        ( cd "$p" || exit 1
          env -u CT_INDEX -u CT_REGISTRY HOME="$home" CT_HOME="$cthome" \
              GIT_TERMINAL_PROMPT=0 GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file \
              "$ct" "$@" )
    fi
}

lock_row() { # <project> <identity>
    [ -f "$1/ct.lock" ] || return 0
    grep "^$2 " "$1/ct.lock" 2>/dev/null | head -1
}

printf 'ct: %s\n' "$ct"

# --- A1: a bare name resolves through the registry ------------------------
if run_get "$work/p1" "file://$work/official" get std \
        >"$work/a1.out" 2>"$work/a1.err"; then
    ok "ct get std with CT_REGISTRY exits 0"
else
    bad "ct get std with CT_REGISTRY" "non-zero exit: $(cat "$work/a1.err")"
fi
if [ -f "$cthome/pkg/ct/std/0.20.0/ct.pkg" ]; then
    ok "the registry source lands in the store as ct/std/0.20.0"
else
    bad "registry store" "missing $cthome/pkg/ct/std/0.20.0/ct.pkg"
fi
if grep -Eq "^ct/std 0\.20\.0 git file://.*/official/std [0-9a-f]{40} \. sha256v2:[0-9a-f]{64}$" \
        "$work/p1/ct.lock" 2>/dev/null; then
    ok "ct.lock pins ct/std 0.20.0 to the registry source"
else
    bad "registry lock" "unexpected row: $(lock_row "$work/p1" ct/std)"
fi

# --- A2: a mirror registry changes the source -----------------------------
# A different registry is a different origin; isolate its cache and store so
# the cache-origin guard is not what the case measures.
home="$work/home2"
cthome="$work/cthome2"
if run_get "$work/p2" "file://$work/mirror" get std \
        >"$work/a2.out" 2>"$work/a2.err"; then
    ok "ct get std with a mirror registry exits 0"
else
    bad "ct get std with a mirror registry" "non-zero exit: $(cat "$work/a2.err")"
fi
if grep -Eq "^ct/std 0\.21\.0 git file://.*/mirror/std [0-9a-f]{40} \. sha256v2:[0-9a-f]{64}$" \
        "$work/p2/ct.lock" 2>/dev/null; then
    ok "the mirror registry changes the locked source"
else
    bad "mirror lock" "unexpected row: $(lock_row "$work/p2" ct/std)"
fi
if [ -d "$home/.cache/ct-pkg/ct/std/.git" ]; then
    ok "the bare registry name caches under the official publisher ct"
else
    bad "registry cache" "expected $home/.cache/ct-pkg/ct/std/.git"
fi

# --- A3: a range still selects a tag from the registry --------------------
home="$work/home1"
cthome="$work/cthome1"
if run_get "$work/p3" "file://$work/official" get std@0.20.0 \
        >"$work/a3.out" 2>"$work/a3.err" \
   && grep -q '^ct/std 0\.20\.0 git ' "$work/p3/ct.lock" 2>/dev/null; then
    ok "ct get std@0.20.0 selects the registry tag"
else
    bad "registry range" "$(cat "$work/a3.err"; lock_row "$work/p3" ct/std)"
fi

# --- A4: ct/std without an index keeps the explicit-index error -----------
if run_get "$work/p4" "file://$work/official" get ct/std \
        >"$work/a4.out" 2>"$work/a4.err"; then
    bad "ct/std without an index" "a publisher-qualified name resolved without an index"
elif grep -Fq "no built-in official pins" "$work/a4.err" \
     && grep -Fq "ct get --index <file> ct/std" "$work/a4.err"; then
    ok "ct/std without an index still asks for an index"
else
    bad "ct/std without an index" "$(cat "$work/a4.err")"
fi
[ -f "$work/p4/ct.lock" ] && bad "ct/std refusal" "a refused get wrote ct.lock"

# --- A5a: an explicit URL keeps its routing -------------------------------
if ( cd "$work/p5" || exit 1
     env -u CT_INDEX -u CT_REGISTRY HOME="$home" CT_HOME="$cthome" \
         GIT_TERMINAL_PROMPT=0 GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file \
         GIT_CONFIG_COUNT=1 \
         GIT_CONFIG_KEY_0="url.file://$work/urlrepo/.insteadOf" \
         GIT_CONFIG_VALUE_0="https://pkg27.invalid/" \
         "$ct" get "https://pkg27.invalid/extra@^0.1.0" \
         >"$work/a5.out" 2>"$work/a5.err" ) \
   && grep -Eq "^ct/extra 0\.1\.0 git https://pkg27\.invalid/extra [0-9a-f]{40} \. sha256v2:[0-9a-f]{64}$" \
        "$work/p5/ct.lock" 2>/dev/null; then
    ok "an explicit git URL keeps its own locator"
else
    bad "explicit URL" "$(cat "$work/a5.err"; lock_row "$work/p5" ct/extra)"
fi

# --- A5b: a local directory keeps its routing ----------------------------
if run_get "$work/p5" "file://$work/official" get ../repos/local \
        >"$work/a5b.out" 2>"$work/a5b.err" \
   && grep -q '^ct/local 0\.1\.0 dir ' "$work/p5/ct.lock" 2>/dev/null; then
    ok "a local directory keeps its dir row"
else
    bad "local directory" "$(cat "$work/a5b.err"; lock_row "$work/p5" ct/local)"
fi

# --- A6: an unreachable registry fails before ct.lock --------------------
# p1 already holds a locked response; the failed get may not touch it. A fresh
# cache HOME keeps the cache-origin guard out of the way, so the case measures
# the clone failure itself.
home="$work/home6"
cthome="$work/cthome6"
if [ -f "$work/p1/ct.lock" ]; then
    cp "$work/p1/ct.lock" "$work/lock.before" || exit 1
else
    : >"$work/lock.before"
fi
if run_get "$work/p1" "file://$work/no-such-registry" get std \
        >"$work/a6.out" 2>"$work/a6.err"; then
    bad "unreachable registry" "a missing registry reported success"
elif grep -Fq "git clone of 'file://$work/no-such-registry/std' failed" "$work/a6.err"; then
    ok "an unreachable registry fails with a deterministic diagnostic"
else
    bad "unreachable registry" "wrong diagnostic: $(cat "$work/a6.err")"
fi
if [ -f "$work/p1/ct.lock" ] && cmp -s "$work/p1/ct.lock" "$work/lock.before"; then
    ok "the failed get leaves ct.lock byte-identical"
else
    bad "unreachable registry lock" "ct.lock missing or changed: $(diff "$work/lock.before" "$work/p1/ct.lock" 2>&1 | head -4)"
fi

# --- A7: the default registry is https://github.com/ct-pkg ----------------
# A stub git records the clone argv and fails, so the probe can prove the
# generated URL without a network round-trip and without a fake success.
home="$work/home7"
cthome="$work/cthome7"
mkdir -p "$work/stubbin"
cat >"$work/stubbin/git" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >>"${STUB_LOG:?}"
case "$1" in
    --version) printf 'git version 0.0.0-stub\n'; exit 0 ;;
esac
printf 'stub git: network is disabled\n' >&2
exit 1
STUB
chmod +x "$work/stubbin/git"
: >"$work/stub.log"
if ( cd "$work/p7" || exit 1
     env -u CT_INDEX -u CT_REGISTRY HOME="$home" CT_HOME="$cthome" \
         PATH="$work/stubbin:$PATH" STUB_LOG="$work/stub.log" \
         "$ct" get std >"$work/a7.out" 2>"$work/a7.err" ); then
    bad "default registry" "the stub git failure reported success"
elif grep -Fq "git clone of 'https://github.com/ct-pkg/std' failed" "$work/a7.err" \
     && grep -Fq "clone" "$work/stub.log" \
     && grep -Fq "https://github.com/ct-pkg/std" "$work/stub.log"; then
    ok "no CT_REGISTRY builds https://github.com/ct-pkg/std and reports the failure"
else
    bad "default registry" "stub log: $(cat "$work/stub.log" 2>/dev/null); stderr: $(cat "$work/a7.err")"
fi
[ -f "$work/p7/ct.lock" ] && bad "default registry lock" "a failed get wrote ct.lock"

printf 'pkg27-registry: %d failed\n' "$fail" >&2
[ "$fail" -eq 0 ] || exit 1
