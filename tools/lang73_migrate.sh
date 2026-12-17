#!/bin/sh
# LANG-73 unit migration: rename `.h.ct` to `.type.ct` atomically.
#
# D-36: renames are `git mv` in ONE commit per segment, never leaving both names
# on disk (the loader refuses same-base `.h.ct` + `.type.ct` as ambiguous).
# D-38: `.trait.ct` files are created by hand where a trait splits out; this
# script only does the mechanical rename.
#
# Usage: sh tools/lang73_migrate.sh [--dry-run] <dir>...
#   --dry-run  print the planned renames, change nothing
set -u
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
dry=0
if [ "${1:-}" = "--dry-run" ]; then dry=1; shift; fi
[ $# -gt 0 ] || { echo "usage: $0 [--dry-run] <dir>..." >&2; exit 1; }

n=0
for d in "$@"; do
    [ -d "$root/$d" ] || { echo "skip: $d is not a directory" >&2; continue; }
    for f in $(find "$root/$d" -name '*.h.ct' | sort); do
        base=${f%.h.ct}
        target="$base.type.ct"
        if [ -e "$target" ]; then
            echo "REFUSE $f: $target already exists (same-base exclusion)" >&2
            exit 1
        fi
        if [ "$dry" -eq 1 ]; then
            echo "would rename ${f#$root/} -> $(basename "$target")"
        else
            ( cd "$root" && git mv "${f#$root/}" "${target#$root/}" )
            echo "renamed ${f#$root/} -> $(basename "$target")"
        fi
        n=$((n + 1))
    done
done
if [ "$dry" -eq 1 ]; then
    echo "lang73-migrate: $n unit(s) planned (dry run, nothing changed)"
else
    echo "lang73-migrate: $n unit(s) renamed"
fi
