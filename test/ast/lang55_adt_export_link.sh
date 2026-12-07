#!/bin/sh
# LANG-55 P0: an owning pub ADT exports external-linkage retain/release
# prototypes from its public header, and a consumer links.
#
# Usage: sh test/ast/lang55_adt_export_link.sh <ct-ast>
set -u
ctast=${1:?usage: lang55_adt_export_link.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang55.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
export CT_C_BOUNDARY=allow
fail=0

mkdir -p "$work/lib"
cat >"$work/lib/x.h.ct" <<'CT'
pub enum V { VNull(), VStr(String s), VArr(Vec<int> items) }
pub V make_v(Str s) { return V.VStr(s.to_string()); }
pub int take_v(V v) {
    match (v) {
        V.VStr(s) => { return s.len(); }
        V.VArr(a) => { return a.len(); }
        _ => { return -1; }
    }
}
CT
cat >"$work/prog.ct" <<'CT'
import x;
int main(void) {
    V v = make_v("abc");
    printf("take=%d\n", take_v(v));
    return 0;
}
CT

if ! ( cd "$work" && "$ctast" build -I lib prog.ct -o prog ) >"$work/build.log" 2>&1; then
    echo "FAIL lang55/link: build failed"
    sed -n '1,12p' "$work/build.log" >&2
    exit 1
fi

hdr="$work/.ctbuild/x.h"
if [ ! -f "$hdr" ]; then
    echo "FAIL lang55/link: generated header missing"
    exit 1
fi
if grep -Eq '^static[[:space:]]+.*ct_V_(retain|release)\(' "$hdr"; then
    echo "FAIL lang55/link: public retain/release prototype is static"
    grep -n 'ct_V_\(retain\|release\)' "$hdr" >&2
    exit 1
fi
if ! out=$( cd "$work" && ./prog 2>&1 ); then
    echo "FAIL lang55/link: program did not run"
    echo "$out" >&2
    exit 1
fi
case "$out" in
    take=3) echo "ok   lang55/link ($out)" ;;
    *) echo "FAIL lang55/link: got '$out', want take=3"; exit 1 ;;
esac
