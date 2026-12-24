#!/bin/sh
# ct installer — download a ct source archive from GitHub, build the bundled
# bootstrap seed (bootstrap/ct-ast, the C that ct-ast emits for itself) and
# install the `ct` entry.
#
#   curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/main/install.sh | sh
#   ./install.sh --prefix "$HOME/bin" --version v1.0.0
#
# Requirements: a C compiler (`cc` or `$CC`) and `tar`; `curl` or `wget` for the
# download. Building from a local checkout (no download) works with:
#
#   CT_SOURCE_DIR=. ./install.sh
#
# The old L0 -> L1 -> L2 -> ct-ast walk is not part of installing any more
# (D-022): the seed is compiled directly, so an install needs no ct binary and
# no previous generation. L1/L2 stay in the tree as the regression oracle of
# gates 2/3/4/5, not as a build step here.
#
# License: GPL-3.0-or-later (this script); see LICENSE and LICENSE.EXCEPTION.
# The generated seed under bootstrap/ is not covered by the GPL (LICENSE.EXCEPTION).

set -eu

repo=${CT_REPO:-samxxu/ct-lang}
# O2 (F02a): a release tag or a commit SHA -- never a branch. This default is
# the newest release tag; bump it (and CTC_VERSION) when a release is cut.
ref=${CT_REF:-v1.9.0}
prefix=${CT_PREFIX:-$HOME/.local/bin}
CC=${CC:-cc}
# F02b / O1: the production release key that signs SHA256SUMS, mirrored in
# keys/release.pub. CT_RELEASE_PUBKEY overrides it for local verification.
release_pubkey=${CT_RELEASE_PUBKEY:-'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHtUwnaXVZcO7OvhPTeNWOJTU/zzmyK3xplDzHfMgpBw ct-release'}
signer=${CT_SIGNER:-ct-release}

usage() {
    cat <<EOF
usage: install.sh [-p DIR] [-V REF] [-h]

  -p, --prefix DIR    install directory for the ct binary (default: $prefix)
  -V, --version REF   release tag (vX.Y.Z) or 40-char commit SHA (default: $ref)
      --ref REF       same as --version (alias)
      --no-src        do not keep the installed source tree (also CT_NO_SRC=1)
  -h, --help          show this message

environment:
  CC                C compiler to use (default: cc)
  CT_REPO           GitHub repository (default: $repo)
  CT_REF            same as --version; branches (e.g. main) are refused
  CT_PREFIX         same as --prefix
  CT_SOURCE_DIR     build from this local checkout instead of downloading
  CT_NO_SRC         same as --no-src
  CT_SRC_DIR        directory that holds the kept source trees (default: <prefix>/../share/ct/src)
  CT_ARCHIVE_URL    archive URL override (a file:// URL works offline)
  CT_ARCHIVE_SHA256 expected archive sha256 (instead of the release checksums)
  CT_SHA256SUMS_URL checksums file override (default: the release SHA256SUMS)
  CT_SIG_URL        signature override (default: the release SHA256SUMS.sig)
  CT_RELEASE_PUBKEY allowed signer key override (the repository test key ships here)
  CT_INSECURE_SKIP_VERIFY=1  skip the signature check; local use only, CI must not
EOF
}

no_src=0
while [ $# -gt 0 ]; do
    case $1 in
        --no-src)     no_src=1; shift ;;
        -p|--prefix)  [ $# -ge 2 ] || { echo "install.sh: error: '$1' needs an argument" >&2; exit 1; }
                      prefix=$2; shift 2 ;;
        -V|--version|--ref)
                      [ $# -ge 2 ] || { echo "install.sh: error: '$1' needs an argument" >&2; exit 1; }
                      ref=$2; shift 2 ;;
        -h|--help)    usage; exit 0 ;;
        *)            echo "install.sh: error: unknown argument '$1'" >&2; usage >&2; exit 1 ;;
    esac
done
if [ "${CT_NO_SRC:-}" = 1 ]; then
    no_src=1
fi

say()  { printf '==> %s\n' "$*"; }
warn() { printf 'install.sh: warning: %s\n' "$*" >&2; }
die()  { printf 'install.sh: error: %s\n' "$*" >&2; exit 1; }

# O2 (F02a): accept a release tag `vX.Y.Z` or a 40-character commit SHA. A
# branch name resolves to whatever the remote holds at build time, so it cannot
# carry the integrity promise this installer makes.
case $ref in
    v[0-9]*.[0-9]*.[0-9]*) ;;
    *)
        case $ref in
            *[!0-9a-f]*|'')
                die "--version must be a release tag (vX.Y.Z) or a 40-character commit SHA, not '$ref'; branches are refused" ;;
            *)
                [ ${#ref} -eq 40 ] || die "--version commit must be 40 hexadecimal characters, not '$ref'" ;;
        esac
        ;;
esac
case $ref in
    *[!A-Za-z0-9._-]*) die "--version contains characters that cannot name a directory: $ref" ;;
esac

# A relative --prefix must be resolved against where the user ran the script,
# not against the source tree we cd into later.
start_dir=$(pwd) || die "cannot determine the working directory"

tmpbase=${TMPDIR:-/tmp}                # macOS exports TMPDIR with a trailing /
tmpbase=${tmpbase%/}                   # normalise it: `T//ct-install..` was cosmetic noise (SH-212)
work=$(mktemp -d "$tmpbase/ct-install.XXXXXX") || die "cannot create a temporary directory"
trap 'rm -rf "$work"' EXIT HUP INT TERM

# --- 1. locate the source tree -------------------------------------------------

archive_sha=local
if [ -n "${CT_SOURCE_DIR:-}" ]; then
    src=$(cd "$CT_SOURCE_DIR" && pwd) || die "cannot enter '$CT_SOURCE_DIR'"
    say "using local source tree $src"
else
    command -v tar >/dev/null 2>&1 || die "'tar' is required"
    if command -v curl >/dev/null 2>&1; then
        fetch() { curl -fsSL --retry 5 --retry-delay 2 --retry-all-errors --max-time 900 -o "$1" "$2"; }
    elif command -v wget >/dev/null 2>&1; then
        # SEC-24/F19b: a stalled mirror must not hang the install forever.
        fetch() { wget -q -T 900 --tries=3 -O "$1" "$2"; }
    else
        die "need 'curl' or 'wget' to download the source archive (or set CT_SOURCE_DIR)"
    fi

    # F02a: the release publishes a source tarball with a stable prefix, so the
    # digest in SHA256SUMS describes exactly these bytes (the on-demand
    # /archive/ endpoint is not pinned by the release).
    url=${CT_ARCHIVE_URL:-https://github.com/$repo/releases/download/$ref/ct-src-$ref.tar.gz}
    say "downloading $url"
    fetch "$work/src.tar.gz" "$url" || die "download failed: $url"

    # F02a: verify before anything is unpacked or written to the prefix. The
    # expected digest comes from CT_ARCHIVE_SHA256, or from the release's
    # SHA256SUMS (F02b signs that file). No digest means no install.
    want=${CT_ARCHIVE_SHA256:-}
    if [ -z "$want" ]; then
        sums=${CT_SHA256SUMS_URL:-https://github.com/$repo/releases/download/$ref/SHA256SUMS}
        say "fetching checksums $sums"
        fetch "$work/SHA256SUMS" "$sums" \
            || die "cannot fetch $sums; refusing to build an unverified archive (set CT_ARCHIVE_SHA256 to pin a digest)"
        # F02b / O1: SHA256SUMS carries an OpenSSH (Ed25519) signature over
        # exactly these bytes. Verify it before trusting any digest from the
        # file; a missing signature or a missing ssh-keygen is a refusal.
        sig=${CT_SIG_URL:-https://github.com/$repo/releases/download/$ref/SHA256SUMS.sig}
        if [ "${CT_INSECURE_SKIP_VERIFY:-}" = 1 ]; then
            warn "CT_INSECURE_SKIP_VERIFY=1: the SHA256SUMS signature is NOT verified (local use only; CI must never set this)"
        else
            command -v ssh-keygen >/dev/null 2>&1 \
                || die "ssh-keygen (OpenSSH >= 8.0) is required to verify the release signature"
            say "fetching the signature $sig"
            fetch "$work/SHA256SUMS.sig" "$sig" \
                || die "cannot fetch $sig; refusing an unsigned checksum file"
            printf '%s namespaces="ct-release" %s\n' "$signer" "$release_pubkey" \
                > "$work/allowed_signers"
            ssh-keygen -Y verify -f "$work/allowed_signers" -I "$signer" \
                -n ct-release -s "$work/SHA256SUMS.sig" < "$work/SHA256SUMS" >/dev/null 2>&1 \
                || die "the SHA256SUMS signature did not verify; refusing to install"
            say "SHA256SUMS signature verified"
        fi
        name=$(basename "$url")
        want=$(awk -v n="$name" 'NF == 2 && $2 == n { print $1 }' "$work/SHA256SUMS" | head -n 1)
        [ -n "$want" ] || die "no '$name' entry in $sums; refusing to build an unverified archive"
    fi
    case $want in
        *[!0-9a-fA-F]*) die "the expected archive sha256 is not hexadecimal: $want" ;;
    esac
    [ ${#want} -eq 64 ] || die "the expected archive sha256 is not 64 characters: $want"
    if command -v sha256sum >/dev/null 2>&1; then
        got=$(sha256sum "$work/src.tar.gz" | awk '{print $1}')
    elif command -v shasum >/dev/null 2>&1; then
        got=$(shasum -a 256 "$work/src.tar.gz" | awk '{print $1}')
    else
        die "need 'sha256sum' or 'shasum' to verify the archive"
    fi
    lower=$(printf '%s' "$want" | tr 'A-F' 'a-f')
    [ "$got" = "$lower" ] || die "archive checksum mismatch: got $got, want $lower"
    say "archive sha256 verified: $got"
    archive_sha="sha256:$got"

    mkdir -p "$work/src"
    # SEC-24/F19b: `ls | head -1` silently picked one of several top-level
    # directories. The archive must name exactly one, or the install refuses
    # before anything is written.
    tar -xzf "$work/src.tar.gz" --no-same-owner -C "$work/src" || die "cannot unpack the archive"
    set -- "$work/src"/*/
    [ $# -eq 1 ] && [ -d "$1" ] \
        || die "the archive must carry exactly one top-level directory (found $#); refusing the install"
    src=${1%/}
    say "extracted to $src"
fi

seed="$src/bootstrap/ct-ast"
seed_manifest="$src/bootstrap/MANIFEST.sha256"
[ -d "$seed" ] || die "'$src' carries no bootstrap/ct-ast seed; this ref predates the v1.0 seed cutover (use its own install.sh)"

# SH-157: the seed is a frozen set of regular files pinned by
# bootstrap/MANIFEST.sha256. Validate the directory and the manifest BEFORE any
# compile, then build exactly the verified list -- never `"$seed"/*.c`. A glob
# follows a symbolic link, so `ln -s .hidden_payload zz.c` would compile
# attacker C with every seeded byte and the manifest untouched; `find -type f`
# silently skips the link, which is why the old manifest check stayed green.
# install.sh carries the rules inline (rather than sourcing seed-files.sh)
# because it also installs refs that predate that file; the rules match it.
if [ -L "$seed" ]; then
    die "the seed directory is a symbolic link: $seed (only a regular bootstrap/ct-ast directory is accepted)"
fi
if [ -L "$seed_manifest" ] || [ ! -f "$seed_manifest" ]; then
    die "the seed manifest is missing or not a regular file: $seed_manifest"
fi

if command -v shasum >/dev/null 2>&1; then
    seed_sha256() { shasum -a 256 "$1" | awk '{print $1}'; }
else
    seed_sha256() { sha256sum "$1" | awk '{print $1}'; }
fi

oldifs=$IFS
IFS='
'
seed_names=""
seed_c=""
for seed_entry in "$seed"/* "$seed"/.[!.]* "$seed"/..?*; do
    if [ ! -e "$seed_entry" ] && [ ! -L "$seed_entry" ]; then
        continue
    fi
    seed_name=${seed_entry##*/}
    case $seed_name in
        .*) IFS=$oldifs; die "hidden file in the seed: $seed_entry (dot files are not seed content)" ;;
    esac
    if [ -L "$seed_entry" ] || [ ! -f "$seed_entry" ]; then
        IFS=$oldifs; die "non-regular entry in the seed: $seed_entry (symbolic links, directories, FIFOs, sockets and devices are refused)"
    fi
    case $seed_name in
        *.c|*.h) ;;
        *) IFS=$oldifs; die "unexpected file in the seed: $seed_entry (only .c and .h are seed content)" ;;
    esac
    seed_stem=${seed_name%.*}
    case $seed_stem in
        ''|*[!A-Za-z0-9_.]*) IFS=$oldifs; die "unsafe seed file name: $seed_name" ;;
    esac
    case $seed_stem in
        *..*|.*|*.) IFS=$oldifs; die "unsafe seed file name: $seed_name" ;;
    esac
    seed_names="${seed_names}${seed_name}
"
    case $seed_name in
        *.c) seed_c="$seed_c $seed_entry" ;;
    esac
done
IFS=$oldifs
[ -n "$seed_c" ] || die "the seed directory has no C files: $seed"

seed_man_names=""
while IFS=' ' read -r seed_digest seed_path seed_extra || [ -n "${seed_digest:-}" ]; do
    [ -n "$seed_digest" ] || die "blank line in $seed_manifest"
    [ -z "$seed_extra" ] || die "malformed manifest line: $seed_digest $seed_path $seed_extra"
    [ -n "$seed_path" ] || die "malformed manifest line: $seed_digest"
    case $seed_digest in
        ''|*[!0-9a-f]*) die "the manifest digest is not lowercase hexadecimal: $seed_digest" ;;
    esac
    [ ${#seed_digest} -eq 64 ] || die "the manifest digest is not 64 characters: $seed_digest"
    case $seed_path in
        bootstrap/ct-ast/*) seed_name=${seed_path#bootstrap/ct-ast/} ;;
        *) die "the manifest path is outside bootstrap/ct-ast/: $seed_path" ;;
    esac
    case $seed_name in
        .*) die "hidden file in the manifest: $seed_path" ;;
    esac
    case $seed_name in
        *.c|*.h) ;;
        *) die "unexpected entry in the manifest: $seed_path (only .c and .h are seed content)" ;;
    esac
    seed_stem=${seed_name%.*}
    case $seed_stem in
        ''|*[!A-Za-z0-9_.]*) die "unsafe seed file name in the manifest: $seed_name" ;;
    esac
    case $seed_stem in
        *..*|.*|*.) die "unsafe seed file name in the manifest: $seed_name" ;;
    esac
    if [ -L "$src/$seed_path" ] || [ ! -f "$src/$seed_path" ]; then
        die "the manifest names a missing or non-regular file: $seed_path"
    fi
    seed_got=$(seed_sha256 "$src/$seed_path") \
        || die "cannot hash the seed file: $seed_path"
    [ "$seed_got" = "$seed_digest" ] || die "seed file was edited after freezing: $seed_path"
    seed_man_names="${seed_man_names}${seed_name}
"
done <"$seed_manifest"

seed_man_sorted=$(printf '%s' "$seed_man_names" | LC_ALL=C sort)
seed_dir_sorted=$(printf '%s' "$seed_names" | LC_ALL=C sort)
seed_dup=$(printf '%s' "$seed_man_sorted" | uniq -d)
[ -z "$seed_dup" ] || die "duplicate seed manifest entry: $(printf '%s' "$seed_dup" | tr '\n' ' ')"
[ "$seed_man_sorted" = "$seed_dir_sorted" ] \
    || die "bootstrap/MANIFEST.sha256 does not list the seed files exactly (manifest and directory disagree)"

# --- 2. pick the C compiler flags ----------------------------------------------

command -v "$CC" >/dev/null 2>&1 || die "'$CC' not found; install a C compiler or set CC"

# GCC >= 8 warns about snprintf truncation in the frozen seeds; those reports are
# false positives, so silence that one class when the compiler accepts the flag.
# The seed calls POSIX `lstat` (SEC-10); glibc hides it under strict -std=c99.
cflags="-Wall -Wextra -std=c99 -D_DEFAULT_SOURCE"
printf 'int main(void) { return 0; }\n' > "$work/probe.c"
# shellcheck disable=SC2086
if "$CC" $cflags -Wno-format-truncation -c "$work/probe.c" -o "$work/probe.o" 2>/dev/null; then
    cflags="$cflags -Wno-format-truncation"
fi

say "compiler: $CC ($cflags)"

# --- 3. build ct from the bundled seed ----------------------------------------

cd "$src"

say "building ct from the bundled seed (bootstrap/ct-ast)"
# shellcheck disable=SC2086
"$CC" $cflags -I "$seed" $seed_c -o "$work/ct" || die "the seed did not build"

# --- 4. install ----------------------------------------------------------------

prefix=${prefix%/}
# The installed launcher embeds its own payload and layer paths, so the prefix
# must be absolute: a relative `--prefix bin` would otherwise bake a path that
# only resolves from the directory you happened to install from.
case "$prefix" in
    /*) ;;
    *) prefix="$start_dir/$prefix" ;;
esac
# SEC-24/F19b: validate the prefix before any destructive step (`rm -rf` of the
# shared layer below). A single quote cannot be represented in the generated
# launcher, so it must fail here, not after files were replaced.
case $prefix in
    *"'"*) die "the install prefix must not contain a single quote: $prefix" ;;
esac
[ -d "$src/lib/core" ] || die "'$src' carries no lib/core built-in layer"

# The built-in layer (Vec / Map / Option / Result / Str / String / Box) is not
# linked into the binary: it is a tree of .h.ct units the compiler reads while
# building. Install it beside the prefix and have a generated launcher point
# CT_CORE_DIR at it, so an installed ct also works outside the source tree.
top=$(dirname "$prefix")

# Creating the two directory roots is not destructive, so it may happen before
# the link checks; it lets us resolve `$top` once below.
mkdir -p "$prefix" || die "cannot create '$prefix'"
mkdir -p "$top" || die "cannot create '$top'"

# SEC-27/FR-11: `$top` is the parent of the prefix the user named, and it may
# legitimately be a symbolic link -- macOS `/tmp` is a link to `/private/tmp`,
# and a user may deliberately point --prefix through one. Refusing a symlink
# here would reject those valid prefixes, so instead resolve `$top` to its
# physical path exactly once and do every write under that path. A link that is
# swapped in later no longer redirects us, because the resolved path names the
# directory that existed when we resolved it.
top_phys=$(cd -P "$top" 2>/dev/null && pwd -P) \
    || die "cannot resolve the install root '$top' (a file or dangling link?)"
share="$top_phys/share/ct/lib/core"
payload="$top_phys/libexec/ct"

# F14 / SEC-14: a pre-existing link anywhere in the install tree would make
# `rm -rf`, `cp` and the generated launcher write through it, so refuse before
# any destructive step. The intermediate components matter as much as the
# leaves: with `$top/share -> victim`, `rm -rf "$share"` and the copy below land
# inside the victim. SEC-24/F19b: these checks are all before the first
# `rm -rf`. (SEC-27: `$top` itself is resolved above, not refused.)
own_ctc_alias() {
    # SEC-27: the previous installer leaves `ctc -> ct` as a relative
    # same-directory alias. That is the one pre-existing leaf link an upgrade
    # may replace (via `rm -f` + `ln -sf`, never by writing through it);
    # anything else -- absolute, nested or pointing outside -- stays refused.
    [ -L "$1" ] || return 1
    [ "$(basename "$1")" = ctc ] || return 1
    target=$(readlink "$1") || return 1
    [ "$target" = ct ] || [ "$target" = ./ct ]
}
# SH-228: the kept source tree adds a write root at share/ct/src; a pre-set
# link there would redirect the copy, so refuse it before any destructive step.
if [ "$no_src" = 0 ] && [ -z "${CT_SRC_DIR:-}" ] && [ -L "$top_phys/share/ct/src" ]; then
    die "refusing to install over the symbolic link '$top_phys/share/ct/src'"
fi
for p in "$prefix/ct" "$prefix/ctc" \
         "$top_phys/share" "$top_phys/share/ct" "$top_phys/share/ct/lib" \
         "$top_phys/libexec" "$payload" "$payload/ct" "$payload/ctc"; do
    if [ -L "$p" ]; then
        case $p in
            "$prefix/ctc"|"$payload/ctc")
                own_ctc_alias "$p" \
                    || die "refusing to install over the symbolic link '$p' (only a ctc -> ct alias may be replaced)" ;;
            *)
                die "refusing to install over the symbolic link '$p'" ;;
        esac
    fi
done

# SEC-27/FR-11: check-to-`rm` TOCTOU. A POSIX shell has no `O_NOFOLLOW`, so a
# path check cannot be made atomic with the write that follows it. What we can
# do is pin each directory with `cd` before writing through it: after `cd`, the
# process holds the directory itself, so replacing a component above it with a
# link cannot redirect these relative writes. Every component is re-checked
# immediately before the `cd`, and the pin keeps the write inside it.
(
    cd -P "$top_phys" || exit 1
    for d in share ct lib; do
        [ -L "$d" ] && exit 1
        [ -d "$d" ] || mkdir "$d" || exit 1
        cd "$d" || exit 1
    done
    # `core` is the leaf: `rm -rf` removes a link there instead of following it
    # (SEC-14 G6), so a swapped leaf cannot reach its target.
    rm -rf core || exit 1
    mkdir core || exit 1
    cd core || exit 1
    cp -R "$src/lib/core/." . || exit 1
) || die "cannot install the built-in layer into '$share'"

# The payload directory (`$top/libexec/ct`) is pinned the same way; the binary
# itself is written to a temporary name inside it and renamed over the leaf, so
# a link planted at the leaf between the check and the write is replaced, not
# followed.
(
    cd -P "$top_phys" || exit 1
    [ -L libexec ] && exit 1
    [ -d libexec ] || mkdir libexec || exit 1
    cd libexec || exit 1
    [ -L ct ] && exit 1
    [ -d ct ] || mkdir ct || exit 1
    cd ct || exit 1
    [ -L ct ] && exit 1
    tmp=$(mktemp ./.ct-install.XXXXXX) || exit 1
    cp "$work/ct" "$tmp" || exit 1
    chmod 755 "$tmp" || exit 1
    mv -f "$tmp" ct || exit 1
    rm -f ctc
    ln -sf ct ctc
) || die "cannot install the compiler payload into '$payload'"

# `$prefix` may itself be a link (G7); resolve and pin it, then write the
# launcher relative to the pinned directory.
prefix_phys=$(cd -P "$prefix" 2>/dev/null && pwd -P) \
    || die "cannot resolve the install prefix '$prefix'"
(
    cd "$prefix_phys" || exit 1
    tmp=$(mktemp ./.ct-install.XXXXXX) || exit 1
    cat > "$tmp" <<EOF
#!/bin/sh
# Generated by install.sh.
#   payload:        $payload/ct
#   built-in layer: $share
# An explicit CT_CORE_DIR wins; otherwise use the layer installed beside us.
if [ -z "\${CT_CORE_DIR:-}" ]; then
    CT_CORE_DIR='$share'
    export CT_CORE_DIR
fi
case "\$(basename "\$0")" in
    ctc) exec '$payload/ctc' "\$@" ;;
    *)   exec '$payload/ct' "\$@" ;;
esac
EOF
    chmod 755 "$tmp" || exit 1
    mv -f "$tmp" ct || exit 1
    rm -f ctc
    ln -sf ct ctc
) || die "cannot install the launcher into '$prefix'"

# --- 5.5 keep the source tree (SH-228) --------------------------------------
# The verified source archive is the provenance of the installed binary: keep
# the whole tree next to the built-in layer as share/ct/src/<ref>/ with a
# manifest (ref, verified tarball sha256, UTC date). --no-src / CT_NO_SRC=1
# opts out; CT_SRC_DIR redirects the share/ct/src root. A same-ref reinstall
# replaces that ref's tree; two refs coexist.
srcdest=""
if [ "$no_src" = 1 ]; then
    say "source tree not kept (--no-src / CT_NO_SRC=1)"
else
    if [ -n "${CT_SRC_DIR:-}" ]; then
        srcroot=$CT_SRC_DIR
        case "$srcroot" in
            /*) ;;
            *) srcroot="$start_dir/$srcroot" ;;
        esac
        mkdir -p "$srcroot" || die "cannot create the source-tree root '$srcroot'"
    else
        srcroot="$top_phys/share/ct/src"
        [ -L "$srcroot" ] && die "refusing to install the source tree over the symbolic link '$srcroot'"
        mkdir -p "$srcroot" || die "cannot create the source-tree root '$srcroot'"
    fi
    srcroot_phys=$(cd -P "$srcroot" 2>/dev/null && pwd -P) \
        || die "cannot resolve the source-tree root '$srcroot'"
    srcdest="$srcroot_phys/$ref"
    (
        cd -P "$srcroot_phys" || exit 1
        rm -rf "$srcdest" || exit 1
        mkdir "$srcdest" || exit 1
        cd "$srcdest" || exit 1
        ( cd "$src" && tar -cf - --exclude ./.git --exclude ./.temp --exclude ./.ctbuild . ) | tar -xf - -C . || exit 1
    ) || die "cannot install the source tree into '$srcdest'"
    {
        printf 'ref=%s\n' "$ref"
        printf 'tarball=%s\n' "$archive_sha"
        printf 'installed=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    } > "$srcdest/.ct-install-manifest" || die "cannot write the source-tree manifest"
    say "source tree kept at $srcdest"
fi

version=$("$prefix/ct" -v 2>&1) || die "the installed binary does not run"
say "installed $prefix/ct ($version), $prefix/ctc and the built-in layer in $share"

# --- 5. standard library -------------------------------------------------------
# Two different things are easy to confuse:
#   * the built-in layer (lib/core: Vec / Map / Str / String / ...) ships with
#     this install and was copied in step 4 -- nothing to do here;
#   * `std` is a normal ct-pkg package, not part of this repository or of the
#     binary, and this build has no pin table: name an explicit source. `ct get`
#     writes it into the shared store and `ct build` reads the v2 lock, so the
#     consumer passes no manual include root.
say "the standard library is a package; in your project run: ct get https://github.com/ct-pkg/std && ct build main.ct -o main"

case ":$PATH:" in
    *":$prefix:"*) ;;
    *) warn "'$prefix' is not on your PATH; add it with: export PATH=\"$prefix:\$PATH\"" ;;
esac

if [ "$no_src" = 1 ]; then
    examples_hint="# the source tree was not kept (--no-src); to run the examples get the sources:
  #   git clone https://github.com/$repo"
else
    examples_hint="# the examples live in the source tree kept by this installer:
  #   ct build $srcdest/examples/01_greeter/greeter.ct -o /tmp/greeter && /tmp/greeter"
fi

cat <<EOF

Next steps:
  ct -h                                  # usage
  ct --version                           # should print ct $ref
  printf 'int main(void){ return 0; }' > /tmp/hello.ct   # smallest file, any dir
  ct /tmp/hello.ct -o /tmp/hello.c       # compile mode, no project needed

  $examples_hint

Standard library (a ct-pkg package, per project; no built-in pin table):
  ct get https://github.com/ct-pkg/std   # or a local checkout / an index row
  ct build main.ct -o main               # reads ct.lock and adds the store include root

Tutorial: https://github.com/$repo/blob/main/docs/tutorial.md
EOF
