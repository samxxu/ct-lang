#!/bin/sh
#
# SH-142 evidence: `pir_write_index`'s `tmpname` is command-scope owned, not
# leaked.
#
# The 2026-12-05 review counted `pkg_pathf(...)` as a leak because no explicit
# `free(tmpname)` follows it. `pkg_pathf` does not return a raw malloc: it
# registers the block in `g_pkg.owned`, and `ct_index_refresh` calls
# `pkgo_owned_free(&g_pkg)` after `pkg_index_refresh` returns on every path.
# This probe pins that ownership so a future change cannot turn the claim back
# into a real leak:
#
#   * success path (`index refresh` writes the file) and `fopen`-failure path
#     both run under leaks(1) / LeakSanitizer with no `pkg_pathf` /
#     `pir_write_index` frame;
#   * the source still routes `tmpname` through `pkg_pathf` and the wrapper
#     still calls `pkgo_owned_free`.
#
# Usage: sh test/pkg/sh142_tmpname_owned.sh <ct-ast>

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
ct=${1:-}
if [ -z "$ct" ] || [ ! -x "$ct" ]; then
    echo "FAIL sh142: usage: sh test/pkg/sh142_tmpname_owned.sh <ct-ast>" >&2
    exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-sh142.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# Minimal package tree: the index row only needs a readable ct.pkg plus the
# ns-root directory.
mkdir -p "$work/pkg/src"
cat >"$work/pkg/ct.pkg" <<'PKG'
name = hello
publisher = demo
version = 0.1.0
ns-root = src
PKG
printf 'pkg ../git/hello.git v0.1.0\n' >"$work/packages.txt"

if "$ct" index refresh --packages "$work/packages.txt" --out "$work/index.txt" \
        >"$work/ok.out" 2>&1; then
    :
else
    echo "FAIL sh142: the success-path index refresh failed"
    sed -n '1,5p' "$work/ok.out"
    exit 1
fi

# Missing parent directory: `fopen(tmpname)` fails, the exact path the review
# named. The entry point must still release the owned pool.
"$ct" index refresh --packages "$work/packages.txt" --out "$work/no-such-dir/index.txt" \
    >"$work/fail.out" 2>&1
fail_rc=$?
if [ "$fail_rc" -ne 2 ]; then
    echo "FAIL sh142: the fopen-failure path exited $fail_rc (expected 2)"
    sed -n '1,5p' "$work/fail.out"
    exit 1
fi

if command -v leaks >/dev/null 2>&1; then
    leaks --atExit -- "$ct" index refresh --packages "$work/packages.txt" \
        --out "$work/index2.txt" >"$work/leaks-ok.log" 2>&1
    leaks --atExit -- "$ct" index refresh --packages "$work/packages.txt" \
        --out "$work/no-such-dir/index2.txt" >"$work/leaks-fail.log" 2>&1
    if grep -Eq 'pkg_pathf|pir_write_index|tmpname' "$work/leaks-ok.log" "$work/leaks-fail.log"; then
        echo "FAIL sh142: a tmpname allocation frame appears in the leak report"
        grep -E 'pkg_pathf|pir_write_index|tmpname|ROOT LEAK' \
            "$work/leaks-ok.log" "$work/leaks-fail.log" | head -12
        exit 1
    fi
    if ! grep -q '0 leaks for 0 total leaked bytes' "$work/leaks-ok.log" \
       || ! grep -q '0 leaks for 0 total leaked bytes' "$work/leaks-fail.log"; then
        echo "FAIL sh142: leaks(1) did not report a clean exit"
        grep -E 'leaks for|ROOT LEAK' "$work/leaks-ok.log" "$work/leaks-fail.log" | head -8
        exit 1
    fi
    tool="leaks"
elif command -v nm >/dev/null 2>&1 && nm "$ct" 2>/dev/null | grep -q '__asan_init'; then
    ASAN_OPTIONS="detect_leaks=1:halt_on_error=0" \
        "$ct" index refresh --packages "$work/packages.txt" \
        --out "$work/index2.txt" >"$work/leaks-ok.log" 2>&1
    ASAN_OPTIONS="detect_leaks=1:halt_on_error=0" \
        "$ct" index refresh --packages "$work/packages.txt" \
        --out "$work/no-such-dir/index2.txt" >"$work/leaks-fail.log" 2>&1
    if grep -q 'detect_leaks is not supported' "$work/leaks-ok.log"; then
        printf 'skip sh142: this platform has no LeakSanitizer and no leaks(1)\n'
        exit 0
    fi
    if grep -Eq 'pkg_pathf|pir_write_index|tmpname' "$work/leaks-ok.log" "$work/leaks-fail.log"; then
        echo "FAIL sh142: a tmpname allocation frame appears in the LeakSanitizer report"
        grep -E 'pkg_pathf|pir_write_index|tmpname|leak of' \
            "$work/leaks-ok.log" "$work/leaks-fail.log" | head -12
        exit 1
    fi
    tool="lsan"
else
    printf 'skip sh142: neither leaks(1) nor an ASan-instrumented ct-ast is available\n'
    exit 0
fi

# Ownership shape: a raw `malloc` for tmpname (or a wrapper without the pool
# release) would make the runtime leg above unable to see a real leak.
ptext="$root/selfhost/ct-ast/pkg/PkgText.h.ct"
ph="$root/selfhost/ct-ast/pkg/Pkg.h.ct"
if ! grep -q 'out = (char \*)pkgo_owned_alloc(self' "$ptext"; then
    echo "FAIL sh142: pkg_pathf no longer allocates from the owned pool"
    exit 1
fi
if ! awk '/^int ct_index_refresh\(/,/^}/' "$ph" | grep -q 'pkgo_owned_free(&g_pkg)'; then
    echo "FAIL sh142: ct_index_refresh no longer releases the owned pool"
    exit 1
fi

printf 'ok   sh142: tmpname is freed through the command-scope owned pool (success + fopen failure, %s)\n' "$tool"
exit 0
