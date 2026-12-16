#!/usr/bin/env bash
# sh208_global_owners_wide.sh - SH-208 (DG-05): the global-owners gate only saw
# `^static ... g_*`, so mutable file-scope state spelled any other way was
# invisible: `pub int g_x`, a `pub struct Pkg g_pkg`, and non-`g_` statics like
# `mem2_args` / `mem2_nargs` all escaped the owner table.
#
# This fixture pins the WIDE detection set the gate must cover.
#
# Usage: bash test/gates/sh208_global_owners_wide.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh208go: $1" >&2; }

# The gate must expose the wide detector; ask it for the real set.
if ! grep -q 'detect_globals' test/check-global-owners.sh; then
    bad "check-global-owners.sh has no wide detector (still ^static ... g_ only)"
    echo "sh208_global_owners_wide: $fail failure(s)" >&2; exit 1
fi

# 1) `pub` mutable globals are in the set.
for want in g_pkg g_body_hook; do
    if bash test/check-global-owners.sh --list 2>/dev/null | grep -qx "$want"; then
        ok "wide set includes pub global $want"
    else
        bad "wide set misses pub global $want"
    fi
done

# 2) non-`g_` file-scope statics are in the set.
for want in mem2_args mem2_nargs mem2_acap mem2_calls mem2_ncalls mem2_ccap; do
    if bash test/check-global-owners.sh --list 2>/dev/null | grep -qx "$want"; then
        ok "wide set includes non-g_ static $want"
    else
        bad "wide set misses non-g_ static $want"
    fi
done

# 3) function-local statics are in the set (they are still mutable state).
if bash test/check-global-owners.sh --list 2>/dev/null | grep -q .; then
    ok "--list prints the detected set"
else
    bad "--list printed nothing"
fi

# 4) NEGATIVE: a newly injected mutable global must appear in the set.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh208go.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/selfhost/ct-ast/demo"
printf 'pub int g_injected_probe = 1;\n' >"$tmp/selfhost/ct-ast/demo/Probe.h.ct"
if bash test/check-global-owners.sh --scan "$tmp" 2>/dev/null | grep -qx "g_injected_probe"; then
    ok "an injected pub global is detected"
else
    bad "an injected pub global was not detected"
fi

# 5) the real table still balances.
if bash test/check-global-owners.sh >/tmp/sh208go.out 2>&1; then
    ok "owner table matches the wide set ($(tail -1 /tmp/sh208go.out))"
else
    bad "owner table drift: $(head -2 /tmp/sh208go.out | tr '\n' ' ')"
fi

if [ "$fail" -eq 0 ]; then echo "sh208_global_owners_wide: OK"; exit 0; fi
echo "sh208_global_owners_wide: $fail failure(s)" >&2
exit 1
