#!/bin/sh
#
# seed-ct.sh - the one build path for ct-ast after the v1-PH-0 seed cutover.
#
# D-022 / S2b. `bootstrap/ct-ast` is the C that the shipped ct-ast emits for
# itself. The L1/L2 chain predates ADT/`match`, so it can no longer compile
# `selfhost/ct-ast/**`; every harness that needs the current compiler must
# compile the seed instead. L1/L2 stay only as the regression oracle of gates
# 2/3/4/5 (they still build themselves), never as ct-ast's build path.
#
# Usage:
#   sh selfhost/seed-ct.sh build  <out-binary>   compile the seed warning-free
#   sh selfhost/seed-ct.sh astsrc <out-dir>      materialise the seed C tree
#   sh selfhost/seed-ct.sh exists                exit 0 when the seed is present
#
# Environment:
#   CC            C compiler (default cc)
#   CFLAGS        compiler flags (default -Wall -Wextra -std=c99)
#   SEED_CT_ROOT  tree to read bootstrap/ct-ast from (default: this repo)
#
# `astsrc` copies the seed rather than re-emitting it: gate 13 proves the seed
# is a fixpoint of `build --emit-c`, so the bytes are the same and a second
# compiler build buys nothing. `.ctcache/` is a rebuild accelerator and not
# seed content.
#
# SH-157: both commands first validate the seed through selfhost/seed-files.sh
# (regular files only, no hidden/extra entry, manifest digests) and then use
# the explicit verified list. A shell glob would follow a symbolic link and
# silently skip a dot file, which is exactly the backdoor this closed.
set -u

scriptdir=$(cd "$(dirname "$0")" && pwd)
root="${SEED_CT_ROOT:-$(cd "$scriptdir/.." && pwd)}"
seed="$root/bootstrap/ct-ast"
manifest="$root/bootstrap/MANIFEST.sha256"
CC="${CC:-cc}"
# The seed uses POSIX `lstat`; strict -std=c99 hides it on glibc unless the
# default POSIX/BSD declarations are requested explicitly. macOS/BSD ignore it.
CFLAGS="${CFLAGS:--Wall -Wextra -std=c99} -D_DEFAULT_SOURCE"

die() { printf 'seed-ct: error: %s\n' "$*" >&2; exit 1; }

# The validator is read from this script's tree, not from SEED_CT_ROOT: a
# caller may point SEED_CT_ROOT at an older checkout that predates it.
. "$scriptdir/seed-files.sh" || die "cannot load selfhost/seed-files.sh"

[ -d "$seed" ] || die "the frozen seed is missing: $seed (run: bash selfhost/gen-seed.sh)"

# seed_list: validate the directory and the manifest, then print the explicit
# `.c` list as separate words in `seed_c_files`. Nothing is compiled otherwise.
validate_seed() {
    seed_names_verified=$(seed_verify "$root" "bootstrap/ct-ast" "$manifest" 2>&1) \
        || die "refusing an untrusted seed: $seed_names_verified"
    seed_c_files=
    for seed_n in $seed_names_verified; do
        case $seed_n in
            *.c) seed_c_files="$seed_c_files $seed/$seed_n" ;;
        esac
    done
    [ -n "$seed_c_files" ] || die "the frozen seed holds no .c files: $seed"
}

cmd=${1:-}
case "$cmd" in
    build)
        out=${2:-}
        [ -n "$out" ] || die "usage: seed-ct.sh build <out-binary>"
        validate_seed
        # shellcheck disable=SC2086
        "$CC" $CFLAGS -I "$seed" $seed_c_files -o "$out" || die "the seed did not build"
        ;;
    astsrc)
        out=${2:-}
        [ -n "$out" ] || die "usage: seed-ct.sh astsrc <out-dir>"
        case "$out" in /|"") die "refusing to replace '$out'" ;; esac
        validate_seed
        rm -rf "$out"
        mkdir -p "$out" || die "cannot create $out"
        for seed_n in $seed_names_verified; do
            cp "$seed/$seed_n" "$out/$seed_n" || die "cannot copy $seed/$seed_n"
        done
        ;;
    exists)
        seed_verify "$root" "bootstrap/ct-ast" "$manifest" >/dev/null 2>&1 || exit 1
        exit 0
        ;;
    *)
        printf 'usage: %s {build <out-binary>|astsrc <out-dir>|exists}\n' "$0" >&2
        exit 2
        ;;
esac
