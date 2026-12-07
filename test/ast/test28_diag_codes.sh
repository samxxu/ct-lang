#!/bin/sh
# TEST-28 FR-09: the bare negatives under test/ast/errors/*.ct must pin the
# diagnostic code, not just "non-zero exit + a positioned diagnostic".
#
# The default text channel is byte-frozen and carries no code; `--diag-codes`
# appends ` [E-...]` / ` [W-...]` (LANG-25). This probe re-runs every bare
# negative with that flag and compares the code against
# test/ast/errors/diag-codes.tsv:
#
#   <fixture-stem> <TAB> <code> [<TAB> <message-substring>]
#
# The optional third column keeps the key wording asserted with `grep -Fq`;
# fixtures without it are pinned on the code alone.
#
# Modes:
#   - the default (`require_all=1`) requires every bare negative to be pinned;
#   - `TEST28_DIAG_REQUIRE_ALL=0` requires only every *specifically* coded
#     diagnostic (anything other than the E-PARSE-999 fallback) to be pinned;
#
# The three `p37_sig_*` fixtures compile successfully (warning-only) and are
# asserted by test/ast/p37_probe.sh; this probe skips them exactly as the
# check-ast bare-negative loop does.
#
# Usage: sh test/ast/test28_diag_codes.sh <ct-ast>
#        TEST28_DIAG_REQUIRE_ALL=0 sh test/ast/test28_diag_codes.sh <ct-ast>
set -u

CT=${1:?usage: test28_diag_codes.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1

table="$root/test/ast/errors/diag-codes.tsv"
require_all=${TEST28_DIAG_REQUIRE_ALL:-1}
case "$require_all" in
    0|1) ;;
    *) echo "test28/diag-codes: TEST28_DIAG_REQUIRE_ALL must be 0 or 1" >&2; exit 2 ;;
esac

export CT_C_BOUNDARY=allow
work=$(mktemp -d "${TMPDIR:-/tmp}/t28codes.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
bad() { fail=$((fail + 1)); echo "FAIL test28/diag-codes: $1" >&2; }

# One compile per fixture: cache the raw log and the extracted code.
total=0
specific=0
: >"$work/codes"
for f in test/ast/errors/*.ct; do
    [ -f "$f" ] || continue
    b=$(basename "$f" .ct)
    case "$b" in p37_sig_*) continue ;; esac
    total=$((total + 1))
    log="$work/$b.log"
    if "$CT" --diag-codes "$f" -o "$work/$b.c" >"$log" 2>&1; then
        bad "$b: expected a non-zero exit with --diag-codes"
        continue
    fi
    line=$(grep -E '^[^:]+:[0-9]+:[0-9]+: (error|warning): ' "$log" | head -1)
    if [ -z "$line" ]; then
        bad "$b: no positioned diagnostic: $(head -1 "$log")"
        continue
    fi
    code=$(printf '%s\n' "$line" | grep -oE '\[[EW]-[A-Z]+-[0-9]{3}\]$' | tr -d '[]')
    if [ -z "$code" ]; then
        bad "$b: --diag-codes did not append a code: $line"
        continue
    fi
    printf '%s\t%s\n' "$b" "$code" >>"$work/codes"
    if [ "$code" != "E-PARSE-999" ]; then
        specific=$((specific + 1))
    fi
done

# Validate every table row: the fixture exists, the code matches, and the
# optional message substring is present in the diagnostic stream.
pinned=0
if [ -f "$table" ]; then
    seen="$work/seen"
    : >"$seen"
    while IFS="$(printf '\t')" read -r fx code msg; do
        case "$fx" in ''|'#'*) continue ;; esac
        if ! grep -qxF "$fx" "$seen"; then
            printf '%s\n' "$fx" >>"$seen"
        else
            bad "duplicate table entry: $fx"
            continue
        fi
        actual=$(awk -F'\t' -v k="$fx" '$1 == k { print $2; exit }' "$work/codes")
        if [ -z "$actual" ]; then
            bad "table entry has no bare negative fixture: $fx"
            continue
        fi
        pinned=$((pinned + 1))
        if [ "$actual" != "$code" ]; then
            bad "$fx: expected [$code], got [$actual]"
            continue
        fi
        if [ -n "$msg" ] && ! grep -Fq "$msg" "$work/$fx.log"; then
            bad "$fx: diagnostic does not contain: $msg"
        fi
    done <"$table"
fi

# Coverage: a specifically coded diagnostic that is absent from the table is a
# regression in this gate, not a silent skip. In require-all mode every bare
# negative must be pinned.
unpinned=0
while IFS="$(printf '\t')" read -r b code; do
    if [ -f "$table" ] && grep -qxF "$b" "$seen" 2>/dev/null; then
        continue
    fi
    if [ "$require_all" -eq 1 ]; then
        bad "$b: no diag-codes.tsv entry (code [$code])"
        unpinned=$((unpinned + 1))
    elif [ "$code" != "E-PARSE-999" ]; then
        bad "$b: specifically coded [$code] but not pinned"
        unpinned=$((unpinned + 1))
    fi
done <"$work/codes"

echo "test28/diag-codes: $pinned/$total pinned, $specific specifically coded" \
     "(require_all=$require_all, unpinned=$unpinned)"
[ "$fail" -eq 0 ] && [ "$unpinned" -eq 0 ]
