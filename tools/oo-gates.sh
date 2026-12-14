#!/usr/bin/env bash
# tools/oo-gates.sh - the OO checker subsection of the CI gates (S7-01, D-099).
#
# Four phased ratchets run here, one exit code each:
#   naming    tools/check-naming.py      six naming metrics (retires after S6)
#   view      tools/check-oo-view.py     const-view / write-through counts
#   ddr       tools/check-oo-ddr.py      DDR coverage / signature integrity
#   type-cap  tools/type_cap_report.py   only-down capacity baseline (D-090)
#
# Why a subsection instead of g1/g2 (D-099 ruling 1, option C): the exemption
# syntax is not homogeneous (numeric ratchet vs phase baselines vs ct-free
# tags), the lifetimes differ (naming/type-cap retire as debt clears, g1 is
# permanent discipline), and SH-162 showed an aggregated gate loses on its
# largest surface. Separate section: retirement never touches g1.
#
# Fail-closed: a missing checker or baseline is a red check, never a skip
# (CI-20 lesson). ci-gates.sh dispatches `oo` here; check-all.sh hard-links
# it in the governance precondition block; the no-skip file list lives in
# tools/ci-preflight.sh.
#
# Usage: bash tools/oo-gates.sh [naming view ddr type-cap]
# Exit: 0 all requested checks green, 1 any red, 2 usage error.
set -u

root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$root" || exit 2

if [ "$#" -eq 0 ]; then
    set -- naming view ddr type-cap
fi

red=0
green=0
for g in "$@"; do
    case "$g" in
        naming)   script=tools/check-naming.py ;;
        view)     script=tools/check-oo-view.py ;;
        ddr)      script=tools/check-oo-ddr.py ;;
        type-cap) script=tools/type_cap_report.py ;;
        *)
            echo "oo-gates: FAIL: '$g' is not one of naming view ddr type-cap" >&2
            exit 2
            ;;
    esac
    if [ ! -f "$root/$script" ]; then
        echo "gate oo-$g: exit 1 (missing $script)"
        red=$((red + 1))
        continue
    fi
    if python3 "$root/$script" --check; then
        rc=0
    else
        rc=$?
    fi
    echo "gate oo-$g: exit $rc"
    if [ "$rc" -eq 0 ]; then
        green=$((green + 1))
    else
        red=$((red + 1))
    fi
done

if [ "$red" -ne 0 ]; then
    echo "oo-gates: FAIL ($red red / $green green)" >&2
    exit 1
fi
echo "oo-gates: OK ($green/$green OO ratchet checks green)"
