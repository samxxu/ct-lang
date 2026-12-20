#!/bin/sh
# SH-225 C8: argument-position String / CharStr / Str -> Str by-value conversion.
# Usage: sh test/ast/sh225_c8.sh <ct-ast>
set -u
ct=${1:?usage: sh225_c8.sh <ct-ast>}
case "$ct" in /*) ;; *) ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh225c8.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"
cat >"$work/main.ct" <<'CT'
int size(Str s) { return s.len; }
int main(void)
{
    char *p = "abc";
    String sold = "def".to_string();
    Str v = "ghi";
    if (size(p) != 3) return 1;
    if (size(sold) != 3) return 2;
    if (size(v) != 3) return 3;
    if (size("jkl") != 3) return 4;
    sold.release();
    return 0;
}
CT
if ( cd "$work" && "$ct" build main.ct -o main.bin ) >"$work/build.log" 2>&1 && "$work/main.bin"; then
    echo "sh225_c8: OK (String/CharStr/Str -> Str argument conversion)"
else
    echo "FAIL sh225_c8: $(head -6 "$work/build.log")" >&2
    exit 1
fi
