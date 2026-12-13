#!/bin/sh
# unit-name-lint.sh - "one main type per unit" for the built-in layer and the
# compiler tree (SH-120, REF-1 W1 R1-5).
#
# A `.h.ct` unit is named after its main type. Auxiliary records that the main
# type needs (`ct_str_hdr`, `ct_buf`, `ct_Box_hdr`) and the container companion
# `MapEntry` are allowed; `Map` sharing `Vec.h.ct` is the one pre-existing
# exception (PH-29). Anything else is a second main type and fails.
#
# REF-1 R1-5 makes the scan recursive (`--recursive`) and gives the existing
# multi-type units a pinned baseline (`--baseline`). A baselined file may keep
# its recorded number of main types; a new count above the pin, or a new file,
# is red. Without flags the old flat behaviour is unchanged, so the existing
# check-ast call keeps its meaning.
#
# Usage: sh selfhost/unit-name-lint.sh [--recursive] [--baseline FILE] <dir>...
# Exit: 0 all units one main type (or pinned), 1 a violation, 2 usage.
set -u


selftest() {
    work=$(mktemp -d "${TMPDIR:-/tmp}/unit-name.XXXXXX") || exit 2
    trap 'rm -rf "$work"' EXIT HUP INT TERM
    # 1. two real type declarations are a violation.
    mkdir -p "$work/a" "$work/b" "$work/c"
    printf 'pub struct Foo {\n};\nstruct Bar {\n};\n' > "$work/a/Foo.h.ct"
    if sh "$0" --recursive "$work/a" >/dev/null 2>&1; then
        echo "unit-name-lint selftest: FAIL: two declarations were green" >&2
        return 1
    fi
    # 2. a struct-pointer *return type* is not a main type.
    printf 'pub struct Baz {\n};\npub struct Other *baz_get(void);\n' > "$work/b/Baz.h.ct"
    if ! sh "$0" --recursive "$work/b" >/dev/null 2>&1; then
        echo "unit-name-lint selftest: FAIL: a pointer return type counted as a type" >&2
        return 1
    fi
    # 3. the baseline still pins a recorded multi-type unit.
    printf 'pub struct Qux {\n};\nstruct Quux {\n};\n' > "$work/c/Qux.h.ct"
    # 4. REF-3 O5b: a unit anchored by its ct_ companion object is green.
    mkdir -p "$work/d"
    printf 'struct ct_Qux {\n    int n;\n};\nstatic struct ct_Qux g_q;\n' > "$work/d/Qux.h.ct"
    if ! sh "$0" --recursive "$work/d" >/dev/null 2>&1; then
        echo "unit-name-lint selftest: FAIL: a ct_ companion did not anchor the unit" >&2
        return 1
    fi
    printf '%s\t2\n' "$work/c/Qux.h.ct" > "$work/base.tsv"
    if ! sh "$0" --recursive --baseline "$work/base.tsv" "$work/c" >/dev/null 2>&1; then
        echo "unit-name-lint selftest: FAIL: a pinned unit went red" >&2
        return 1
    fi
    echo "unit-name-lint: selftest ok (two types red, pointer return green, baseline pinned)"
    return 0
}

recursive=0
baseline=""
while [ $# -gt 0 ]; do
    case "$1" in
        --recursive) recursive=1; shift ;;
        --baseline)
            [ $# -ge 2 ] || { echo "unit-name-lint: --baseline needs a file" >&2; exit 2; }
            baseline=$2; shift 2 ;;
        --help)
            printf 'usage: %s [--recursive] [--baseline FILE] <dir>...\n' "$0"
            printf '       %s --selftest\n' "$0"
            exit 0 ;;
        --selftest) selftest; exit $? ;;
        --) shift; break ;;
        -*) echo "unit-name-lint: unknown option $1" >&2; exit 2 ;;
        *) break ;;
    esac
done
[ $# -gt 0 ] || { echo "unit-name-lint: no directory given" >&2; exit 2; }

bad=0
nunits=0
nbaselined=0

# baseline_count <path>: the pinned main-type count for a baselined file.
baseline_count() {
    [ -n "$baseline" ] || { printf ''; return 0; }
    [ -f "$baseline" ] || return 0
    awk -F'\t' -v p="$1" '$1 == p { print $2; exit }' "$baseline"
}

check_file() {
    f=$1
    base=$(basename "$f" .h.ct)
    nunits=$((nunits + 1))
    # Unique main type names: a forward declaration and the definition are one
    # type, and `ct_*` / MapEntry are auxiliary records.
    # A type row is a definition (`struct X {`) or a forward declaration
    # (`struct X;`) starting the line. A function that *returns* a struct
    # pointer (`pub struct Memory *ps_mem(...)`) is not a second main type;
    # matching only lines whose type name is followed by `;` / `{` keeps the
    # main-type count on declarations (R6-DOD exposes this on the `ps_*`
    # entries). The unit's own name still counts if it appears in such a
    # return-type row: the split convention lets a companion unit
    # (`Stmt.h.ct` for the object declared in `StmtCore.h.ct`) name its main
    # object only through functions.
    declared=$(sed -nE 's/^(pub )?(struct|union|enum) ([A-Za-z_][A-Za-z0-9_]*)[^(;{]*[;{].*/\3/p' "$f" \
        | LC_ALL=C sort -u \
        | grep -vE '^(ct_|MapEntry$|StrHdr$|Buf$|BoxHdr$)' || true)
    mentioned=$(sed -nE 's/^(pub )?(struct|union|enum) ([A-Za-z_][A-Za-z0-9_]*).*/\3/p' "$f" \
        | LC_ALL=C sort -u || true)
    names=$declared
    nmain=$(printf '%s\n' "$names" | grep -c . || true)
    has_base=0
    printf '%s\n' "$declared" | grep -qx "$base" && has_base=1
    if [ "$has_base" -eq 0 ] && printf '%s\n' "$mentioned" | grep -qx "$base"; then
        has_base=1
        [ "$nmain" -eq 0 ] && nmain=1
        names=$(printf '%s\n%s\n' "$declared" "$base" | grep -v '^$' || true)
    fi
    # REF-3 O5b: a role-slice unit may name its main object through the
    # `ct_` companion declared in its Core unit (`ExprCore` / `StmtCore`),
    # so the unit can drop the `{ int unused; }` placeholder without
    # losing its anchor. `ct_` records are auxiliary by construction.
    if [ "$has_base" -eq 0 ] && printf '%s\n' "$mentioned" | grep -qx "ct_$base"; then
        has_base=1
        [ "$nmain" -eq 0 ] && nmain=1
        names=$(printf '%s\n%s\n' "$declared" "ct_$base" | grep -v '^$' || true)
    fi
    # Vec.h.ct carries the container pair Vec + Map by design (PH-29).
    if [ "$base" = "Vec" ] && [ "$nmain" = "2" ] \
       && printf '%s\n' "$names" | grep -qw Vec \
       && printf '%s\n' "$names" | grep -qw Map; then
        nmain=1
    fi

    why=""
    count=0
    if [ "$has_base" -ne 1 ]; then
        why="declares no type named $base"
        count=$nmain
        [ "$count" -lt 1 ] && count=1
    elif [ "$nmain" -ne 1 ]; then
        why="has $nmain main types ($(printf '%s' "$names" | tr '\n' ' '))"
        count=$nmain
    else
        return 0
    fi

    pinned=$(baseline_count "$f")
    case "$pinned" in
        ''|*[!0-9]*) pinned=0 ;;
    esac
    if [ "$pinned" -ge "$count" ] && [ "$pinned" -ge 1 ]; then
        nbaselined=$((nbaselined + 1))
        return 0
    fi
    printf 'FAIL unit-name: %s %s\n' "$f" "$why" >&2
    bad=1
}

for dir in "$@"; do
    [ -d "$dir" ] || continue
    if [ "$recursive" -eq 1 ]; then
        list=$(find "$dir" -type f -name '*.h.ct' | LC_ALL=C sort)
    else
        list=$(find "$dir" -maxdepth 1 -type f -name '*.h.ct' | LC_ALL=C sort)
    fi
    for f in $list; do
        check_file "$f"
    done
done

printf 'unit-name lint: %d units, %d violation(s), %d baselined\n' \
    "$nunits" "$bad" "$nbaselined"
[ "$bad" -eq 0 ] && echo "unit-name lint: every .h.ct unit has one main type"
exit "$bad"
