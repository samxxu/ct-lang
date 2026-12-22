#!/bin/sh
# SH-200: both `BndCfg::set_source(...)` calls in Module.h.ct must honour the
# returned status. A discarded `-1` (malloc failed inside ct_cname_scan) leaves
# the lexer stream's source NULL and the next step dereferences it -> SIGSEGV.
#
# The claim (SH-200 现象/验收):
#   1. every `BndCfg::set_source(` call site is guarded by a status check;
#   2. the first site (the one that owns `buf`) frees it on the failure path,
#      so a failed load does not leak the buffer either.
#
# Usage: sh test/ast/sh200_setsource_checked.sh [repo-root]
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}

src="$root/selfhost/ct-ast/build/Module.h.ct"
[ -f "$src" ] || { echo "FAIL sh200: $src not found" >&2; exit 1; }

bad=0
n=0
# Walk every call site; the following non-blank line must consume the status.
while IFS= read -r lineno; do
    n=$((n + 1))
    # The status may be consumed on the same line (`if (set_source(...) != 0)`)
    # or on the following non-blank one.
    same=$(sed -n "${lineno}p" "$src")
    case "$same" in
        *"!= 0"*|*"!=0"*) continue ;;
    esac
    next=$(awk -v L="$lineno" 'NR > L && $0 !~ /^[[:space:]]*$/ { print; exit }' "$src")
    case "$next" in
        *"!= 0"*|*"!=0"*)
            ;;
        *)
            echo "FAIL sh200: set_source call at line $lineno discards its status; next line is: $next" >&2
            bad=$((bad + 1))
            ;;
    esac
done <<EOF
$(grep -n 'BndCfg::set_source(' "$src" | cut -d: -f1)
EOF

if [ "$n" -eq 0 ]; then
    echo "FAIL sh200: no BndCfg::set_source call sites found in $src" >&2
    exit 1
fi

[ "$bad" -eq 0 ] || exit 1

# The owning site (the one with `buf`) must free the buffer when it gives up.
if ! awk '
    /BndCfg::set_source\(buf,/ { f = 1; next }
    f && /free\(buf\)/ { found = 1; exit }
    f && /^[[:space:]]*}/ { exit }
    END { exit(found ? 0 : 1) }
' "$src"; then
    echo "FAIL sh200: the set_source(buf, ...) failure path does not free(buf)" >&2
    exit 1
fi

echo "sh200: OK ($n set_source call site(s) checked, buffer freed on failure)"
exit 0
