#!/usr/bin/env bash
# S5-02 + SH-208 (DG-05): mutable file-scope state must have exactly one owner
# row in docs/design/oo-global-owners.tsv.
#
# The first version only matched `^static ... g_*`, which missed three real
# spellings of mutable global state:
#   * `pub int g_x = 1;`            -- exported globals
#   * `pub struct Pkg g_pkg;`       -- exported instance globals
#   * `static int mem2_args;`       -- non-`g_` file-scope statics
#   * `static int n;` inside a body -- function-local statics (the S6 case)
# SH-208 widens the detector to all four and keeps the one-row-per-name contract.
#
# Usage:
#   check-global-owners.sh                 ratchet check against the owner table
#   check-global-owners.sh --list          print the detected names
#   check-global-owners.sh --scan <root>   print the names detected under <root>
set -u
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tab="$root/docs/design/oo-global-owners.tsv"

# detect_globals <root>: the wide set, one name per line, sorted -u.
#
# Rules (deliberately structural, not name-based, so `mem2_*` is covered):
#   1. a file-scope declaration that starts at column 1 with `static` and has no
#      `(` before the `=`/`;`  -> file-scope static data;
#   2. the same, but starting with `pub` (an exported global);
#   3. `static` data declarations indented inside a function body (a local
#      static: still mutable state shared across calls).
define_detect() { :; }
detect_globals() {
    # Only SINGLE-LINE declarations: a `static struct X` that wraps onto the next
    # line would otherwise yield the type name as a global. A declaration is
    # mutable global data when it is
    #   * file scope  (`^(static|pub) ...;`), or
    #   * indented    (`^[ ]+static ...;`, a function-local static),
    # and is NOT a bare type declaration, a #define, a prototype or a function.
    # A function-pointer global (`pub int (*g_x)(...)`) gets its own arm.
    local scan_root=$1
    {
        grep -rhoE '^(static|pub)[^;]*\(\*[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*\)' \
            "$scan_root" --include='*.ct' 2>/dev/null \
            | sed -E 's/.*\(\*[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*\).*/\1/'
        grep -rhE '^(static|pub)[^;()]*;[[:space:]]*$|^[[:space:]]+static[^;()]*;[[:space:]]*$' \
            "$scan_root" --include='*.ct' 2>/dev/null \
            | awk '{
                line = $0
                sub(/;[[:space:]]*$/, "", line)
                if (line ~ /^[[:space:]]*#/) next
                if (line ~ /^[[:space:]]*(pub[[:space:]]+)?(static[[:space:]]+)?(struct|union|enum|typedef)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*[[:space:]]*$/) next
                sub(/[[:space:]]*=.*$/, "", line)
                sub(/\[[^]]*\][[:space:]]*$/, "", line)
                n = split(line, tok, /[^A-Za-z0-9_]+/)
                name = ""
                for (i = n; i >= 1; i--) if (tok[i] != "") { name = tok[i]; break }
                if (name != "") print name
            }'
    } | grep -vE '^(static|pub|const|struct|union|enum|int|char|void|long|short|unsigned|signed|float|double|_Bool|extern)$' \
      | grep -E '^[A-Za-z_][A-Za-z0-9_]*$' \
      | LC_ALL=C sort -u
}

case "${1:-}" in
    --list)
        detect_globals "$root/selfhost/ct-ast"
        exit 0 ;;
    --scan)
        [ $# -ge 2 ] || { echo "usage: $0 --scan <root>" >&2; exit 2; }
        detect_globals "$2/selfhost/ct-ast"
        exit 0 ;;
esac

[ -f "$tab" ] || { echo "missing $tab" >&2; exit 1; }
# comparisons are byte-ordered, so `_` sorts before letters the same way on
# every host (a locale-aware sort put `g_body_hook` in a different place).
actual=$(detect_globals "$root/selfhost/ct-ast")
rows=$(tail -n +2 "$tab" | cut -f1 | LC_ALL=C sort -u)
if [ "$actual" != "$rows" ]; then
    echo "owner table does not match the wide global set" >&2
    diff <(echo "$actual") <(echo "$rows") | head -30 >&2
    exit 1
fi
bad=$(tail -n +2 "$tab" | awk -F'\t' 'NF<6 || $5=="" || $5=="ARCH-TBD"')
[ -z "$bad" ] || { echo "rows without an owner:" >&2; echo "$bad" >&2; exit 1; }
echo "global owners: OK ($(echo "$rows" | wc -l | tr -d ' ') unique globals, wide set)"
