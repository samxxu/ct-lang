#!/usr/bin/env bash
# PKG-28: a legal `c-boundary` key is not an unknown manifest key.
#
# `docs/package-guide.md` §2 lists `c-boundary` as a legal optional key (values
# `strict` / `allow`), and `ct build` / `ct pkg check` already read it, but
# `pkgo_read_manifest` never added it to its known-key set. `ct get` therefore
# warned `has unknown key 'c-boundary'` for every package that declares it.
#
# The probe pins the repaired parser and its boundary:
#   A1  `c-boundary = allow` installs with no parser diagnostic at all;
#   A2  `c-boundary = strict` (with padding around the value) does the same;
#   A3  an unknown value is still reported, with a fixed diagnostic of its own
#       (`has invalid value ... for key 'c-boundary'`), not the unknown-key one;
#   A4  a genuinely unknown key (`c-boundry`) still warns `has unknown key`;
#   A5  the legal cases keep the install result, `ct.lock` row and store copy a
#       plain package produces (`ct verify` re-reads all of them).
#
# The fixture lives in `test/pkg/fixtures/pkg28_cboundary`; every case is copied
# under mktemp -d, so the worktree is never written. `CT_AST` is required and an
# absent binary is an explicit failure (D-010-C).
#
# Usage:
#   CT_AST=/path/to/ct-ast bash test/pkg/pkg28_cboundary.sh

set -u

root="$(cd "$(dirname "$0")/../.." && pwd)"
fix="$root/test/pkg/fixtures/pkg28_cboundary"
ct="${CT_AST:-}"

if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    printf 'pkg28-cboundary: CT_AST must name an executable ct-ast (got %s)\n' \
        "${ct:-<empty>}" >&2
    exit 1
fi
# Cases cd into throwaway projects, so pin the compiler down absolutely.
ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct")

work="$(mktemp -d "${TMPDIR:-/tmp}/ct-pkg28cb.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

home="$work/home"
cthome="$work/cthome"
mkdir -p "$home" "$cthome" "$work/pkgs" || exit 1
cp -R "$fix"/. "$work/pkgs/" || exit 1

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$*"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s\n' "$*"; }

# get_case <fixture> <project-name>
# Stages a one-package project and runs `ct get ../pkgs/<fixture>` in it.
get_case() {
    name=$1
    proj="$work/proj-$name"
    mkdir -p "$proj" || return 2
    printf 'name = demo\nversion = 0.1.0\n' >"$proj/ct.pkg"
    ( cd "$proj" && HOME="$home" CT_HOME="$cthome" \
        "$ct" get "../pkgs/$name" >"$work/$name.out" 2>"$work/$name.err" )
}

store_ok() { # <fixture> <manifest-name>
    [ -f "$cthome/pkg/ct/$2/0.1.0/ct.pkg" ] \
        && [ -f "$cthome/pkg/ct/$2/0.1.0/$2.c" ]
}

lock_ok() { # <fixture> <manifest-name>
    grep -q "^ct/$2 0\\.1\\.0 dir " "$work/proj-$1/ct.lock" 2>/dev/null
}

# --- A1: a legal `allow` value is silent ----------------------------------
if get_case allow; then
    if [ -z "$(cat "$work/allow.err")" ]; then
        ok "A1 c-boundary = allow parses without a diagnostic"
    else
        bad "A1 unexpected stderr: $(cat "$work/allow.err")"
    fi
    if store_ok allow cballow && lock_ok allow cballow; then
        ok "A1 the package still lands in the store and ct.lock"
    else
        bad "A1 store/ct.lock missing for cballow"
    fi
    if ( cd "$work/proj-allow" && HOME="$home" CT_HOME="$cthome" \
            "$ct" verify >"$work/allow.v.out" 2>"$work/allow.v.err" ); then
        ok "A1 ct verify accepts the c-boundary package"
    else
        bad "A1 ct verify failed: $(cat "$work/allow.v.err")"
    fi
    if ( cd "$work/proj-allow" && HOME="$home" CT_HOME="$cthome" \
            "$ct" install >"$work/allow.i.out" 2>"$work/allow.i.err" ) \
       && grep -Fq "build" "$work/allow.i.out"; then
        ok "A1 ct install prints the same build command"
    else
        bad "A1 ct install failed: $(cat "$work/allow.i.err")"
    fi
else
    bad "A1 ct get refused c-boundary = allow: $(cat "$work/allow.err")"
fi

# --- A2: `strict` is legal too, and a padded value is still the same value -
if get_case strict; then
    if [ -z "$(cat "$work/strict.err")" ]; then
        ok "A2 c-boundary = strict parses without a diagnostic"
    else
        bad "A2 unexpected stderr: $(cat "$work/strict.err")"
    fi
    if store_ok strict cbstrict && lock_ok strict cbstrict; then
        ok "A2 the strict package lands in the store and ct.lock"
    else
        bad "A2 store/ct.lock missing for cbstrict"
    fi
else
    bad "A2 ct get refused c-boundary = strict: $(cat "$work/strict.err")"
fi

# --- A3: an unknown value keeps its own fixed diagnostic -------------------
if get_case bogus; then
    if grep -Fq "has invalid value 'bogus' for key 'c-boundary'" "$work/bogus.err"; then
        ok "A3 an unknown c-boundary value reports the fixed invalid-value diagnostic"
    else
        bad "A3 missing invalid-value diagnostic: $(cat "$work/bogus.err")"
    fi
    if grep -Fq "unknown key 'c-boundary'" "$work/bogus.err"; then
        bad "A3 a known key was reported as unknown: $(cat "$work/bogus.err")"
    else
        ok "A3 c-boundary is not reported as an unknown key"
    fi
    if store_ok bogus cbbogus; then
        ok "A3 the warning still installs the package"
    else
        bad "A3 the bogus-value package did not reach the store"
    fi
else
    bad "A3 ct get refused an unknown c-boundary value: $(cat "$work/bogus.err")"
fi

# --- A4: a genuinely unknown key still warns (PKG-3 regression) -----------
if get_case unknown; then
    if grep -Fq "has unknown key 'c-boundry'" "$work/unknown.err"; then
        ok "A4 an unknown key still reports the unknown-key diagnostic"
    else
        bad "A4 missing unknown-key diagnostic: $(cat "$work/unknown.err")"
    fi
    if grep -Fq "invalid value" "$work/unknown.err"; then
        bad "A4 an unknown key was reported as an invalid value: $(cat "$work/unknown.err")"
    else
        ok "A4 the unknown-key path is not the invalid-value path"
    fi
    if store_ok unknown cbunknown; then
        ok "A4 the unknown-key warning still installs the package"
    else
        bad "A4 the unknown-key package did not reach the store"
    fi
else
    bad "A4 ct get refused a manifest with an unknown key: $(cat "$work/unknown.err")"
fi

printf '\n'
if [ "$fail" -eq 0 ]; then
    printf 'pkg28-cboundary: OK (%d assertion(s))\n' "$pass"
    exit 0
fi
printf 'pkg28-cboundary: FAIL (%d of %d assertion(s))\n' "$fail" "$((pass + fail))"
exit 1
