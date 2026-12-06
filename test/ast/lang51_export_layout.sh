#!/bin/sh
# LANG-51 / D-037 direction C: an exported `.h.ct` type is either complete
# layout (all fields in the header, usable by value) or opaque (tag + pointer
# API only, by-value use is a Ct error). The `#ifdef CT_UNIT_PRIVATE` dual view
# is gone. A by-value generic instance in an exported complete-layout struct
# gets its layout from one owner header (element unit, else the template unit),
# with MapEntry before Map; a recursive element shape is refused in Ct.
#
# Pins: the four LANG-50 shapes as positives, nested instances, MapEntry order,
# two headers sharing one instance (single definition), the opaque header shape
# and its by-value negatives (definition unit included), the recursive
# `Foo { Vec<Foo> }` diagnostic, the ABI header, and an ASan drop round trip.
#
# Usage: sh test/ast/lang51_export_layout.sh <ct-ast>
set -u
ctast=${1:?usage: lang51_export_layout.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang51.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
export CT_C_BOUNDARY=allow
cc=${CC:-cc}
fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL lang51: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

diag_opaque() { printf "opaque type '%s' cannot be used by value; use a pointer (D-037)" "$1"; }
diag_rec() {
    printf "exported field '%s' uses generic instance '%s' that is recursive by value; store a pointer instead (D-037)" "$1" "$2"
}
diag_lay() {
    printf "exported field '%s' uses generic instance '%s' whose layout is not available in this header; use a pointer field (D-037)" "$1" "$2"
}

build_case() { # dir extra...
    d=$1
    shift
    mkdir -p "$d/out"
    ( cd "$d" && "$ctast" build -I . "$@" ) >"$d/build.log" 2>&1
}

# --- complete-layout shapes ------------------------------------------------

complete() { # name type instance
    name=$1
    type=$2
    inst=$3
    d=$work/$name
    mkdir -p "$d/lib"
    cat >"$d/lib/x.h.ct" <<CT
namespace lib;
pub struct User { pub int k; }
pub struct Holder {
    $type v;
} use Drop;
CT
    cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { Holder h = { 0 }; return 0; }
CT
    if ! build_case "$d" prog.ct -o out/prog; then
        bad "$name: $type did not build" "$(sed -n '1,4p' "$d/build.log")"
        return
    fi
    hdr=$d/.ctbuild/x.h
    if [ ! -f "$hdr" ]; then
        bad "$name: header missing"
        return
    fi
    # The layout comes from one owner header in the include closure: the
    # consumer's own header, or the owner layer header it includes.
    found=0
    for f in "$hdr" "$d/.ctbuild/Vec.h" "$d/.ctbuild/String_.h"; do
        [ -f "$f" ] || continue
        if grep -qF "struct $inst {" "$f"; then
            found=1
            break
        fi
    done
    if [ "$found" -ne 1 ]; then
        bad "$name: include closure lacks the complete layout of $inst" "$(sed -n '1,20p' "$hdr")"
        return
    fi
    if grep -q 'CT_UNIT_PRIVATE' "$hdr" || grep -q '#ifdef' "$hdr"; then
        bad "$name: the dual view survived in the header"
        return
    fi
    if [ -x "$d/out/prog" ] && ! "$d/out/prog"; then
        bad "$name: program exited non-zero"
        return
    fi
    ok "$name: $type complete layout in the header"
}

complete lang51_vec_string          'Vec<String>'          'Vec_String'
complete lang51_vec_user            'Vec<User>'            'Vec_lib__User'
complete lang51_map_string_user     'Map<String, User>'    'Map_String_lib__User'
complete lang51_map_string_user_p   'Map<String, User *>'  'Map_String_lib__User_p'
complete lang51_map_entry           'MapEntry<String, User>' 'MapEntry_String_lib__User'
complete lang51_option_user         'Option<User>'         'Option_lib__User'
complete lang51_nested              'Vec<Vec<User>>'       'Vec_Vec__lib____User'

# MapEntry must precede Map in the owner header (the entry layout is the Map
# method argument type; the issue fixes the order element -> entry -> Map).
d=$work/lang51_map_string_user
hdr=$d/.ctbuild/x.h
if [ -f "$hdr" ]; then
    entry=$(grep -n 'struct MapEntry_String_lib__User {' "$hdr" | head -1 | cut -d: -f1)
    map=$(grep -n 'struct Map_String_lib__User {' "$hdr" | head -1 | cut -d: -f1)
    if [ -n "$entry" ] && [ -n "$map" ] && [ "$entry" -lt "$map" ]; then
        ok "lang51_map_entry_order: MapEntry precedes Map"
    else
        bad "lang51_map_entry_order" "entry=$entry map=$map"
    fi
else
    bad "lang51_map_entry_order: header missing"
fi

# --- two headers share one instance: one owner, no duplicate --------------
d=$work/lang51_two_headers
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
namespace lib;
pub struct User { pub int k; }
CT
cat >"$d/lib/a.h.ct" <<'CT'
import lib::x;
pub struct A { Vec<User> v; } use Drop;
CT
cat >"$d/lib/b.h.ct" <<'CT'
import lib::x;
pub struct B { Vec<User> v; } use Drop;
CT
cat >"$d/prog.ct" <<'CT'
import lib::a;
import lib::b;
int main(void) { A a = { 0 }; B b = { 0 }; return 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    xh=$d/.ctbuild/x.h
    ah=$d/.ctbuild/a.h
    bh=$d/.ctbuild/b.h
    owners=0
    for f in "$xh" "$ah" "$bh"; do
        [ -f "$f" ] || continue
        if grep -qF 'struct Vec_lib__User {' "$f"; then
            owners=$((owners + 1))
            owner=$f
        fi
    done
    if [ "$owners" -eq 1 ]; then
        ok "lang51_two_headers: one owner header for Vec_lib__User ($(basename "$owner"))"
    else
        bad "lang51_two_headers: expected one owner, found $owners"
    fi
    if [ -f "$ah" ] && [ -f "$bh" ] && grep -q 'CT_UNIT_PRIVATE' "$ah" "$bh"; then
        bad "lang51_two_headers: dual view survived"
    else
        ok "lang51_two_headers: consumer headers clean"
    fi
    if [ -x "$d/out/prog" ] && ! "$d/out/prog"; then
        bad "lang51_two_headers: program exited non-zero"
    fi
else
    bad "lang51_two_headers: build failed" "$(sed -n '1,6p' "$d/build.log")"
fi

# --- opaque type: tag + pointer API, full layout only in the unit .c -------
d=$work/lang51_opaque
mkdir -p "$d/lib"
cat >"$d/lib/c.h.ct" <<'CT'
namespace lib;
pub struct Conn {
    pub int fd;
    int secret;
}
pub Conn *conn_new(int fd);
pub int conn_fd(Conn *c) { return c->fd; }
CT
cat >"$d/prog.ct" <<'CT'
import lib::c;
int main(void) { Conn *c = 0; return c != 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    hdr=$d/.ctbuild/c.h
    src=$d/.ctbuild/c.c
    if [ -f "$hdr" ] && grep -qF 'struct lib_Conn;' "$hdr"; then
        ok "lang51_opaque: header has the tag"
    else
        bad "lang51_opaque: header lacks 'struct lib_Conn;'"
    fi
    if [ -f "$hdr" ] && ! grep -qF 'struct lib_Conn {' "$hdr"; then
        ok "lang51_opaque: header has no layout"
    else
        bad "lang51_opaque: header still defines the layout"
    fi
    if [ -f "$hdr" ] && ! grep -q 'CT_UNIT_PRIVATE\|int fd;\|secret' "$hdr"; then
        ok "lang51_opaque: header leaks no field"
    else
        bad "lang51_opaque: private field leaked into the public header"
    fi
    if [ -f "$src" ] && grep -qF 'struct lib_Conn {' "$src" && grep -q 'int fd;' "$src" && grep -q 'int secret;' "$src"; then
        ok "lang51_opaque: the unit .c carries the full layout"
    else
        bad "lang51_opaque: the unit .c lacks the full layout"
    fi
else
    bad "lang51_opaque: build failed" "$(sed -n '1,6p' "$d/build.log")"
fi

# --- opaque by-value use is a Ct error (definition unit included) ---------
opaque_neg() { # name source-line expected-tag file-helpers
    name=$1
    src=$2
    tag=$3
    d=$work/$name
    mkdir -p "$d/lib"
    printf '%s\n' "$src" >"$d/lib/x.h.ct"
    cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { return 0; }
CT
    if build_case "$d" prog.ct -o out/prog; then
        bad "$name: by-value use accepted"
        return
    fi
    if grep -qF "$(diag_opaque "$tag")" "$d/build.log"; then
        ok "$name: opaque by-value refused in Ct"
    else
        bad "$name: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
    fi
    if grep -q 'incomplete type' "$d/build.log"; then
        bad "$name: the failure reached cc"
    fi
}

OPAQUE_DECL='namespace lib;
pub struct Conn { pub int fd; int secret; }'
opaque_neg lang51_opaque_field "$OPAQUE_DECL
pub struct Wrap { Conn c; }" 'lib_Conn'
opaque_neg lang51_opaque_param "$OPAQUE_DECL
pub int take(Conn c) { return c.fd; }" 'lib_Conn'
opaque_neg lang51_opaque_local "$OPAQUE_DECL
pub int bad(void) { Conn c; c.fd = 1; return c.fd; }" 'lib_Conn'
opaque_neg lang51_opaque_sizeof "$OPAQUE_DECL
pub int bad(void) { return (int)sizeof(Conn); }" 'lib_Conn'

# the consumer side is refused the same way (a complete type stays usable)
d=$work/lang51_opaque_consumer
mkdir -p "$d/lib"
cat >"$d/lib/c.h.ct" <<'CT'
namespace lib;
pub struct Conn { pub int fd; int secret; }
pub Conn *conn_new(int fd);
CT
cat >"$d/prog.ct" <<'CT'
import lib::c;
int main(void) { return (int)sizeof(Conn); }
CT
if build_case "$d" prog.ct -o out/prog; then
    bad "lang51_opaque_consumer: sizeof accepted"
elif grep -qF "$(diag_opaque lib_Conn)" "$d/build.log"; then
    ok "lang51_opaque_consumer: sizeof refused in Ct"
else
    bad "lang51_opaque_consumer: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
fi

# --- recursive / unclosable element shape ---------------------------------
d=$work/lang51_recursive
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
namespace lib;
pub struct Foo {
    Vec<Foo> v;
} use Drop;
CT
cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { Foo f = { 0 }; return 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    bad "lang51_recursive: accepted"
elif grep -qF "$(diag_rec v Vec_lib__Foo)" "$d/build.log"; then
    ok "lang51_recursive: fixed recursive diagnostic"
else
    bad "lang51_recursive: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
fi
if grep -q 'incomplete type' "$d/build.log" 2>/dev/null; then
    bad "lang51_recursive: the failure reached cc"
else
    ok "lang51_recursive: no cc failure"
fi

# --- mutual recursion: A{Vec<B>} / B{Vec<A>} ------------------------------
# A forward reference inside a generic argument used to keep the bare source
# spelling, so the instance row was `Vec_B` instead of `Vec_lib__B`: the
# by-value cycle walk could not see `lib_B`, the owner fell back to the
# template unit, and the failure only surfaced as a `cc` error
# (`unknown type name 'B'`). Both shapes below must be refused in Ct with the
# fixed recursive diagnostic, and the message must name the normalized
# instance tag.
mutual_case() { # name forward-declaration?
    name=$1
    fwd=$2
    d=$work/$name
    mkdir -p "$d/lib"
    {
        printf 'namespace lib;\n'
        [ "$fwd" = 1 ] && printf 'pub struct B;\n'
        printf 'pub struct A {\n    Vec<B> b;\n} use Drop;\n'
        printf 'pub struct B {\n    Vec<A> a;\n} use Drop;\n'
    } >"$d/lib/x.h.ct"
    cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { return 0; }
CT
    if build_case "$d" prog.ct -o out/prog; then
        bad "$name: accepted"
        return
    fi
    if grep -qF "$(diag_rec b Vec_lib__B)" "$d/build.log"; then
        ok "$name: fixed recursive diagnostic"
    else
        bad "$name: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
    fi
    if grep -q 'unknown type name' "$d/build.log"; then
        bad "$name: the failure reached cc"
    else
        ok "$name: no cc failure"
    fi
}
mutual_case lang51_mutual 0
mutual_case lang51_mutual_fwd 1

# --- a non-cyclic forward reference is refused too ------------------------
# `Vec<B>` written before `struct B` keeps the bare spelling, so the instance
# row is `Vec_B` and the template unit cannot publish `B`. This used to fall
# back to the template owner and fail in cc; it must be a Ct diagnostic even
# when the shape is not recursive.
d=$work/lang51_forward
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
namespace lib;
pub struct A { Vec<B> b; } use Drop;
pub struct B { pub int k; }
CT
cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { return 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    bad "lang51_forward: accepted"
elif grep -qF "$(diag_lay b Vec_lib__B)" "$d/build.log"; then
    ok "lang51_forward: fixed layout diagnostic"
else
    bad "lang51_forward: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
fi
if grep -q 'unknown type name' "$d/build.log" 2>/dev/null; then
    bad "lang51_forward: the failure reached cc"
else
    ok "lang51_forward: no cc failure"
fi

# --- a no-namespace forward reference is the same failure -----------------
# Without a `namespace` line the parser canonicalizes a declared struct as
# `struct B`, but a use written above the declaration keeps the bare `B`.
# The instance row is then `Vec_B` -- the same encoding the canonical spelling
# would get -- so the F2 name comparison cannot see it; the template header
# still spells the element `B` and cc rejects it (`must use 'struct' tag`).
# The LANG-50 diagnostic must come from Ct instead.
d=$work/lang51_forward_plain
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
pub struct A { Vec<B> b; } use Drop;
pub struct B { pub int k; }
CT
cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { return 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    bad "lang51_forward_plain: accepted"
elif grep -qF "$(diag_lay b Vec_B)" "$d/build.log"; then
    ok "lang51_forward_plain: fixed layout diagnostic"
else
    bad "lang51_forward_plain: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
fi
if grep -q 'unknown type name\|must use .struct. tag\|incomplete type' "$d/build.log" 2>/dev/null; then
    bad "lang51_forward_plain: the failure reached cc"
else
    ok "lang51_forward_plain: no cc failure"
fi

# The same order rule must not reject the declared-before-use shape: the
# instance row carries `struct B`, and the header is valid C.
d=$work/lang51_forward_plain_ok
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
pub struct B { pub int k; }
pub struct A { Vec<B> b; } use Drop;
CT
cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { return 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    hdr=$d/.ctbuild/x.h
    if [ -f "$hdr" ] && grep -qF 'struct B ct_Vec_B_get' "$hdr"; then
        ok "lang51_forward_plain_ok: declared-before-use stays complete"
    else
        bad "lang51_forward_plain_ok: header spells the element wrong" "$(grep -n 'Vec_B_get\|struct Vec_B {' "$hdr" 2>/dev/null | head -4)"
    fi
else
    bad "lang51_forward_plain_ok: build failed" "$(sed -n '1,6p' "$d/build.log")"
fi

# --- a nested forward reference (`Vec<Vec<B>>`) is refused too -------------
# The by-value argument of the outer instance is the inner instance, so the
# bare `B` hides one level down; `header_inst_display` skips an argument with
# `<`/`>` and the row name `Vec_Vec__B` looked canonical. The diagnostic must
# name the normalized instance (`Vec_Vec__lib____B`), not leave cc to fail on
# the inner `Vec_B` prototype.
d=$work/lang51_forward_nested
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
namespace lib;
pub struct A { Vec<Vec<B>> v; } use Drop;
pub struct B { pub int k; }
CT
cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { return 0; }
CT
if build_case "$d" prog.ct -o out/prog; then
    bad "lang51_forward_nested: accepted"
elif grep -qF "$(diag_lay v Vec_Vec__lib____B)" "$d/build.log"; then
    ok "lang51_forward_nested: fixed layout diagnostic"
else
    bad "lang51_forward_nested: fixed diagnostic" "$(sed -n '1,4p' "$d/build.log")"
fi
if grep -q 'unknown type name\|must use .struct. tag\|incomplete type' "$d/build.log" 2>/dev/null; then
    bad "lang51_forward_nested: the failure reached cc"
else
    ok "lang51_forward_nested: no cc failure"
fi

# --- a pointer argument written before the struct needs only the tag -------
# `Vec<B *>` above `struct B` keeps the bare source spelling in the instance
# row (`B *`), but a pointer stores the tag, not the layout. The header must
# carry `struct B;` before the instance and let the definition follow later:
# the LANG-50 by-value refusal must not fire, and cc must see `struct lib_B *`.
ptr_case() { # name type instance
    name=$1
    type=$2
    inst=$3
    d=$work/$name
    mkdir -p "$d/lib"
    cat >"$d/lib/x.h.ct" <<CT
namespace lib;
pub struct A { $type v; } use Drop;
pub struct B { pub int k; }
CT
    cat >"$d/prog.ct" <<'CT'
import lib::x;
int main(void) { A a = { 0 }; return 0; }
CT
    if ! build_case "$d" prog.ct -o out/prog; then
        bad "$name: $type did not build" "$(sed -n '1,8p' "$d/build.log")"
        return
    fi
    if grep -qF 'layout is not available in this header' "$d/build.log"; then
        bad "$name: a pointer argument was misreported as an incomplete layout"
        return
    fi
    layout=
    for f in "$d/.ctbuild/x.h" "$d/.ctbuild/Vec.h" "$d/.ctbuild/String_.h"; do
        [ -f "$f" ] || continue
        if grep -qF "struct $inst {" "$f"; then
            layout=$f
            break
        fi
    done
    if [ -z "$layout" ]; then
        bad "$name: include closure lacks the layout of $inst" "$(sed -n '1,20p' "$d/build.log")"
        return
    fi
    tag=$(grep -n 'struct lib_B;' "$layout" | head -1 | cut -d: -f1)
    lay=$(grep -nF "struct $inst {" "$layout" | head -1 | cut -d: -f1)
    if [ -n "$tag" ] && [ -n "$lay" ] && [ "$tag" -lt "$lay" ]; then
        ok "$name: the struct lib_B tag precedes the $inst layout"
    else
        bad "$name: the element tag does not precede the instance layout" \
            "tag=$tag layout=$lay file=$layout"
    fi
    if grep -nE '(^|[^_A-Za-z0-9])B[[:space:]]*\*' \
            "$d/.ctbuild/"*.c "$d/.ctbuild/"*.h >/dev/null 2>&1; then
        bad "$name: the generated C still spells the pointer element 'B *'" \
            "$(grep -hnE '(^|[^_A-Za-z0-9])B[[:space:]]*\*' \
                 "$d/.ctbuild/"*.c "$d/.ctbuild/"*.h | head -3)"
    else
        ok "$name: the pointer element is spelled 'struct lib_B *'"
    fi
}
ptr_case lang51_ptr_forward        'Vec<B *>'          'Vec_B_p'
ptr_case lang51_map_ptr_forward    'Map<String, B *>'  'Map_String_B_p'
ptr_case lang51_nested_ptr_forward 'Vec<Vec<B *> *>'   'Vec_Vec__B__p__p'

# --- two exported headers share the one pointer instance / tag ------------
# `a.h.ct` uses `Vec<B *>` before declaring B; `b.h.ct` imports it and names
# the now-declared element. Both headers must see the same `struct lib_B;` tag
# and one complete layout per instance, never a copy in each header.
d=$work/lang51_ptr_shared_tag
mkdir -p "$d/lib"
cat >"$d/lib/a.h.ct" <<'CT'
namespace lib;
pub struct A { Vec<B *> v; } use Drop;
pub struct B { pub int k; }
CT
cat >"$d/lib/b.h.ct" <<'CT'
import lib::a;
namespace lib;
pub struct C { Vec<B *> v; } use Drop;
CT
cat >"$d/prog.ct" <<'CT'
import lib::a;
import lib::b;
int main(void) { return 0; }
CT
if ! build_case "$d" prog.ct -o out/prog; then
    bad "lang51_ptr_shared_tag: build failed" "$(sed -n '1,8p' "$d/build.log")"
else
    vec_hdr=$d/.ctbuild/Vec.h
    if [ -f "$vec_hdr" ] && [ "$(grep -cF 'struct lib_B;' "$vec_hdr")" -eq 1 ]; then
        ok "lang51_ptr_shared_tag: one shared struct lib_B tag"
    else
        bad "lang51_ptr_shared_tag: the shared tag is missing or duplicated" \
            "$(grep -n 'struct lib_B' "$vec_hdr" 2>/dev/null | head -4)"
    fi
    defs=$(grep -lF 'struct lib_B {' "$d/.ctbuild/"*.c "$d/.ctbuild/"*.h 2>/dev/null | wc -l | tr -d ' ')
    lays=$(grep -lF 'struct Vec_B_p {' "$d/.ctbuild/"*.c "$d/.ctbuild/"*.h 2>/dev/null | wc -l | tr -d ' ')
    if [ "$defs" -eq 1 ] && [ "$lays" -le 1 ]; then
        ok "lang51_ptr_shared_tag: each pointer instance has one owner header"
    else
        bad "lang51_ptr_shared_tag: duplicate layout across headers" \
            "lib_B definitions=$defs Vec_B_p layouts=$lays"
    fi
fi

# --- ABI header: complete layouts are public, opaque types stay tag-only --
d=$work/lang51_abi
mkdir -p "$d/lib"
cat >"$d/lib/l.h.ct" <<'CT'
namespace lib;
pub struct User { pub int k; }
pub struct Holder { Vec<User> v; }
pub struct Conn { pub int fd; int secret; }
pub Conn *conn_self(Conn *c) { return c; }
pub int conn_fd(Conn *c) { return c->fd; }
pub int holder_len(Holder *h) { return h->v.len(); }
CT
if ( cd "$d" && "$ctast" build --lib -I . lib/l.h.ct --outdir abiout ) >"$d/abi.log" 2>&1; then
    abi=$d/abiout/l.abi.h
    if [ -f "$abi" ] && grep -qF 'struct lib_Holder;' "$abi" && grep -qF 'struct lib_Conn;' "$abi"; then
        ok "lang51_abi: both exported tags forwarded"
    else
        bad "lang51_abi: tag forwards" "$(sed -n '1,20p' "$abi" 2>/dev/null)"
    fi
    if [ -f "$abi" ] && ! grep -q '{' "$abi"; then
        ok "lang51_abi: no layout in the ABI surface"
    else
        bad "lang51_abi: the ABI header carries a layout"
    fi
    cat >"$d/consumer.c" <<'C'
#include "l.abi.h"
int main(void) { return 0; }
C
    if cp "$abi" "$d/l.abi.h" 2>/dev/null \
       && $cc -std=c99 -Wall -Wextra -Werror -I "$d" "$d/consumer.c" -o "$d/consumer" >"$d/cc.log" 2>&1; then
        ok "lang51_abi: consumer compiles (-Werror)"
    else
        bad "lang51_abi: consumer" "$(sed -n '1,6p' "$d/cc.log" 2>/dev/null)"
    fi
else
    bad "lang51_abi: --lib failed" "$(sed -n '1,6p' "$d/abi.log")"
fi

# --- F5: the ABI surface is pointer-only; the complete layout is pinned ---
# where it is published (the owner header). `--lib` refuses a by-value
# struct parameter in Ct (L39-3), so l.abi.h never needs a layout and only
# forwards tags; the layout field lines are asserted in the owner .h.
d=$work/lang51_abi_fields
mkdir -p "$d/lib"
cat >"$d/lib/l.h.ct" <<'CT'
namespace lib;
pub struct User { pub int k; }
pub struct Holder { Vec<User> v; }
CT
cat >"$d/prog.ct" <<'CT'
import lib::l;
int main(void) { return 0; }
CT
field_is() { # file struct field type label
    f=$1
    st=$2
    fld=$3
    ty=$4
    label=$5
    if awk -v s="struct $st {" -v e="struct $ty $fld;" '
        { line=$0; sub(/^[ \t]+/, "", line); sub(/[ \t]+$/, "", line)
          gsub(/[ \t]+/, " ", line) }
        line == s { inb = 1; next }
        inb && line == e { found = 1 }
        inb && line == "};" { inb = 0 }
        END { exit(found ? 0 : 1) }' "$f"; then
        ok "$label: $st.$fld is '$ty'"
    else
        bad "$label: $st.$fld" "$(grep -A3 "struct $st {" "$f" | head -4 | tr '\n' ' ')"
    fi
}
if build_case "$d" prog.ct -o out/prog; then
    hdr=$d/.ctbuild/l.h
    if [ -f "$hdr" ]; then
        field_is "$hdr" lib_Holder v 'Vec_lib__User' "lang51_abi_fields"
        field_is "$hdr" Vec_lib__User h 'ct_buf *' "lang51_abi_fields"
    else
        bad "lang51_abi_fields: header missing"
    fi
else
    bad "lang51_abi_fields: build failed" "$(sed -n '1,6p' "$d/build.log")"
fi
d=$work/lang51_abi_byval
mkdir -p "$d/lib"
cat >"$d/lib/l.h.ct" <<'CT'
namespace lib;
pub struct User { pub int k; }
pub struct Holder { Vec<User> v; }
pub int holder_len(Holder *h) { return h->v.len(); }
pub int holder_k(Holder h) { return h.v.len(); }
CT
if ( cd "$d" && "$ctast" build --lib -I . lib/l.h.ct --outdir abiout ) >"$d/abi.log" 2>&1; then
    bad "lang51_abi_byval: by-value struct export accepted"
elif grep -qF "'holder_k' cannot be exported: by-value struct" "$d/abi.log"; then
    ok "lang51_abi_byval: by-value struct export refused in Ct"
else
    bad "lang51_abi_byval: fixed diagnostic" "$(sed -n '1,4p' "$d/abi.log")"
fi
if grep -q 'incomplete type' "$d/abi.log" 2>/dev/null; then
    bad "lang51_abi_byval: the failure reached cc"
else
    ok "lang51_abi_byval: no cc failure"
fi

# --- ASan drop round trip (all four field shapes at once) ------------------
if sh "$root/test/ast/sanitizer_ok.sh" "$cc" >/dev/null 2>&1; then
    d=$work/lang51_drop
    mkdir -p "$d/lib"
    cat >"$d/lib/x.h.ct" <<'CT'
namespace lib;
pub struct User { pub int k; }
pub struct Holder {
    Vec<String> names;
    Vec<User> users;
    Map<String, User> by_name;
    Map<String, User *> ptrs;
    Vec<Vec<User>> nested;
} use Drop;
CT
    cat >"$d/prog.ct" <<'CT'
#include <stdlib.h>
import lib::x;
int main(void)
{
    own Holder *h = malloc(sizeof(Holder));
    h->names.h = 0;
    h->users.h = 0;
    h->by_name.h = 0;
    h->ptrs.h = 0;
    h->nested.h = 0;
    h->names.push("alpha".to_string());
    User u = { 7 };
    h->users.push(u);
    String k = "k".to_string();
    h->by_name.put(k.as_str(), u);
    h->ptrs.put(k.as_str(), &u);
    Vec<User> inner;
    inner.h = 0;
    inner.push(u);
    h->nested.push(inner);
    delete h;
    return 0;
}
CT
    san="-fsanitize=address,undefined -fno-omit-frame-pointer"
    if ! build_case "$d" prog.ct -o out/prog --cflags "$san" --ldflags "$san"; then
        bad "lang51_drop: build failed" "$(sed -n '1,6p' "$d/build.log")"
    else
        ( cd "$d" && ./out/prog ) >"$d/run.out" 2>"$d/run.err"
        rc=$?
        if [ "$rc" -ne 0 ]; then
            bad "lang51_drop: program exited $rc" "$(sed -n '1,8p' "$d/run.err")"
        elif [ -s "$d/run.err" ]; then
            bad "lang51_drop: sanitizer report" "$(sed -n '1,10p' "$d/run.err")"
        else
            ok "lang51_drop: complete-layout Drop round trip is ASan clean"
        fi
    fi
else
    printf 'skip lang51_drop: %s cannot link the sanitizers\n' "$cc"
fi

# --- leak check: the same round trip under the host leak checker ----------
# lang51_drop runs ASan, but Apple clang has no LeakSanitizer; macOS needs
# `leaks`, Linux uses ASan's LSan. A leak here is a generated-glue defect (a
# by-value owning actual the callee retains must be released by the caller),
# not a fixture omission.
d=$work/lang51_leak
mkdir -p "$d/lib"
cat >"$d/lib/x.h.ct" <<'CT'
namespace lib;
pub struct User { pub int k; }
pub struct Holder {
    Vec<String> names;
    Vec<User> users;
    Map<String, User> by_name;
    Map<String, User *> ptrs;
    Vec<Vec<User>> nested;
} use Drop;
CT
cat >"$d/prog.ct" <<'CT'
#include <stdlib.h>
import lib::x;
int main(void)
{
    own Holder *h = malloc(sizeof(Holder));
    h->names.h = 0;
    h->users.h = 0;
    h->by_name.h = 0;
    h->ptrs.h = 0;
    h->nested.h = 0;
    h->names.push("alpha".to_string());
    User u = { 7 };
    h->users.push(u);
    String k = "k".to_string();
    h->by_name.put(k.as_str(), u);
    h->ptrs.put(k.as_str(), &u);
    Vec<User> inner;
    inner.h = 0;
    inner.push(u);
    h->nested.push(inner);
    delete h;
    return 0;
}
CT
if ! build_case "$d" prog.ct -o out/prog; then
    bad "lang51_leak: build failed" "$(sed -n '1,6p' "$d/build.log")"
elif command -v leaks >/dev/null 2>&1; then
    leaks --atExit -- "$d/out/prog" >"$d/leaks.log" 2>&1
    if grep -qE '0 leaks for 0 total leaked bytes' "$d/leaks.log"; then
        ok "lang51_leak: macOS leaks reports no leak"
    else
        bad "lang51_leak: leaks reported" \
            "$(grep -m3 -E 'leaks for|ROOT LEAK|malloc in' "$d/leaks.log" | tr '\n' ' ')"
    fi
elif sh "$root/test/ast/sanitizer_ok.sh" "$cc" >/dev/null 2>&1 \
     && printf 'int main(void){return 0;}\n' >"$d/lsan.c" \
     && $cc -fsanitize=address "$d/lsan.c" -o "$d/lsan" >/dev/null 2>&1 \
     && ASAN_OPTIONS=detect_leaks=1 "$d/lsan" >/dev/null 2>&1; then
    san="-fsanitize=address,undefined -fno-omit-frame-pointer"
    rm -rf "$d/out"
    if build_case "$d" prog.ct -o out/prog --cflags "$san" --ldflags "$san"; then
        if ( cd "$d" && ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 ./out/prog ) \
             >"$d/run.out" 2>"$d/run.err"; then
            ok "lang51_leak: ASan/LSan reports no leak"
        else
            bad "lang51_leak: LeakSanitizer reported" "$(grep -m3 'LeakSanitizer\|leaked' "$d/run.err" | tr '\n' ' ')"
        fi
    else
        bad "lang51_leak: ASan build failed" "$(sed -n '1,6p' "$d/build.log")"
    fi
else
    printf 'skip lang51_leak: no host leak checker (Apple clang has no LSan; install the Linux sanitizer runtime for the ASan/LSan leg)\n'
fi

echo "lang51: $pass passed, $fail failure(s)"
[ "$fail" -eq 0 ]
