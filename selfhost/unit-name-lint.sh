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
            exit 0 ;;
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
    names=$(sed -nE 's/^(pub )?(struct|union|enum) ([A-Za-z_][A-Za-z0-9_]*).*/\3/p' "$f" \
        | LC_ALL=C sort -u \
        | grep -vE '^(ct_|MapEntry$)' || true)
    nmain=$(printf '%s\n' "$names" | grep -c . || true)
    has_base=0
    printf '%s\n' "$names" | grep -qx "$base" && has_base=1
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
