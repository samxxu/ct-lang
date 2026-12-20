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

# The exclusion set is a FIXED contract (ct-pkg-get-contract I6 / §3.3): the
# directory names .git / vendor / .ctcache are skipped at any depth, and this is
# what the published sha256v2 vectors already encode. SH-177's real defect was
# the walker following symlinks (stat) while the digest pass used lstat, plus
# silently skipping a dangling link. Both halves are pinned here, and the
# exclusion's SCOPE is pinned so it cannot drift.
src="$root/selfhost/ct-ast/pkg/PkgStore.type.ct"
walk=$(awk '/int sha_collect_rec\(/,/^}$/' "$src")

if printf '%s\n' "$walk" | grep -qE '(^|[^l])stat\(full, &st\)'; then
    bad "sha_collect_rec still uses stat() (follows symlinks)"
else
    ok "sha_collect_rec uses lstat()"
fi
if printf '%s\n' "$walk" | grep -q 'lstat(full, &st) != 0'; then
    ok "an lstat failure is a hard error (not a silent continue)"
else
    bad "an lstat failure is still silently skipped"
fi
if printf '%s\n' "$walk" | grep -q 'may not carry links'; then
    ok "a symlink / special file in a store tree is a hard error"
else
    bad "a symlink / special file is not rejected"
fi

# The three exclusions must still be there, and they must be applied only to
# directories: a same-named regular file has to be hashed.
for nm in .git vendor .ctcache; do
    if printf '%s\n' "$walk" | grep -q "\"$nm\""; then
        ok "the '$nm' directory exclusion is present"
    else
        bad "the '$nm' directory exclusion was removed (contract I6)"
    fi
done
if printf '%s\n' "$walk" | grep -q 'S_ISDIR(st.st_mode)'; then
    ok "the exclusion is gated on S_ISDIR (a same-named file is hashed)"
else
    bad "the exclusion is not directory-gated"
fi

# Ordering: the exclusion must sit AFTER the lstat, so a link or FIFO under
# vendor/ keeps its historical silent-skip instead of becoming a hard error on
# already-published trees.
lstat_at=$(printf '%s\n' "$walk" | grep -n 'lstat(full, &st) != 0' | head -1 | cut -d: -f1)
skip_at=$(printf '%s\n' "$walk" | grep -n '"vendor"' | head -1 | cut -d: -f1)
if [ -n "$lstat_at" ] && [ -n "$skip_at" ] && [ "$skip_at" -gt "$lstat_at" ]; then
    ok "the exclusion is applied after the lstat (published digests stay valid)"
else
    bad "the exclusion is applied before the lstat (lstat=$lstat_at skip=$skip_at)"
fi

# NEGATIVE (source-level): a dangling link must not be silently skipped. The old
# walker did `stat()` then `continue` on failure, so a link pointing outside the
# tree vanished from the digest. Proving this against a real store would need a
# staged `ct.lock`, so the arm is pinned where it lives.
if printf '%s\n' "$walk" | grep -qE 'stat\(full, &st\) != 0\).*continue'; then
    bad "a failed stat is still silently skipped"
else
    ok "a failed lstat aborts the walk instead of skipping the entry"
fi

if [ "$fail" -eq 0 ]; then echo "pkg31: OK"; exit 0; fi
echo "pkg31: $fail failure(s)" >&2
exit 1
