#!/bin/sh
# SH-224: `.format()` uses the Str view parts array and a single ct_str_format call.
# Usage: sh test/ast/sh224_format_single_alloc.sh <ct-ast>
set -u
ct=${1:?usage: sh224_format_single_alloc.sh <ct-ast>}
case "$ct" in /*) ;; *) ct=$(cd -- "$(dirname "$ct")" && pwd)/$(basename "$ct") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh224fmt.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"
cat >"$work/main.ct" <<'CT'
int main(void)
{
    String who = "Ct";
    int n = 7;
    char *tag = "x";
    String s = "hi {who}, n={n}, {tag}.".format();
    s.println();
    s.release();
    return 0;
}
CT
mkdir -p "$work/out"
if ! ( cd "$work" && "$ct" build --emit-c main.ct -o out ) >"$work/build.log" 2>&1; then
    echo "FAIL sh224: build failed: $(head -4 "$work/build.log")" >&2
    exit 1
fi
c="$work/out/main.c"
if ! grep -q 'ct_str_format(' "$c"; then
    echo "FAIL sh224: generated C has no ct_str_format call" >&2
    exit 1
fi
if grep -q 'ct_str_append' "$c"; then
    echo "FAIL sh224: generated C still uses ct_str_append builder" >&2
    exit 1
fi
if ! ( cd "$work" && "$ct" build main.ct -o main.bin ) >"$work/runbuild.log" 2>&1; then
    echo "FAIL sh224: runtime build failed: $(head -4 "$work/runbuild.log")" >&2
    exit 1
fi
if ! "$work/main.bin" >"$work/out.txt" 2>"$work/err.txt"; then
    echo "FAIL sh224: run failed: $(head -3 "$work/err.txt")" >&2
    exit 1
fi
if [ "$(cat "$work/out.txt")" != "hi Ct, n=7, x." ]; then
    echo "FAIL sh224: output differs: $(cat "$work/out.txt")" >&2
    exit 1
fi
echo "sh224_format_single_alloc: OK (Str parts + ct_str_format)"
