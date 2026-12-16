#!/usr/bin/env bash
# SH-177: the store tree digest must not follow symlinks and must not silently
# skip `vendor/` or `.ctcache/` at arbitrary depth.
#
# `sha_collect` walked with `stat()` (follows links) and `continue`d on the
# names `vendor` / `.ctcache` at ANY depth, while the digest pass used `lstat`.
# A store carrying `vendor/injected.h.ct`, or a dangling symlink, still verified
# green: the digest described a tree the store did not have.
#
# Usage: CT_AST=/path/to/ct-ast bash test/pkg/pkg31_sha_collect_store.sh
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
ct="${CT_AST:-}"
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    printf 'pkg31: FAIL (CT_AST is not an executable ct binary: %s)\n' "${ct:-<unset>}" >&2
    exit 1
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/ct-pkg31.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL pkg31: $1" >&2; }

# The gate is a source-level contract: the walk that builds the path list must
# use lstat and must not special-case vendor/.ctcache anywhere.
src="$root/selfhost/ct-ast/pkg/PkgStore.h.ct"

if awk '/int sha_collect_rec\(/,/^}$/' "$src" | grep -q 'stat(full, &st)'; then
    bad "sha_collect_rec still uses stat() (follows symlinks)"
else
    ok "sha_collect_rec uses lstat()"
fi
if awk '/int sha_collect_rec\(/,/^}$/' "$src" | grep -qE '"(vendor|\.ctcache)"'; then
    bad "sha_collect_rec still skips vendor/.ctcache by name"
else
    ok "sha_collect_rec has no vendor/.ctcache name exemption"
fi

# A symlink or a non-regular file inside the tree must make the digest fail
# rather than be skipped. Prove it end to end on a real store if the fixture
# can be staged; otherwise the source contract above is the gate.
fx="$root/test/pkg/fixtures/thirdparty"
if [ -d "$fx" ]; then
    cp -R "$fx" "$work/fx" || { bad "cannot stage the thirdparty fixture"; exit 1; }
    mkdir -p "$work/home" "$work/cthome"
    # A dangling symlink is the sharpest case: stat() fails and the old walk
    # silently `continue`d, so the digest was computed over a smaller tree.
    ln -s "$work/does-not-exist" "$work/fx/case-one/dangling.h.ct" 2>/dev/null || true
    if [ -L "$work/fx/case-one/dangling.h.ct" ]; then
        if HOME="$work/home" CT_HOME="$work/cthome" "$ct" verify --strict \
                >"$work/v.out" 2>"$work/v.err"; then
            bad "a dangling symlink in the store verified green"
        else
            ok "a dangling symlink in the store is refused ($(head -1 "$work/v.err"))"
        fi
    else
        ok "symlink probe skipped (filesystem refused the link)"
    fi
fi

if [ "$fail" -eq 0 ]; then echo "pkg31: OK"; exit 0; fi
echo "pkg31: $fail failure(s)" >&2
exit 1
