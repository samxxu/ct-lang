#!/usr/bin/env bash
#
# check-install.sh - acceptance for v1-PH-0 S1/S2 (a task check, not a hard gate).
#
# Gate 13 proves the seed is frozen and reproducible. This script proves the
# other half of D-022: the installed `ct` is built from that seed, in a clean
# copy of the tree, with no L0 -> L1 -> L2 walk, and it is still a working
# compiler. It deliberately runs against `git archive HEAD` rather than the
# working tree, so an uncommitted edit cannot make the acceptance green.
#
# Asserted:
#   A. install.sh names bootstrap/ct-ast and no longer walks selfhost/l0..l2;
#   B. a clean copy installs into a fresh prefix (CT_SOURCE_DIR, no download);
#      `ct -v` equals CTC_VERSION, the `ctc` alias answers too, and the
#      installed binary compiles and runs a program;
#   C. the clean copy never printed an L0/L1/L2 build step;
#   D. check-ast.sh and ct-tour.sh build ct-ast from the seed while keeping the
#      L1/L2 regression oracle (D-022 section 4);
#   E. gate 13 (check-seed.sh) is registered in check-all.sh and the four
#      documented counts agree (9);
#   F. the installed ct builds a lib/core program (String / println) from a
#      directory outside the source tree: the built-in layer travels with the
#      install, it is not found through the working directory (SH-125).
#   G. SEC-14 / SEC-24 / SEC-27: the installer refuses to write through a
#      pre-set link in the install tree (share, share/ct, share/ct/lib, libexec,
#      the payload directory, payload/ct, prefix/ct, prefix/ctc), a link at the
#      core leaf or a symlinked prefix directory installs normally, a symlinked
#      install root (`$top`, like macOS `/tmp`) is resolved instead of refused,
#      an absolute /tmp prefix works, and a single-quote prefix fails before any
#      `rm -rf`. These cases run the working-tree install.sh (a copy of the
#      clean export), so the fix is testable before it is committed.
#
# Usage: bash selfhost/check-install.sh
# Exit: 0 all assertions pass, 1 any failure. This script is NOT registered in
# selfhost/check-all.sh: the count stays at 9 gates.
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

CC="${CC:-cc}"
work="$(mktemp -d "${TMPDIR:-/tmp}/ct-install-check.XXXXXX")" || exit 1
tmpd=""
trap 'rm -rf "$work" ${tmpd:+"$tmpd"}' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s%s\n' "$1" "${2:+: $2}"; fail=$((fail + 1)); }

# --- a clean copy of exactly what is committed ------------------------------
src="$work/src"
mkdir -p "$src"
if ! git archive HEAD | tar -x -C "$src"; then
    bad "cannot export HEAD with git archive"
    printf 'check-install: FAIL\n'
    exit 1
fi

version="$(sed -n 's/^#define CTC_VERSION "\([0-9][0-9.]*\)"$/\1/p' "$src/selfhost/ct-ast/main.ct" | head -n 1)"
[ -n "$version" ] || { bad "no CTC_VERSION in selfhost/ct-ast/main.ct"; exit 1; }

# --- A. the script's own build path ----------------------------------------
if grep -Eq 'selfhost/l[012]|l[012]_src|ast_src' "$src/install.sh"; then
    bad "install.sh still references the L0/L1/L2 chain" \
        "$(grep -nE 'selfhost/l[012]|l[012]_src|ast_src' "$src/install.sh" | head -n 3 | tr '\n' ' ')"
elif ! grep -q 'bootstrap/ct-ast' "$src/install.sh"; then
    bad "install.sh does not build from bootstrap/ct-ast"
else
    ok "install.sh builds from bootstrap/ct-ast and names no L0/L1/L2 step"
fi

# --- C. nothing in the clean tree builds the old chain for ct-ast -----------
if grep -Eq 'building L[012]|\bL2 could not build|L0 could not compile L1' "$src/install.sh"; then
    bad "install.sh still contains a bootstrap-chain step"
else
    ok "install.sh contains no bootstrap-chain step"
fi

# --- D. the gate harnesses build ct-ast from the seed; L1/L2 are retired ----
if ! grep -q 'bootstrap/ct-ast' "$src/selfhost/check-ast.sh"; then
    bad "check-ast.sh does not build ct-ast from bootstrap/ct-ast"
elif grep -q 'selfhost/l2/driver.ct' "$src/selfhost/check-ast.sh"; then
    bad "check-ast.sh still builds the retired L1/L2 oracle"
else
    ok "check-ast.sh builds ct-ast from the seed (L1/L2 retired)"
fi
if [ -e "$src/selfhost/ct-tour.sh" ]; then
    bad "ct-tour.sh should be retired with L1/L2"
else
    ok "ct-tour.sh retired"
fi

# --- E. gate 13 is registered and the counts agree --------------------------
if grep -q 'run_gate "13) CT: frozen seed' "$src/selfhost/check-all.sh"; then
    ok "check-all.sh registers check-seed.sh as gate 13"
else
    bad "check-all.sh does not register gate 13 (check-seed.sh)"
fi
# CI-26 (D-45 tail): the gate count drifted with the chain (gates 14/15 are
# conditional run_gate lines); pin it to what check-docs.py counts instead of a
# hand-maintained literal.
ngates="$(python3 - "$src" <<'PYEOF'
import re, sys
script = open(sys.argv[1] + "/selfhost/check-all.sh").read()
print(len(re.findall(r'^\s*run_gate\s+"', script, re.M)))
PYEOF
)"
if [ -n "$ngates" ] && [ "$ngates" -gt 0 ]; then
    ok "check-all.sh runs $ngates hard gates (counted like check-docs.py)"
else
    bad "check-all.sh: no run_gate calls found"
fi
if python3 "$src/test/docs/check-docs.py" >"$work/docs.log" 2>&1 &&
   grep -q "$ngates hard gates" "$work/docs.log"; then
    ok "check-docs.py agrees on $ngates hard gates"
else
    bad "check-docs.py does not agree on $ngates hard gates" "$(tail -n 2 "$work/docs.log" | tr '\n' ' ')"
fi

# --- B. clean-copy install --------------------------------------------------
prefix="$work/prefix"
if ! ( cd "$src" && CT_SOURCE_DIR="$src" sh ./install.sh --prefix "$prefix" ) \
        >"$work/install.log" 2>&1; then
    bad "a clean-copy install failed" "$(tail -n 3 "$work/install.log" | tr '\n' ' ')"
else
    ok "a clean-copy install succeeded (no download, no prior build)"
    if [ ! -x "$prefix/ct" ]; then
        bad "the install wrote no $prefix/ct"
    else
        got="$("$prefix/ct" -v 2>&1)"
        if [ "$got" = "ct v$version" ]; then
            ok "installed ct -v = '$got' (CTC_VERSION $version)"
        else
            bad "installed ct -v is '$got', expected 'ct v$version'"
        fi
        if [ -x "$prefix/ctc" ] && [ "$("$prefix/ctc" -v 2>&1)" = "ctc v$version" ]; then
            ok "installed ctc alias answers 'ctc v$version'"
        else
            bad "the ctc compatibility alias is missing or wrong" \
                "$([ -e "$prefix/ctc" ] && "$prefix/ctc" -v 2>&1 || echo missing)"
        fi

        # Still a compiler, not just a version string: compile, link, run.
        cat >"$work/hello.ct" <<'CTEOF'
#include <stdio.h>

int main(void)
{
    printf("seed-ok\n");
    return 0;
}
CTEOF
        if CT_C_BOUNDARY=allow "$prefix/ct" "$work/hello.ct" -o "$work/hello.c" >"$work/hello.log" 2>&1 &&
           "$CC" -Wall -Wextra -std=c99 "$work/hello.c" -o "$work/hello.bin" >>"$work/hello.log" 2>&1 &&
           [ "$("$work/hello.bin")" = "seed-ok" ]; then
            ok "the installed ct compiles, links and runs a program"
        else
            bad "the installed ct did not compile a trivial program" \
                "$(tail -n 3 "$work/hello.log" | tr '\n' ' ')"
        fi

        # --- F. the built-in layer is installed, not looked up via cwd ------
        # `greeter` uses String + println, so it needs lib/core. Running from
        # "$work" (which has no lib/core and no ct.pkgs) proves the launcher's
        # CT_CORE_DIR points at the layer that came with this install.
        if ( cd "$work" && env -u CT_CORE_DIR -u CT_STD_DIR \
                "$prefix/ct" build "$src/examples/01_greeter/greeter.ct" -o "$work/greeter" ) \
                >"$work/greeter.log" 2>&1; then
            out="$("$work/greeter" 2>&1)"
            case "$out" in
                *"Hello Jerry, I'm Tom"*)
                    ok "the installed ct builds a lib/core program outside the tree" ;;
                *)
                    bad "the installed ct built a lib/core program but it printed" "$(printf '%s' "$out" | tr '\n' ' ')" ;;
            esac
        else
            bad "the installed ct cannot build a String program outside the tree" \
                "$(tail -n 3 "$work/greeter.log" | tr '\n' ' ')"
        fi
        # `52_box_new` additionally needs the built-in `Box` template, so the
        # same launcher path must resolve the profile-based `find_builtin`
        # provenance rather than a directory-name check.
        if ( cd "$work" && env -u CT_CORE_DIR -u CT_STD_DIR \
                "$prefix/ct" build "$src/examples/52_box_new/prog.ct" -o "$work/box" ) \
                >"$work/box.log" 2>&1; then
            out="$("$work/box" 2>&1)"
            if [ "$out" = "4 4" ]; then
                ok "the installed ct builds the Box template outside the tree"
            else
                bad "the installed ct built the Box program but it printed" "$out"
            fi
        else
            bad "the installed ct cannot build the Box program outside the tree" \
                "$(tail -n 3 "$work/box.log" | tr '\n' ' ')"
        fi
    fi
fi

# --- G. SEC-14 / SEC-24: no write may go through a pre-set link -------------
# These cases need the installer under test, i.e. the working tree (the export
# above is HEAD); the rest of the tree stays the clean archive.
wt="$work/wt"
cp -R "$src" "$wt" || { bad "cannot stage the working tree"; printf 'check-install: FAIL\n'; exit 1; }
cp "$root/install.sh" "$wt/install.sh" || { bad "cannot stage install.sh"; printf 'check-install: FAIL\n'; exit 1; }

sec="$work/sec"
mkdir -p "$sec"
marker="symlink-victim"
newcase() { mkdir -p "$sec/$1/p" "$sec/$1/victim"; printf '%s\n' "$marker" > "$sec/$1/victim/marker"; }
intact() { [ "$(cat "$sec/$1/victim/marker" 2>/dev/null)" = "$marker" ] && [ "$(ls -A "$sec/$1/victim")" = "marker" ]; }
try_install() { ( cd "$wt" && CT_SOURCE_DIR="$wt" sh ./install.sh --prefix "$2" ) >"$sec/$1/log" 2>&1; rc=$?; }
refuse_case() {
    try_install "$1" "$sec/$1/p/bin"
    if [ "$rc" -eq 0 ]; then
        bad "$2: the installer succeeded over a pre-existing link" \
            "$(tail -n 2 "$sec/$1/log" | tr '\n' ' ')"
    elif ! intact "$1"; then
        bad "$2: the installer failed but wrote through the link"
    else
        ok "$2: refused (rc=$rc), the link target is untouched"
    fi
}

# G1. the reviewer's reproduction: $top/share -> victim.
newcase share-dir
ln -s "$sec/share-dir/victim" "$sec/share-dir/p/share"
refuse_case share-dir 'a $top/share symlink is refused'

# G2. deeper components of $share.
newcase share-ct
mkdir -p "$sec/share-ct/p/share"
ln -s "$sec/share-ct/victim" "$sec/share-ct/p/share/ct"
refuse_case share-ct 'a share/ct symlink is refused'
newcase share-lib
mkdir -p "$sec/share-lib/p/share/ct"
ln -s "$sec/share-lib/victim" "$sec/share-lib/p/share/ct/lib"
refuse_case share-lib 'a share/ct/lib symlink is refused'

# G3. $top/libexec and the payload below it.
newcase libexec
ln -s "$sec/libexec/victim" "$sec/libexec/p/libexec"
refuse_case libexec 'a $top/libexec symlink is refused'
newcase payload
mkdir -p "$sec/payload/p/libexec"
ln -s "$sec/payload/victim" "$sec/payload/p/libexec/ct"
refuse_case payload 'a payload-directory symlink is refused'
newcase payload-ct
mkdir -p "$sec/payload-ct/p/libexec/ct"
ln -s "$sec/payload-ct/victim/marker" "$sec/payload-ct/p/libexec/ct/ct"
refuse_case payload-ct 'a payload/ct symlink is refused'

# G4. the prefix leaves.
newcase prefix-ct
mkdir -p "$sec/prefix-ct/p/bin"
ln -s "$sec/prefix-ct/victim/marker" "$sec/prefix-ct/p/bin/ct"
refuse_case prefix-ct 'a prefix/ct symlink is refused'
newcase prefix-ctc
mkdir -p "$sec/prefix-ctc/p/bin"
ln -s "$sec/prefix-ctc/victim/marker" "$sec/prefix-ctc/p/bin/ctc"
refuse_case prefix-ctc 'a prefix/ctc symlink is refused'

# G5. a normal install with the working-tree installer still succeeds.
mkdir -p "$sec/normal"
try_install normal "$sec/normal/prefix"
if [ "$rc" -ne 0 ]; then
    bad "the working-tree installer failed a normal install" "$(tail -n 3 "$sec/normal/log" | tr '\n' ' ')"
elif [ ! -x "$sec/normal/prefix/ct" ] || [ -L "$sec/normal/prefix/ct" ]; then
    bad "the normal install wrote no regular \$prefix/ct"
else
    got="$("$sec/normal/prefix/ct" -v 2>&1)"
    if [ "$got" = "ct v$version" ]; then
        ok "a normal install still succeeds (rc=0, '$got')"
    else
        bad "the normal install ran but ct -v is '$got'"
    fi
fi

# G5b. SEC-27 regression: upgrading an existing install. The previous
# installer leaves `prefix/ctc` as the relative alias `ctc -> ct`; a fresh
# install must replace that alias, not refuse it as an attacker-planted link.
mkdir -p "$sec/upgrade/p/bin"
printf '#!/bin/sh\nexit 0\n' >"$sec/upgrade/p/bin/ct"
chmod 755 "$sec/upgrade/p/bin/ct"
ln -s ct "$sec/upgrade/p/bin/ctc"
try_install upgrade "$sec/upgrade/p/bin"
if [ "$rc" -ne 0 ]; then
    bad "an existing install with the ctc -> ct alias failed to upgrade" \
        "$(tail -n 3 "$sec/upgrade/log" | tr '\n' ' ')"
elif [ -L "$sec/upgrade/p/bin/ct" ] || [ ! -L "$sec/upgrade/p/bin/ctc" ] \
   || [ "$(readlink "$sec/upgrade/p/bin/ctc")" != "ct" ]; then
    bad "the upgrade did not leave a regular ct plus the ctc -> ct alias"
else
    got="$("$sec/upgrade/p/bin/ct" -v 2>&1)"
    if [ "$got" = "ct v$version" ]; then
        ok "an existing install upgrades over its own ctc -> ct alias (rc=0, '$got')"
    else
        bad "the upgraded ct answers '$got'"
    fi
fi

# G6. a link at the core leaf itself is replaced (rm -rf removes the link, not
# its target), and the install succeeds.
newcase core-leaf
mkdir -p "$sec/core-leaf/p/share/ct/lib"
ln -s "$sec/core-leaf/victim" "$sec/core-leaf/p/share/ct/lib/core"
try_install core-leaf "$sec/core-leaf/p/bin"
if [ "$rc" -ne 0 ]; then
    bad "a link at the core leaf should be replaced, not refused" "$(tail -n 2 "$sec/core-leaf/log" | tr '\n' ' ')"
elif ! intact core-leaf; then
    bad "the core leaf link wrote through to its target"
elif [ ! -x "$sec/core-leaf/p/bin/ct" ]; then
    bad "the install over a core leaf link wrote no ct"
else
    ok "a link at the core leaf is replaced (rc=0), the target is untouched"
fi

# G7. the prefix directory itself may be a symlink.
newcase prefix-link
mkdir -p "$sec/prefix-link/p" "$sec/prefix-link/real"
ln -s "$sec/prefix-link/real" "$sec/prefix-link/p/bin"
try_install prefix-link "$sec/prefix-link/p/bin"
if [ "$rc" -eq 0 ] && [ -x "$sec/prefix-link/real/ct" ] && [ ! -L "$sec/prefix-link/real/ct" ]; then
    ok "a symlinked prefix directory installs into the real directory (rc=0)"
else
    bad "a symlinked prefix directory did not install" "$(tail -n 2 "$sec/prefix-link/log" | tr '\n' ' ')"
fi

# G8. an absolute /tmp prefix (a fresh mktemp dir, not a fixed path) works.
tmpd="$(mktemp -d /tmp/ct-install-prefix.XXXXXX)" || tmpd=""
mkdir -p "$sec/tmp-prefix"
if [ -z "$tmpd" ]; then
    bad "cannot create a /tmp mktemp dir for the absolute-prefix case"
else
    try_install tmp-prefix "$tmpd/prefix"
    if [ "$rc" -eq 0 ] && [ -x "$tmpd/prefix/ct" ]; then
        ok "an absolute /tmp prefix installs (rc=0)"
    else
        bad "an absolute /tmp prefix failed to install" "$(tail -n 2 "$sec/tmp-prefix/log" | tr '\n' ' ')"
    fi
fi

# G9. a single-quote prefix must fail before the first destructive step: a
# sentinel inside the layer that `rm -rf "$share"` would delete must survive.
newcase quote
mkdir -p "$sec/quote/p/share/ct/lib/core"
printf 'keep\n' > "$sec/quote/p/share/ct/lib/core/sentinel"
try_install quote "$sec/quote/p/bin'q"
if [ "$rc" -eq 0 ]; then
    bad "a single-quote prefix was accepted"
elif [ ! -f "$sec/quote/p/share/ct/lib/core/sentinel" ]; then
    bad "the single-quote prefix failed only after a destructive step"
else
    ok "a single-quote prefix fails (rc=$rc) before any rm -rf"
fi

# G10. SEC-27: `$top` (the prefix's parent) is itself a link -- macOS `/tmp`
# and user-chosen symlinked parents are legitimate, so the installer resolves
# it instead of refusing. The install must land in the link's real directory.
mkdir -p "$sec/top-link/real" "$sec/top-link/victim"
printf '%s\n' "$marker" > "$sec/top-link/victim/marker"
# `p` itself is the link; `dirname "$prefix"` is `p`, so `$top` is a symlink.
ln -s "$sec/top-link/real" "$sec/top-link/p"
try_install top-link "$sec/top-link/p/bin"
if [ "$rc" -eq 0 ] && [ -x "$sec/top-link/real/bin/ct" ] && [ ! -L "$sec/top-link/real/bin/ct" ]; then
    ok "a symlinked install root (\$top) is resolved and installs (rc=0)"
else
    bad "a symlinked install root (\$top) was not resolved into its target" \
        "$(tail -n 2 "$sec/top-link/log" | tr '\n' ' ')"
fi


# --- H. SH-228: the installer keeps the source tree it installed from -------
# The verified source archive doubles as the provenance of the installed
# binary: by default the tree is kept under share/ct/src/<ref>/ with a manifest
# (ref, verified tarball sha256, UTC date). --no-src / CT_NO_SRC=1 opts out;
# CT_SRC_DIR redirects the share/ct/src root; two refs coexist; a reinstall of
# the same ref replaces the tree instead of nesting a second copy.
tag="v$version"
sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    else
        shasum -a 256 "$1" | awk '{print $1}'
    fi
}

# H-a: default install from an offline archive. The archive goes through the
# same verification path as a release download; the kept tree + manifest must
# carry the digest the install log printed.
harc="$work/h-src.tar.gz"
if git archive --format=tar.gz --prefix="ct-src-$tag/" HEAD >"$harc" 2>/dev/null; then
    hsha=$(sha256_of "$harc")
    if ( cd "$work" && CT_ARCHIVE_URL="file://$harc" CT_ARCHIVE_SHA256="$hsha" \
            sh "$wt/install.sh" --prefix "$work/h-a/prefix" ) >"$work/h-a.log" 2>&1; then
        hsrc="$work/h-a/share/ct/src/$tag"
        hman="$hsrc/.ct-install-manifest"
        if [ ! -f "$hsrc/examples/01_greeter/greeter.ct" ]; then
            bad "an archive install kept no source tree under share/ct/src/$tag"
        elif [ ! -f "$hman" ]; then
            bad "an archive install wrote no .ct-install-manifest"
        elif ! grep -qx "ref=$tag" "$hman"; then
            bad "the install manifest has no ref=$tag line" "$(tr '\n' ' ' <"$hman")"
        elif ! grep -qx "tarball=sha256:$hsha" "$hman"; then
            bad "the install manifest digest is not the verified archive sha256" "$(tr '\n' ' ' <"$hman")"
        elif ! grep -q "archive sha256 verified: $hsha" "$work/h-a.log"; then
            bad "the install log does not show the verified archive sha256"
        elif ! grep -Eq '^installed=[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' "$hman"; then
            bad "the install manifest has no UTC installed= date" "$(tr '\n' ' ' <"$hman")"
        else
            ok "a default install keeps share/ct/src/$tag with a manifest matching the verified archive"
        fi
    else
        bad "the SH-228 archive install failed" "$(tail -n 3 "$work/h-a.log" | tr '\n' ' ')"
    fi
else
    bad "cannot build the SH-228 test archive with git archive"
fi

# H-b: --no-src and CT_NO_SRC=1 both skip the tree and say so.
if ( cd "$wt" && CT_SOURCE_DIR="$wt" sh ./install.sh --no-src --prefix "$work/h-b/prefix" ) \
        >"$work/h-b.log" 2>&1; then
    if [ -e "$work/h-b/share/ct/src" ]; then
        bad "--no-src still kept a source tree"
    elif ! grep -q "source tree not kept" "$work/h-b.log"; then
        bad "--no-src skipped the tree without saying so"
    else
        ok "--no-src keeps no source tree and says so"
    fi
else
    bad "a --no-src install failed" "$(tail -n 3 "$work/h-b.log" | tr '\n' ' ')"
fi
if ( cd "$wt" && CT_SOURCE_DIR="$wt" CT_NO_SRC=1 sh ./install.sh --prefix "$work/h-b1/prefix" ) \
        >"$work/h-b1.log" 2>&1; then
    if [ -e "$work/h-b1/share/ct/src" ]; then
        bad "CT_NO_SRC=1 still kept a source tree"
    else
        ok "CT_NO_SRC=1 keeps no source tree"
    fi
else
    bad "a CT_NO_SRC=1 install failed" "$(tail -n 3 "$work/h-b1.log" | tr '\n' ' ')"
fi

# H-c: two refs coexist and a same-version reinstall replaces the tree.
sha40=$(git rev-parse HEAD)
if ( cd "$wt" && CT_SOURCE_DIR="$wt" sh ./install.sh --prefix "$work/h-c/prefix" -V "$tag" ) \
        >"$work/h-c-1.log" 2>&1; then
    printf 'stale\n' >"$work/h-c/share/ct/src/$tag/.reinstall-marker"
    if ( cd "$wt" && CT_SOURCE_DIR="$wt" sh ./install.sh --prefix "$work/h-c/prefix" -V "$tag" ) \
            >"$work/h-c-2.log" 2>&1; then
        ok "a same-version reinstall succeeds"
    else
        bad "a same-version reinstall failed" "$(tail -n 3 "$work/h-c-2.log" | tr '\n' ' ')"
    fi
    if [ -e "$work/h-c/share/ct/src/$tag/.reinstall-marker" ]; then
        bad "a same-version reinstall kept stale files (the tree was not replaced)"
    else
        ok "a same-version reinstall replaces the tree (no stale file)"
    fi
    if ( cd "$wt" && CT_SOURCE_DIR="$wt" sh ./install.sh --prefix "$work/h-c/prefix" -V "$sha40" ) \
            >"$work/h-c-3.log" 2>&1; then
        if [ -f "$work/h-c/share/ct/src/$tag/examples/01_greeter/greeter.ct" ] &&
           [ -f "$work/h-c/share/ct/src/$sha40/examples/01_greeter/greeter.ct" ]; then
            ok "two refs coexist under share/ct/src (v tag and 40-char commit)"
        else
            bad "two refs did not both keep their tree" "$(ls "$work/h-c/share/ct/src" 2>/dev/null | tr '\n' ' ')"
        fi
    else
        bad "the second-ref install failed" "$(tail -n 3 "$work/h-c-3.log" | tr '\n' ' ')"
    fi
    if grep -qx "tarball=local" "$work/h-c/share/ct/src/$tag/.ct-install-manifest" 2>/dev/null; then
        ok "a CT_SOURCE_DIR install records tarball=local in the manifest"
    else
        bad "a CT_SOURCE_DIR install has no tarball=local manifest line"
    fi
else
    bad "the SH-228 H-c install failed" "$(tail -n 3 "$work/h-c-1.log" | tr '\n' ' ')"
fi

# H-e: a pre-set share/ct/src symlink is refused before any destructive step
# (SEC-14 family: the source tree is a new write root in the install tree).
newcase src-dir
mkdir -p "$sec/src-dir/p/share/ct"
ln -s "$sec/src-dir/victim" "$sec/src-dir/p/share/ct/src"
try_install src-dir "$sec/src-dir/p/bin"
if [ "$rc" -eq 0 ]; then
    bad "a share/ct/src symlink was accepted"
elif ! intact src-dir; then
    bad "a share/ct/src symlink install wrote through to its target"
else
    ok "a share/ct/src symlink is refused (rc=$rc), the target is untouched"
fi

# H-d: CT_SRC_DIR redirects the share/ct/src root.
if ( cd "$wt" && CT_SOURCE_DIR="$wt" CT_SRC_DIR="$work/h-d/custom-src" \
        sh ./install.sh --prefix "$work/h-d/prefix" ) >"$work/h-d.log" 2>&1; then
    if [ -f "$work/h-d/custom-src/$tag/examples/01_greeter/greeter.ct" ] &&
       [ ! -e "$work/h-d/share/ct/src" ]; then
        ok "CT_SRC_DIR redirects the kept source tree"
    else
        bad "CT_SRC_DIR did not redirect the kept source tree" \
            "$(ls "$work/h-d/custom-src" "$work/h-d/share/ct" 2>/dev/null | tr '\n' ' ')"
    fi
else
    bad "a CT_SRC_DIR install failed" "$(tail -n 3 "$work/h-d.log" | tr '\n' ' ')"
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'check-install: OK (seed-built ct, clean copy, version %s)\n' "$version"
else
    printf 'check-install: FAIL (%d failure(s))\n' "$fail"
fi
[ "$fail" -eq 0 ]
