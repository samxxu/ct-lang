#!/bin/sh
# LANG-50 / LANG-51: a `.h.ct` `pub struct` that uses a generic instance by
# value needs that instance's complete layout in the exported header. LANG-50
# first refused the shape in Ct; LANG-51 (D-037 direction C) now emits the
# layout from its owner header, so the five former negatives are positives.
# This probe keeps their end-to-end contract (build, run, header layout) and
# the four shapes that already worked, plus the no-regression cases (pointer
# field, ordinary `.ct`, core types).
#
# Usage: sh test/ast/lang50_export_layout.sh <ct-ast>
set -u
ctast=${1:?usage: lang50_export_layout.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang50.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
CT_CORE_DIR="$root/lib/core"
export CT_CORE_DIR
cc=${CC:-cc}
ctast_build() { # dir [extra args...] -> build log at dir/build.log
    d=$1
    shift
    ( cd "$d" && "$ctast" build -I . "$@" ) >"$d/build.log" 2>&1
}
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL lang50: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

diag() { # field instance
    printf "exported field '%s' uses generic instance '%s' whose layout is not available in this header; use a pointer field (D-037)" "$1" "$2"
}

# One exported-header shape. `use_drop` is empty or ` use Drop`.
header_shape() { # root type use_drop
    printf 'namespace lib;\npub struct User { int k; }\npub struct Holder {\n    %s held;\n}%s;\n' "$2" "$3" >"$1/lib/x.h.ct"
    printf 'import lib::x;\nint main(void) { return 0; }\n' >"$1/prog.ct"
    mkdir -p "$1/out"
}

new_case() { # name
    mkdir -p "$work/$1/lib"
}

# --- LANG-51 (D-037 direction C): the five former negatives are now
# complete-layout positives. The exported struct's by-value instance gets its
# layout from one owner header, so the header compiles and the program runs.
# The former "fixed diagnostic" negatives now live in
# test/ast/lang51_export_layout.sh (opaque/recursive shapes).
nowpos() { # name type use_drop instance
    name=$1
    type=$2
    usedrop=$3
    inst=$4
    new_case "$name"
    header_shape "$work/$name" "$type" "$usedrop"
    if ctast_build "$work/$name" prog.ct -o out/prog; then
        if [ -x "$work/$name/out/prog" ] && "$work/$name/out/prog"; then
            ok "$name: $inst complete layout builds and runs"
        else
            bad "$name: $inst did not produce a runnable program"
        fi
    else
        bad "$name: $inst regressed" "$(sed -n '1,4p' "$work/$name/build.log")"
    fi
    # LANG-51: the layout lives in its owner header inside the include
    # closure (the consumer header, Vec.h, or String_.h).
    found=0
    for f in "$work/$name/.ctbuild/x.h" "$work/$name/.ctbuild/Vec.h" \
             "$work/$name/.ctbuild/String_.h"; do
        [ -f "$f" ] || continue
        if grep -qF "struct $inst {" "$f"; then
            found=1
            break
        fi
    done
    if [ "$found" -eq 1 ]; then
        ok "$name: $inst layout in the owner header"
    else
        bad "$name: $inst layout missing from the include closure"
    fi
}

nowpos lang50_vec_string   'Vec<String>'          ''          'Vec_String'
nowpos lang50_vec_user     'Vec<User>'            ''          'Vec_lib__User'
nowpos lang50_map_string_user 'Map<String, User>'  ''          'Map_String_lib__User'
nowpos lang50_map_string_user_p 'Map<String, User *>' ''       'Map_String_lib__User_p'
nowpos lang50_use_drop     'Vec<String>'          ' use Drop' 'Vec_String'

# --- four positive shapes: the layout is visible in a shared header ---
pos() { # name type
    name=$1
    type=$2
    new_case "$name"
    header_shape "$work/$name" "$type" ''
    if ctast_build "$work/$name" prog.ct -o out/prog; then
        if [ -x "$work/$name/out/prog" ] && "$work/$name/out/prog"; then
            ok "$name: $type builds and runs"
        else
            bad "$name: $type did not produce a runnable program"
        fi
    else
        bad "$name: $type regressed" "$(sed -n '1,4p' "$work/$name/build.log")"
    fi
}

pos lang50_vec_int       'Vec<int>'
pos lang50_map_int_int   'Map<int, int>'
pos lang50_vec_user_p    'Vec<User *>'
pos lang50_map_char_user_p 'Map<char *, User *>'

# --- no-regression: pointer fields only need a forward declaration ---
ptr() { # name type
    name=$1
    type=$2
    new_case "$name"
    header_shape "$work/$name" "$type" ''
    if ctast_build "$work/$name" prog.ct -o out/prog; then
        ok "$name: pointer field $type builds"
    else
        bad "$name: pointer field $type regressed" "$(sed -n '1,4p' "$work/$name/build.log")"
    fi
}
ptr lang50_ptr_vec_user  'Vec<User> *'

# `Map<String, User> *` is a pointer field too; the container is only forward
# declared. The `String` field is the complete core layout that pulls String.h
# into the header (without it the container's own methods fail on String, an
# unrelated pre-existing dependency gap), so this pins the shape the issue
# names without testing that separate gap.
mkdir -p "$work/lang50_ptr_map_user/lib" "$work/lang50_ptr_map_user/out"
cat >"$work/lang50_ptr_map_user/lib/x.h.ct" <<'CT'
namespace lib;
pub struct User { int k; }
pub struct Holder {
    String tag;
    Map<String, User> *held;
}
CT
printf 'import lib::x;\nint main(void) { return 0; }\n' >"$work/lang50_ptr_map_user/prog.ct"
if ctast_build "$work/lang50_ptr_map_user" prog.ct -o out/prog; then
    ok "lang50_ptr_map_user: pointer field Map<String, User> * builds"
else
    bad "lang50_ptr_map_user: pointer field regressed" "$(sed -n '1,4p' "$work/lang50_ptr_map_user/build.log")"
fi

# --- no-regression: complete core layouts stay by value ---
core() { # name type
    name=$1
    type=$2
    new_case "$name"
    header_shape "$work/$name" "$type" ''
    if ctast_build "$work/$name" prog.ct -o out/prog; then
        ok "$name: core type $type builds"
    else
        bad "$name: core type $type regressed" "$(sed -n '1,4p' "$work/$name/build.log")"
    fi
}
core lang50_string      'String'
core lang50_option_int  'Option<int>'

# --- no-regression: an ordinary `.ct` unit still compiles the same shape ---
mkdir -p "$work/lang50_plain"
cat >"$work/lang50_plain/prog.ct" <<'CT'
struct Holder { Vec<String> held; }
int main(void) { return 0; }
CT
if ( cd "$work/lang50_plain" && "$ctast" check prog.ct ) >"$work/lang50_plain/check.log" 2>&1; then
    ok "lang50_plain: ordinary .ct passes ct check"
else
    bad "lang50_plain: ordinary .ct regressed at ct check" "$(sed -n '1,4p' "$work/lang50_plain/check.log")"
fi
if ( cd "$work/lang50_plain" && "$ctast" prog.ct -o prog.c ) >"$work/lang50_plain/emit.log" 2>&1 \
   && $cc -std=c99 -Wall -Wextra -c "$work/lang50_plain/prog.c" -o "$work/lang50_plain/prog.o" \
        >"$work/lang50_plain/cc.log" 2>&1; then
    ok "lang50_plain: ordinary .ct emits complete C"
else
    bad "lang50_plain: ordinary .ct regressed" "$(sed -n '1,4p' "$work/lang50_plain/emit.log" "$work/lang50_plain/cc.log" 2>/dev/null)"
fi

echo "lang50: $fail failure(s)"
[ "$fail" -eq 0 ]
