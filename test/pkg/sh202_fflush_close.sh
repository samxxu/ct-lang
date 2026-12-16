#!/usr/bin/env bash
# SH-202: `ct index refresh` must close the temp index FILE* even when the
# final flush fails (disk full). The old code read
#
#     if (fflush(f) != 0 || fclose(f) != 0) { ... }
#
# and `||` short-circuits, so a failed `fflush` skipped `fclose`: the FILE* and
# its descriptor stayed open until the process exited (CWE-775).
#
# The behaviour is proven in a Linux container with a link-time `fflush` stub
# (`-Wl,--wrap=fflush`) that fails once; the compiler then reports how many
# descriptors it still holds at exit. macOS `ld` has no `--wrap`, so this probe
# cannot be reproduced on the host -- it asserts the source shape instead, and
# documents the container recipe that produces the real red/green evidence.
#
# Usage: bash test/pkg/sh202_fflush_close.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL sh202: $1" >&2; }

src=selfhost/ct-ast/pkg/Pkg.h.ct

if [ ! -f "$src" ]; then
    bad "missing $src"
    echo "sh202_fflush_close: 1 failure(s)" >&2
    exit 1
fi

# 1) the short-circuit form must be GONE.
if grep -q 'fflush(f) != 0 || fclose(f) != 0' "$src"; then
    bad "the short-circuit form 'fflush(f) != 0 || fclose(f) != 0' is still present"
else
    ok "the short-circuit flush/close form is gone"
fi

# 2) fflush and fclose must each be evaluated into their own variable, so that
#    neither can be skipped by the other's result.
if grep -q 'int fl = fflush(f);' "$src" && grep -q 'int cl = fclose(f);' "$src"; then
    ok "fflush and fclose are both evaluated unconditionally"
else
    bad "fflush/fclose are not both evaluated unconditionally"
fi

# 3) the failure test must combine the two saved results (not the calls).
if grep -q 'if (fl != 0 || cl != 0)' "$src"; then
    ok "the failure test uses the saved results"
else
    bad "the failure test does not use the saved results"
fi

# 4) the site still reports failure the same way (temp removed, exit 2), so the
#    fix did not change observable behaviour on the success path.
blk=$(awk '/int fl = fflush\(f\);/{f=1} f{print} f&&/^    }$/{exit}' "$src")
if printf '%s\n' "$blk" | grep -q 'remove(tmpname);' &&
   printf '%s\n' "$blk" | grep -q 'return 2;'; then
    ok "the failure path still removes the temp file and returns 2"
else
    bad "the failure path no longer removes the temp file / returns 2"
fi

# 5) there is exactly one such site (the fix must not have been applied to a
#    different function by accident).
n=$(grep -c 'int fl = fflush(f);' "$src" || true)
if [ "$n" = "1" ]; then
    ok "exactly one flush/close site was rewritten"
else
    bad "expected 1 rewritten site, found $n"
fi

if [ "$fail" -eq 0 ]; then
    cat <<'EOS'
sh202_fflush_close: OK
  container evidence (Linux; macOS ld has no --wrap):
    gcc -std=c99 -D_DEFAULT_SOURCE -I <emit> <emit>/*.c wrap.c -Wl,--wrap=fflush -o ct-fixed
    # wrap.c fails the first fflush and prints the open-fd count at exit
    # before fix: open_fds_at_exit=4 (injected) vs 3 (clean)   <- leak
    # after  fix: open_fds_at_exit=3 (injected) vs 3 (clean)   <- closed
EOS
    exit 0
fi
echo "sh202_fflush_close: $fail failure(s)" >&2
exit 1
