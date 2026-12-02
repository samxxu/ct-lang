#!/bin/sh
# SH-125 F1: the distribution tarball is usable where it is unpacked.
#
#   sh selfhost/check-dist-install.sh [<tarball>] [--require]
#
# A release artefact must not need the source tree, a cwd inside it, or a
# manually exported CT_CORE_DIR. This script unpacks dist/ct-linux-x64.tar.gz
# into a fresh temporary directory, then, from a *different* directory outside
# both the source tree and the unpack directory and with CT_CORE_DIR and the
# legacy CT_STD_DIR unset, asserts:
#
#   1. `tar -tzf` is exactly `ct`, the `ctc` symlink, `LICENSE`,
#      `LICENSE.EXCEPTION` and the repository's `lib/core/**` file set (same
#      file count, same relative paths; both licences non-empty);
#   2. the recorded sha256 matches (`sha256sum -c` when available);
#   3. `./ct -v` == `ct v<CTC_VERSION>` and `./ctc -v` == `ctc v<CTC_VERSION>`;
#   4. `./ct build greeter.ct -o g` succeeds and `./g` prints the two greeter
#      lines -- the built-in layer (String / println) comes from the unpacked
#      `lib/core`, resolved from the binary's own location.
#
# The binary is Linux x86-64, so the script only runs its assertions on a
# Linux x86-64 host (CI, or an amd64 Linux container). Elsewhere it exits 77
# (skip), never a silent pass; --require turns every skip into a failure.
#
# Usage: bash selfhost/make-dist.sh && sh selfhost/check-dist-install.sh --require
set -u

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root" || exit 1

tarfile=${CT_DIST:-dist/ct-linux-x64.tar.gz}
require=0
for a in "$@"; do
    case "$a" in
        --require) require=1 ;;
        -h | --help) sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*) echo "check-dist-install: unknown option '$a'" >&2; exit 2 ;;
        *) tarfile=$a ;;
    esac
done

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL check-dist-install: %s%s\n' "$1" "${2:+: $2}" >&2; fail=$((fail + 1)); }
miss() {
    if [ "$require" -eq 1 ]; then
        bad "$1"
        echo "check-dist-install: FAIL" >&2
        exit 1
    fi
    echo "skip check-dist-install: $1" >&2
    exit 77
}

[ -f "$tarfile" ] || miss "no artefact at $tarfile (run selfhost/make-dist.sh)"
shafile="$tarfile.sha256"
[ -f "$shafile" ] || bad "no sha256 file at $shafile"

version=$(sed -n 's/^#define CTC_VERSION "\([0-9][0-9.]*\)"$/\1/p' \
    selfhost/ct-ast/main.ct | head -n 1)
[ -n "$version" ] || { bad "cannot read CTC_VERSION from selfhost/ct-ast/main.ct"; exit 1; }

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-dist-install.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if [ "$(uname -s)" != "Linux" ]; then
    miss "needs a Linux x86-64 host to run the packed ELF (this host is $(uname -s) $(uname -m))"
fi
case "$(uname -m)" in
    x86_64 | amd64) ;;
    *) miss "needs x86-64 to run the packed ELF (this host is $(uname -m))" ;;
esac

# --- 1. contents -----------------------------------------------------------
listing=$(tar -tzf "$tarfile" 2>/dev/null | sed 's|^\./||' | sed '/^$/d')
[ -n "$listing" ] || bad "cannot list $tarfile"

# Directory entries (a trailing slash) are not files; the current artefact
# records files only, so this also keeps the count honest for an older one.
files=$(printf '%s\n' "$listing" | grep -v '/$')
printf '%s\n' "$files" | grep '^lib/core/' | sort >"$work/core-got.txt"
find lib/core -type f | sort >"$work/core-want.txt"
core_got=$(cat "$work/core-got.txt")
core_want=$(cat "$work/core-want.txt")
other=$(printf '%s\n' "$files" | grep -v '^lib/core/' \
    | grep -vx 'ct' | grep -vx 'ctc' | grep -vx 'LICENSE' | grep -vx 'LICENSE.EXCEPTION')

if [ -z "$other" ]; then
    ok "the tarball carries only ct, ctc, LICENSE, LICENSE.EXCEPTION and lib/core/**"
else
    bad "unexpected tarball entries" "$(printf '%s' "$other" | tr '\n' ' ')"
fi
# PKG-17/FR-22: both licence files must be present and non-empty, not merely
# tolerated by the "only these entries" check above.
for lic in LICENSE LICENSE.EXCEPTION; do
    if printf '%s\n' "$files" | grep -qx "$lic"; then
        if tar -xOf "$tarfile" "$lic" 2>/dev/null | grep -q '[^[:space:]]'; then
            ok "the tarball carries a non-empty $lic"
        else
            bad "the tarball carries an empty $lic"
        fi
    else
        bad "the tarball is missing $lic"
    fi
done
ncore=$(printf '%s\n' "$core_got" | sed '/^$/d' | wc -l | tr -d ' ')
nwant=$(printf '%s\n' "$core_want" | sed '/^$/d' | wc -l | tr -d ' ')
if [ "$ncore" = "$nwant" ]; then
    ok "lib/core file count matches the repository ($ncore)"
else
    bad "lib/core file count" "tarball $ncore, repository $nwant"
fi
if cmp -s "$work/core-got.txt" "$work/core-want.txt"; then
    ok "lib/core paths match the repository file for file"
else
    bad "lib/core paths differ from the repository" \
        "$(comm -3 "$work/core-want.txt" "$work/core-got.txt" 2>/dev/null | tr '\n' ' ')"
fi

# --- 2. sha256 -------------------------------------------------------------
if [ -f "$shafile" ]; then
    want=$(awk '{print $1}' "$shafile")
    if command -v sha256sum >/dev/null 2>&1; then
        got=$(sha256sum "$tarfile" | awk '{print $1}')
        ( cd "$(dirname "$tarfile")" && sha256sum -c "$(basename "$shafile")" ) >/dev/null 2>&1 \
            && ok "sha256sum -c accepts the artefact" || bad "sha256sum -c rejects the artefact"
    elif command -v shasum >/dev/null 2>&1; then
        got=$(shasum -a 256 "$tarfile" | awk '{print $1}')
    else
        got=$want
        bad "no sha256sum/shasum to verify the artefact"
    fi
    if [ "$got" = "$want" ]; then
        ok "sha256 matches $want"
    else
        bad "sha256 mismatch" "want $want, got $got"
    fi
fi

# --- 3/4. unpack and use it from outside the tree --------------------------
unpack="$work/unpack"
cwd="$work/cwd"
mkdir -p "$unpack" "$cwd"
tar -xzf "$tarfile" -C "$unpack" || { bad "cannot unpack the artefact"; exit 1; }
[ -x "$unpack/ct" ] || bad "unpacked ct is not executable"
if [ -L "$unpack/ctc" ] && [ "$(readlink "$unpack/ctc")" = "ct" ]; then
    ok "unpacked ctc is the ct symlink"
else
    bad "unpacked ctc is not the ct symlink"
fi
if command -v file >/dev/null 2>&1; then
    desc=$(file -b "$unpack/ct")
    case "$desc" in
        *"ELF 64-bit"*x86-64*) ok "unpacked ct is a static ELF 64-bit x86-64" ;;
        *) bad "unpacked ct is not an ELF 64-bit x86-64 binary" "$desc" ;;
    esac
fi

got=$( cd "$cwd" && env -u CT_CORE_DIR -u CT_STD_DIR "$unpack/ct" -v 2>&1 )
if [ "$got" = "ct v$version" ]; then
    ok "repo-external ./ct -v = '$got' (CT_CORE_DIR/CT_STD_DIR unset)"
else
    bad "repo-external ./ct -v" "want 'ct v$version', got '$got'"
fi
got=$( cd "$cwd" && env -u CT_CORE_DIR -u CT_STD_DIR "$unpack/ctc" -v 2>&1 )
if [ "$got" = "ctc v$version" ]; then
    ok "repo-external ./ctc -v = '$got' (CT_CORE_DIR/CT_STD_DIR unset)"
else
    bad "repo-external ./ctc -v" "want 'ctc v$version', got '$got'"
fi

cp examples/01_greeter/greeter.ct "$cwd/greeter.ct" || bad "cannot stage greeter.ct"
if ( cd "$cwd" && env -u CT_CORE_DIR -u CT_STD_DIR "$unpack/ct" build greeter.ct -o g ) \
        >"$work/build.log" 2>&1; then
    ok "repo-external ./ct build greeter.ct succeeds"
    if [ -x "$cwd/g" ]; then
        out=$( cd "$cwd" && ./g )
        want="Hello, I'm Tom, age 36
Hello Jerry, I'm Tom"
        if [ "$out" = "$want" ]; then
            ok "repo-external ./g prints the two greeter lines"
        else
            bad "greeter output" "$(printf '%s' "$out" | tr '\n' '|')"
        fi
    else
        bad "the build wrote no ./g"
    fi
else
    bad "repo-external ./ct build greeter.ct failed" "$(tail -n 3 "$work/build.log" | tr '\n' ' ')"
fi

if [ "$fail" -eq 0 ]; then
    echo "check-dist-install: OK (version $version, artefact $tarfile)"
    exit 0
fi
echo "check-dist-install: FAIL ($fail failure(s))" >&2
exit 1
