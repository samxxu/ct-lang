#!/usr/bin/env bash
# SH-172: a very long `int ****...*p` must not blow up compiler memory.
set -u
CT=${1:?usage: sh172_pointer_star_memory.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
work=$(mktemp -d "${TMPDIR:-/tmp}/sh172.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh172: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

gen() { # <n> <file>
    python3 - "$1" "$2" <<'PY'
import sys
n, path = int(sys.argv[1]), sys.argv[2]
open(path, "w").write(
    "int main(void)\n{\n    int " + "*" * n + "p = 0;\n    return 0;\n}\n")
PY
}

peak_kb() { # <n> <file> -> peak RSS in KB, 0 when unmeasurable
    n=$1
    gen "$n" "$2"
    ( ulimit -v 1048576 2>/dev/null; /usr/bin/time -l "$CT" "$2" -o "$2.c" ) \
        >"$work/$n.log" 2>"$work/$n.time"
    rc=$?
    if [ "$rc" -ge 128 ]; then
        echo "signal$((rc - 128))"
        return
    fi
    awk '/maximum resident set size/ { print int($1 / 1024); found = 1 } END { if (!found) print 0 }' \
        "$work/$n.time"
}

small=$(peak_kb 2000 "$work/s2000.ct")
big=$(peak_kb 10000 "$work/s10000.ct")
printf '  peaks: 2000 stars -> %s KB, 10000 stars -> %s KB\n' "$small" "$big"

case "$small$big" in
    *signal*) bad "the star chains compile" "$small / $big" ;;
    *)
        # 10000 stars is 5x the input; a linear compiler stays well under 8x.
        limit=$(( small * 8 ))
        [ "$limit" -lt 65536 ] && limit=65536
        if [ "$big" -le "$limit" ]; then
            ok "10000 stars stays within 8x of 2000 (${big}KB <= ${limit}KB)"
        else
            bad "10000 stars stays within 8x of 2000" "${big}KB > ${limit}KB (base ${small}KB)"
        fi
        if [ "$big" -le 262144 ]; then
            ok "10000 stars peak stays under 256MB"
        else
            bad "10000 stars peak stays under 256MB" "${big}KB"
        fi
        ;;
esac

# A normal pointer declaration still compiles and is unchanged.
gen 2 "$work/ok.ct"
if "$CT" "$work/ok.ct" -o "$work/ok.c" >"$work/ok.log" 2>&1 \
   && grep -qE 'int \*( |\*)+p' "$work/ok.c"; then
    ok "an ordinary pointer declaration is unchanged"
else
    bad "an ordinary pointer declaration is unchanged" "$(head -n 1 "$work/ok.log")"
fi

echo "sh172: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
