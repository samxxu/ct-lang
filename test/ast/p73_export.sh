#!/bin/sh
# PH-73-R1 (LANG-9) / LANG-51 (D-037 direction C): field-level `pub` no longer
# produces a dual view. A `pub struct` that mixes `pub` and non-`pub` fields is
# opaque: the header carries only `struct X;` and a pointer API, the unit's
# `.c` carries the full layout, and by-value use (including the definition
# unit) is a Ct error. `#ifdef CT_UNIT_PRIVATE` must never appear again.
#
# Usage: sh test/ast/p73_export.sh <ct-ast>
set -u
ctast=${1:?usage: p73_export.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p73ex.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
export CT_C_BOUNDARY=allow
export CT_CORE_DIR="$root/lib/core"

mkdir -p "$work/lib" "$work/out"
cat > "$work/lib/s.h.ct" <<'CT'
namespace lib;
pub struct Conn {
    pub int fd;
    int secret;
}
impl Conn { pub int get_secret(void) { return self->secret; } }
pub Conn *conn_new(int fd);
pub int conn_fd(Conn *c) { return c->fd; }
CT
cat > "$work/prog.ct" <<'CT'
import lib::s;
int main(void) { Conn *c = 0; return c != 0; }
CT

if ! ( cd "$work" && "$ctast" build -I . prog.ct -o out/prog ) >"$work/build.log" 2>&1; then
    echo "FAIL p73/export: library did not build" >&2
    sed 's/^/  /' "$work/build.log" | head -6 >&2
    exit 1
fi

hdr=$work/.ctbuild/s.h
src=$work/.ctbuild/s.c
if [ ! -f "$hdr" ]; then
    echo "FAIL p73/export: header missing" >&2
    fail=1
else
    if grep -q 'CT_UNIT_PRIVATE\|#ifdef' "$hdr"; then
        echo "FAIL p73/export: the dual view survived in the header" >&2
        fail=1
    fi
    if ! grep -q 'struct lib_Conn;' "$hdr"; then
        echo "FAIL p73/export: the tag is missing from the header" >&2
        fail=1
    fi
    if grep -q 'struct lib_Conn {' "$hdr"; then
        echo "FAIL p73/export: the public header still carries a layout" >&2
        fail=1
    fi
    if grep -qE '^[[:space:]]*(pub )?int (fd|secret);' "$hdr"; then
        echo "FAIL p73/export: a field leaked into the public header" >&2
        fail=1
    fi
    if ! grep -q 'conn_fd' "$hdr"; then
        echo "FAIL p73/export: the pointer API is missing" >&2
        fail=1
    fi
fi
if [ -f "$src" ]; then
    if ! grep -q 'struct lib_Conn {' "$src" || ! grep -q 'int fd;' "$src" \
       || ! grep -q 'int secret;' "$src"; then
        echo "FAIL p73/export: the unit .c lacks the full layout" >&2
        fail=1
    fi
fi

# By-value use of the opaque type is refused in Ct, in the definition unit too.
cat > "$work/bad.h.ct" <<'CT'
namespace lib;
pub struct Conn { pub int fd; int secret; }
pub int take(Conn c) { return c.fd; }
CT
if ( cd "$work" && "$ctast" check bad.h.ct ) >"$work/bad.log" 2>&1; then
    echo "FAIL p73/export: by-value use of the opaque type was accepted" >&2
    fail=1
elif ! grep -q "opaque type 'lib_Conn' cannot be used by value" "$work/bad.log"; then
    echo "FAIL p73/export: fixed opaque diagnostic missing" >&2
    sed 's/^/  /' "$work/bad.log" | head -4 >&2
    fail=1
fi

# A consumer reading the layout (sizeof) is refused in Ct, not in cc.
cat > "$work/leak.ct" <<'CT'
import lib::s;
int main(void) { return (int)sizeof(Conn); }
CT
mkdir -p "$work/leakout"
if ( cd "$work" && "$ctast" build -I . leak.ct -o leakout/prog ) >"$work/leak.log" 2>&1; then
    echo "FAIL p73/export: sizeof(Conn) built" >&2
    fail=1
fi

[ "$fail" -eq 0 ] || exit 1
echo "OK p73/export (opaque tag + pointer surface, Ct by-value refusal)"
