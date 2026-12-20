#!/bin/sh
# SH-225 C5/C6: CharStr::as_str() borrows a Str; CharStr::to_string() owns a String.
# Usage: sh test/ast/sh225_c56.sh <ct-ast>
set -u
ct=${1:?usage: sh225_c56.sh <ct-ast>}
case "$ct" in /*) ;; *) ct=$(cd "$(dirname "$ct")" && pwd)/$(basename "$ct") ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/sh225c56.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"
cat >"$work/main.ct" <<'CT'
int main(void)
{
    char *p = "abc";
    Str s = p.as_str();
    String t = p.to_string();
    if (s.len != 3 || t.len != 3) return 1;
    char buf[4];
    if (t.to_char_str(buf, 4) != 3 || buf[0] != 'a' || buf[3] != 0) return 2;
    if (s.to_char_str(buf, 3) != -1) return 3;
    t.release();
    return 0;
}
CT
if ( cd "$work" && "$ct" build main.ct -o main.bin ) >"$work/build.log" 2>&1 && "$work/main.bin"; then
    echo "sh225_c56: OK (CharStr::as_str / to_string)"
else
    echo "FAIL sh225_c56: $(head -4 "$work/build.log")" >&2
    exit 1
fi
