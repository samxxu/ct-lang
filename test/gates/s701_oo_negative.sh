#!/bin/sh
# S7-01 (D-099 ruling 1) negative fixture: prove the OO checker subsection is
# wired for real and fails closed. Mirror of test/gates/sh193_g1_negative.sh:
#   group 1 greps the wiring (static);
#   group 2 runs the subsection on a scratch mirror -- a clean mirror must be
#   green (no false red), an injected naming violation and an injected
#   type-cap growth must both turn red and name the injected item.
# Usage: sh test/gates/s701_oo_negative.sh [repo-root]
set -u
root=${1:-$(cd "$(dirname "$0")/../.." && pwd)}
fail=0
ok(){ echo "ok   $1"; }
bad(){ echo "FAIL $1"; fail=$((fail+1)); }

# 1. wiring: the new ci-gates subsection exists and every consumer links it
if [ -f "$root/tools/oo-gates.sh" ]; then
    ok "tools/oo-gates.sh present"
else
    bad "tools/oo-gates.sh missing"
fi
if grep -q 'oo-gates.sh' "$root/selfhost/check-all.sh"; then
    ok "check-all hard-links oo-gates (SH-193 lesson)"
else
    bad "check-all does not call tools/oo-gates.sh"
fi
if grep -Eq '^[[:space:]]*oo\)' "$root/tools/ci-gates.sh"; then
    ok "ci-gates dispatches the oo subsection"
else
    bad "tools/ci-gates.sh rejects 'oo'"
fi
if [ "$(grep -c 'ci-gates.sh .* oo$' "$root/.github/workflows/ci.yml")" -ge 2 ]; then
    ok "both main CI jobs pass oo to ci-gates"
else
    bad "ci.yml does not run the oo subsection in both main jobs"
fi
if grep -q 'oo-gates.sh' "$root/tools/ci-preflight.sh"; then
    ok "preflight pins oo-gates.sh (no-skip contract)"
else
    bad "ci-preflight.sh does not require oo-gates.sh"
fi
[ "$fail" -eq 0 ] || { echo "s701_oo_negative: $fail failed"; exit 1; }

# 2. scratch mirror: the subsection runs from its own location (root resolves
# from the script), so a copied tree exercises the real dispatch. Never touches
# the working tree.
m=$(mktemp -d "${TMPDIR:-/tmp}/s701neg.XXXXXX") || { bad "mktemp"; exit 1; }
mkdir -p "$m/selfhost" "$m/docs" "$m/tools"
cp -R "$root/selfhost/ct-ast" "$m/selfhost/" \
    && cp "$root/selfhost/types.tsv" "$m/selfhost/" \
    && cp -R "$root/docs/design" "$m/docs/" \
    && cp -R "$root/tools/." "$m/tools/" \
    || { bad "mirror"; rm -rf "$m"; exit 1; }
rm -rf "$m/__pycache__" "$m/tools/__pycache__" "$m/tools/gates/__pycache__"

# clean control: untouched mirror must be green on all four checks
if ( cd "$m" && bash tools/oo-gates.sh >"$m/clean.log" 2>&1 ); then
    ok "clean mirror green (4/4 OO checks)"
else
    bad "clean mirror red (wiring false-red): $(tail -2 "$m/clean.log")"
fi

# injection A (naming): an illegal `ct_`-prefixed type must turn the naming
# check red and name the injected symbol
tg="$m/selfhost/ct-ast/tir/TGraph.h.ct"
cp "$tg" "$m/TGraph.orig"
printf 'pub struct ct_S701Probe { int a; }\n\nimpl ct_S701Probe {\n    pub static int sh190_ref(void) { return 0; }\n}\n' >> "$tg"
if ( cd "$m" && bash tools/oo-gates.sh naming >"$m/neg.log" 2>&1 ); then
    bad "naming injection accepted (check is vacuous)"
elif grep -q 'ct_S701Probe' "$m/neg.log"; then
    ok "naming injection flagged by name"
else
    bad "naming red but does not name the injection: $(tail -3 "$m/neg.log")"
fi
cp "$m/TGraph.orig" "$tg"

# injection B (type-cap): a method added to a type pinned at its cap must turn
# the only-down ratchet red. UnitGraph is pinned `row 2 2` in
# tools/gates/type-cap-baseline.tsv, so one more counted method exceeds it.
ug="$m/selfhost/ct-ast/build/UnitGraph.type.ct"
awk '/^methods UnitGraph \{/{print; print "    pub static int sh190_probe(void) { return 0; }"; next} {print}' "$ug" > "$ug.tmp" && mv "$ug.tmp" "$ug"
if ( cd "$m" && bash tools/oo-gates.sh type-cap >"$m/cap.log" 2>&1 ); then
    bad "type-cap growth accepted (ratchet vacuous)"
elif grep -q 'UnitGraph' "$m/cap.log"; then
    ok "type-cap growth flagged for UnitGraph"
else
    bad "type-cap red but does not name UnitGraph: $(tail -3 "$m/cap.log")"
fi

rm -rf "$m"
[ "$fail" = 0 ] && echo "s701_oo_negative: OK" || { echo "s701_oo_negative: $fail failed"; exit 1; }
