#!/usr/bin/env bash
# S5.5-02: `#c-name` maps the emitted C tag everywhere (definition, forward,
# reference, method receiver); a file without the directive keeps the source tag.
set -u
CT=${1:?usage: s55_cname.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/s55cname.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/T"
cd "$tmp" || exit 1
if ! TMPDIR="$tmp/T" "$CT" build -I "$root/selfhost/ct-ast" "$root/test/ast/s55_cname.ct" -o "$tmp/a.out" >"$tmp/build.log" 2>&1; then
    echo "FAIL s55cname: build failed" >&2
    cat "$tmp/build.log" >&2
    exit 1
fi
c="$tmp/.ctbuild/s55_cname.c"
[ -f "$c" ] || { echo "FAIL s55cname: no emitted C" >&2; exit 1; }
grep -q 'struct ct_s55_foo {' "$c" || { echo "FAIL s55cname: definition not mapped" >&2; exit 1; }
grep -q 'struct ct_s55_foo f;' "$c" || { echo "FAIL s55cname: local reference not mapped" >&2; exit 1; }
grep -q 'struct ct_s55_foo \*self' "$c" || { echo "FAIL s55cname: receiver not mapped" >&2; exit 1; }
if grep -q 'struct S55Foo' "$c"; then echo "FAIL s55cname: source tag leaked" >&2; exit 1; fi
if ! "$tmp/a.out"; then echo "FAIL s55cname: program returned non-zero" >&2; exit 1; fi
# no-directive regression: the source tag stays
sed '1d' "$root/test/ast/s55_cname.ct" > "$tmp/plain.ct"
if ! TMPDIR="$tmp/T" "$CT" build -I "$root/selfhost/ct-ast" "$tmp/plain.ct" -o "$tmp/b.out" >"$tmp/build2.log" 2>&1; then
    echo "FAIL s55cname: no-directive build failed" >&2; cat "$tmp/build2.log" >&2; exit 1
fi
grep -q 'struct S55Foo {' "$tmp/.ctbuild/plain.c" || { echo "FAIL s55cname: no-directive tag changed" >&2; exit 1; }
# a directive before a non-struct is a hard diagnostic, not a silent drop
printf '#c-name ct_x\ntypedef int Foo;\n' > "$tmp/td.ct"
if TMPDIR="$tmp/T" "$CT" build -I "$root/selfhost/ct-ast" "$tmp/td.ct" -o "$tmp/td.out" >"$tmp/td.log" 2>&1; then
    echo "FAIL s55cname: typedef #c-name was accepted" >&2; exit 1
fi
grep -q '#c-name must immediately precede a struct declaration' "$tmp/td.log" \
    || { echo "FAIL s55cname: no non-struct diagnostic" >&2; cat "$tmp/td.log" >&2; exit 1; }
# two units demanding different C names for one source type is a hard error
printf '#c-name ct_a\nstruct Foo {\n    int x;\n}\n' > "$tmp/ca.ct"
printf '#c-name ct_b\nstruct Foo {\n    int y;\n}\n' > "$tmp/cb.ct"
if TMPDIR="$tmp/T" "$CT" build -I "$root/selfhost/ct-ast" "$tmp/ca.ct" "$tmp/cb.ct" -o "$tmp/c.out" >"$tmp/c.log" 2>&1; then
    echo "FAIL s55cname: conflicting #c-name accepted" >&2; exit 1
fi
grep -q 'conflicting #c-name for this type' "$tmp/c.log" \
    || { echo "FAIL s55cname: no conflict diagnostic" >&2; cat "$tmp/c.log" >&2; exit 1; }
echo "s55cname: OK (definition/reference/receiver mapped; no-directive regression; typedef + conflict diagnostics)"
