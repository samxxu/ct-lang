#!/usr/bin/env bash
# tools/ci-gates.sh - run the governance gates in CI, one exit code per gate.
#
# CI-20: the two main jobs (ubuntu-gcc, macos-clang) must judge G1/G2/G4/G5/G6/
# G7/G9, not only G0/G8. This runner is what the workflow calls; it is also the
# local stand-in for `act`.
#
# Usage: bash tools/ci-gates.sh [g1 g2 g4 g5 g6 g7 g9 oo]
#
# `oo` is the OO checker subsection (S7-01, D-099 ruling 1): it dispatches to
# tools/oo-gates.sh instead of tools/check.sh, but keeps the same contract --
# one exit code per gate, printed name, no skips.
#
# No arguments runs the full CI-20 set. The workflow passes the seven gates
# explicitly so the log names them; a subset is accepted for local debugging.
# Preflight runs first: Python < 3.7 or a missing script fails the step before
# any gate runs (never a skip). Every gate's output is printed, followed by
# `gate <name>: exit <code>`; one red gate fails the run.
set -u

root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$root" || exit 1

bash "$root/tools/ci-preflight.sh" || exit 1

if [ "$#" -eq 0 ]; then
    set -- g1 g2 g4 g5 g6 g7 g9 oo
fi

red=0
green=0
for g in "$@"; do
    case "$g" in
        g1|g2|g4|g5|g6|g7|g9) dispatch=(bash "$root/tools/check.sh" "$g") ;;
        oo) dispatch=(bash "$root/tools/oo-gates.sh") ;;
        *)
            echo "ci-gates: FAIL: '$g' is not one of the CI governance gates" >&2
            exit 2
            ;;
    esac
    log="$(mktemp "${TMPDIR:-/tmp}/ci-gate.XXXXXX")" || exit 1
    if "${dispatch[@]}" >"$log" 2>&1; then
        rc=0
    else
        rc=$?
    fi
    cat "$log"
    rm -f "$log"
    echo "gate $g: exit $rc"
    if [ "$rc" -eq 0 ]; then
        green=$((green + 1))
    else
        red=$((red + 1))
    fi
done

if [ "$red" -ne 0 ]; then
    echo "ci-gates: FAIL ($red red / $green green)" >&2
    exit 1
fi
echo "ci-gates: OK ($green/$green governance gates green)"
