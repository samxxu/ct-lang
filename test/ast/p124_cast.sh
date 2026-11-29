#!/bin/sh
# SH-124: a cast target must be a scalar, pointer, function-pointer typedef or
# enum. The parser judges the target after the type reader, so a visible alias
# (`String` -> `struct String`) and a typedef that keeps its own spelling are
# both refused; an unknown name is refused unless it is a standard header
# typedef the unit includes. `ct compile`, `ct check` and `ct check --types`
# must agree, and a failed compile must leave no `.c`.
#
# Usage: sh test/ast/p124_cast.sh <ct-ast>
set -u
ctast=${1:?usage: p124_cast.sh <ct-ast>}
ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast")
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/p124cast.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p124/cast: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

# The exact cast spelling each negative fixture carries; the probe derives the
# line and the `(` column from it, so the fixture can move without a hardcoded
# position.
cast_text() {
    case "$(basename "$1" .ct)" in
        cast_struct_value) echo '(struct S)x' ;;
        cast_union_value)  echo '(union U)x' ;;
        cast_alias_struct) echo '(Foo)x' ;;
        cast_string)       echo '(String)v' ;;
        cast_str)          echo '(Str)s' ;;
        cast_string_same)  echo '(String)String' ;;
        cast_unknown)      echo '(NoSuchType)n' ;;
        *)                 echo '' ;;
    esac
}

# positioned <log> <label> <file> <want-line> <want-col>
positioned() {
    log=$1; label=$2; file=$3; wl=$4; wc=$5
    got_line=$(sed -n 's/^[^:]*:\([0-9][0-9]*\):[0-9][0-9]*: error:.*/\1/p' "$log" | head -1)
    got_col=$(sed -n 's/^[^:]*:[0-9][0-9]*:\([0-9][0-9]*\): error:.*/\1/p' "$log" | head -1)
    if [ "$got_line" != "$wl" ] || [ "$got_col" != "$wc" ]; then
        bad "$label" "diagnostic at ${got_line:-?}:${got_col:-?}, expected the cast '(' at $wl:$wc: $(head -1 "$log")"
        return 1
    fi
    return 0
}

# ---- negatives: all three entries, positioned at the cast, no artifact ----
for f in test/ast/errors/cast_*.ct; do
    b=$(basename "$f" .ct)
    want=$(cast_text "$f")
    # the fixture's comment names the cast too; the code occurrence is last
    wl=$(grep -nF "$want" "$f" | tail -1 | cut -d: -f1)
    wc=$(sed -n "${wl}p" "$f" | awk -v p="$want" '{ i = index($0, p); if (i > 0) { print i; exit } }')
    if [ -z "$want" ] || [ -z "$wl" ] || [ -z "$wc" ]; then
        bad "$b" "the fixture does not contain its cast spelling '$want'"
        continue
    fi
    out="$work/$b.c"
    rm -f "$out"
    if "$ctast" compile "$f" -o "$out" >"$work/$b.compile" 2>&1; then
        bad "$b compile" "expected a non-zero exit"
        continue
    fi
    if [ -f "$out" ]; then
        bad "$b compile" "a failed compile wrote $out"
        continue
    fi
    if ! grep -Eq 'in cast|cast target' "$work/$b.compile"; then
        bad "$b compile" "the diagnostic does not name the cast rule: $(head -1 "$work/$b.compile")"
        continue
    fi
    positioned "$work/$b.compile" "$b compile" "$f" "$wl" "$wc" || continue

    for mode in check "check --types"; do
        tag=$(printf '%s' "$mode" | tr ' ' '-')
        if "$ctast" $mode "$f" >"$work/$b.$tag" 2>&1; then
            bad "$b $mode" "expected a non-zero exit"
            continue
        fi
        if ! grep -q 'error: ' "$work/$b.$tag"; then
            bad "$b $mode" "no error diagnostic: $(head -1 "$work/$b.$tag")"
            continue
        fi
        positioned "$work/$b.$tag" "$b $mode" "$f" "$wl" "$wc" || continue
    done
    ok "$b (compile / check / --types agree, no .c)"
done

# ---- the two aliases name the actual object type in the message ----
if grep -q "got 'struct String'" "$work/cast_string.compile"; then
    ok "String resolves to struct String in the diagnostic"
else
    bad "String diagnostic" "expected \"got 'struct String'\": $(head -1 "$work/cast_string.compile")"
fi
if grep -q "unknown type 'NoSuchType' in cast" "$work/cast_unknown.compile"; then
    ok "unknown casts name the unknown type"
else
    bad "unknown diagnostic" "expected \"unknown type 'NoSuchType' in cast\""
fi

# ---- positives: scalar / pointer / enum / function-pointer typedef ----
pos=test/ast/325_cast_targets/prog.ct
if "$ctast" compile "$pos" -o "$work/pos.c" >"$work/pos.compile" 2>&1; then
    ok "positive fixture compiles"
else
    bad "positive compile" "$(head -2 "$work/pos.compile")"
fi
if [ -f "$work/pos.c" ] && "${CC:-cc}" -Wall -Wextra -std=c99 "$work/pos.c" -o "$work/pos.bin" 2>"$work/pos.cc"; then
    if "$work/pos.bin" >"$work/pos.out" 2>&1 \
       && cmp -s "$work/pos.out" test/ast/325_cast_targets/prog.expected.out; then
        ok "positive fixture builds and runs"
    else
        bad "positive run" "$(cat "$work/pos.out" 2>/dev/null)"
    fi
else
    bad "positive build" "$(head -3 "$work/pos.cc" 2>/dev/null)"
fi
for mode in check "check --types"; do
    if "$ctast" $mode "$pos" >"$work/pos.$mode" 2>&1; then
        ok "positive fixture passes $mode"
    else
        bad "positive $mode" "$(head -2 "$work/pos.$mode")"
    fi
done

exit "$fail"
