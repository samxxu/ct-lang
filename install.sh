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
ref=${CT_REF:-v1.2.0}
prefix=${CT_PREFIX:-$HOME/.local/bin}
CC=${CC:-cc}
# F02b / O1: the release key that signs SHA256SUMS. This is the repository
# test key (keys/release.pub); the owner replaces it with the production key
# before a release. CT_RELEASE_PUBKEY overrides it for local verification.
release_pubkey=${CT_RELEASE_PUBKEY:-'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKlef4nG/pDH2bTOH1LWtlIgZ5Q8gaGYYIFqlyZ6OnSk ct-release TEST KEY - DO NOT SHIP'}
signer=${CT_SIGNER:-ct-release}

usage() {
    cat <<EOF
usage: install.sh [-p DIR] [-V REF] [-h]

  -p, --prefix DIR    install directory for the ct binary (default: $prefix)
  -V, --version REF   release tag (vX.Y.Z) or 40-char commit SHA (default: $ref)
      --ref REF       same as --version (alias)
  -h, --help          show this message

environment:
  CC                C compiler to use (default: cc)
  CT_REPO           GitHub repository (default: $repo)
  CT_REF            same as --version; branches (e.g. main) are refused
  CT_PREFIX         same as --prefix
  CT_SOURCE_DIR     build from this local checkout instead of downloading
  CT_ARCHIVE_URL    archive URL override (a file:// URL works offline)
  CT_ARCHIVE_SHA256 expected archive sha256 (instead of the release checksums)
  CT_SHA256SUMS_URL checksums file override (default: the release SHA256SUMS)
  CT_SIG_URL        signature override (default: the release SHA256SUMS.sig)
  CT_RELEASE_PUBKEY allowed signer key override (the repository test key ships here)
  CT_INSECURE_SKIP_VERIFY=1  skip the signature check; local use only, CI must not
EOF
}

while [ $# -gt 0 ]; do
    case $1 in
        -p|--prefix)  [ $# -ge 2 ] || { echo "install.sh: error: '$1' needs an argument" >&2; exit 1; }
                      prefix=$2; shift 2 ;;
        -V|--version|--ref)
                      [ $# -ge 2 ] || { echo "install.sh: error: '$1' needs an argument" >&2; exit 1; }
                      ref=$2; shift 2 ;;
        -h|--help)    usage; exit 0 ;;
        *)            echo "install.sh: error: unknown argument '$1'" >&2; usage >&2; exit 1 ;;
    esac
done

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

# A relative --prefix must be resolved against where the user ran the script,
# not against the source tree we cd into later.
start_dir=$(pwd) || die "cannot determine the working directory"

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-install.XXXXXX") || die "cannot create a temporary directory"
trap 'rm -rf "$work"' EXIT HUP INT TERM

# --- 1. locate the source tree -------------------------------------------------

if [ -n "${CT_SOURCE_DIR:-}" ]; then
    src=$(cd "$CT_SOURCE_DIR" && pwd) || die "cannot enter '$CT_SOURCE_DIR'"
    say "using local source tree $src"
else
    command -v tar >/dev/null 2>&1 || die "'tar' is required"
    if command -v curl >/dev/null 2>&1; then
        fetch() { curl -fsSL --retry 2 --max-time 300 -o "$1" "$2"; }
    elif command -v wget >/dev/null 2>&1; then
        # SEC-24/F19b: a stalled mirror must not hang the install forever.
        fetch() { wget -q -T 300 -O "$1" "$2"; }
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
[ -d "$seed" ] || die "'$src' carries no bootstrap/ct-ast seed; this ref predates the v1.0 seed cutover (use its own install.sh)"
set -- "$seed"/*.c
[ -f "$1" ] || die "the seed directory has no C files: $seed"

# --- 2. pick the C compiler flags ----------------------------------------------

command -v "$CC" >/dev/null 2>&1 || die "'$CC' not found; install a C compiler or set CC"

# GCC >= 8 warns about snprintf truncation in the frozen seeds; those reports are
# false positives, so silence that one class when the compiler accepts the flag.
cflags="-Wall -Wextra -std=c99"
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
"$CC" $cflags -I "$seed" "$seed"/*.c -o "$work/ct" || die "the seed did not build"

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
share="$top/share/ct/lib/core"
payload="$top/libexec/ct"

# F14 / SEC-14: a pre-existing link anywhere in the install tree would make
# `rm -rf`, `cp` and the generated launcher write through it, so refuse before
# any write. The intermediate components matter as much as the leaves: with
# `$top/share -> victim`, `rm -rf "$share"` and the copy below land inside the
# victim. `$top` itself is not checked (e.g. `/tmp` is a link, and a user may
# point --prefix at a symlinked directory), but every component we descend
# through is. SEC-24/F19b: these checks are all before the first `rm -rf`.
for p in "$prefix/ct" "$prefix/ctc" \
         "$top/share" "$top/share/ct" "$top/share/ct/lib" \
         "$top/libexec" "$payload" "$payload/ct"; do
    if [ -L "$p" ]; then
        die "refusing to install over the symbolic link '$p'"
    fi
done
mkdir -p "$prefix" || die "cannot create '$prefix'"
mkdir -p "$top" || die "cannot create '$top'"
rm -rf "$share"
mkdir -p "$share" || die "cannot create '$share'"
cp -R "$src/lib/core/." "$share/" || die "cannot install the built-in layer"
mkdir -p "$payload" || die "cannot create '$payload'"
# SEC-14: write a temporary file in the destination directory and rename it
# over the leaf. `mv` replaces the directory entry itself, so a link planted
# between the check above and the write is replaced instead of followed.
tmp=$(mktemp "$payload/.ct-install.XXXXXX") || die "cannot create a temporary file in '$payload'"
cp "$work/ct" "$tmp" || die "cannot install the compiler payload"
chmod 755 "$tmp"
mv -f "$tmp" "$payload/ct" || die "cannot install the compiler payload"
rm -f "$payload/ctc"
ln -sf ct "$payload/ctc"

tmp=$(mktemp "$prefix/.ct-install.XXXXXX") || die "cannot create a temporary file in '$prefix'"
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
chmod 755 "$tmp"
mv -f "$tmp" "$prefix/ct" || die "cannot install the launcher"
rm -f "$prefix/ctc"
ln -sf ct "$prefix/ctc"

version=$("$prefix/ct" -v 2>&1) || die "the installed binary does not run"
say "installed $prefix/ct ($version), $prefix/ctc and the built-in layer in $share"

# --- 5. standard library -------------------------------------------------------
# Two different things are easy to confuse:
#   * the built-in layer (lib/core: Vec / Map / Str / String / ...) ships with
#     this install and was copied in step 4 -- nothing to do here;
#   * `std` is a normal ct-pkg package, not part of this repository or of the
#     binary, so there is nothing to copy here. `ct get` writes it into the
#     shared store and `ct build` reads the v2 lock, so the consumer passes no
#     manual include root.
say "the standard library is a package; in your project run: ct get ct/std && ct build main.ct -o main"

case ":$PATH:" in
    *":$prefix:"*) ;;
    *) warn "'$prefix' is not on your PATH; add it with: export PATH=\"$prefix:\$PATH\"" ;;
esac

cat <<EOF

Next steps:
  ct -h                                  # usage
  ct build examples/01_greeter/greeter.ct -o /tmp/greeter
  /tmp/greeter

Standard library (a ct-pkg package, per project):
  ct get ct/std
  ct build main.ct -o main               # reads ct.lock and adds the store include root

Tutorial: https://github.com/$repo/blob/main/docs/tutorial.md
EOF
