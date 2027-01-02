#!/usr/bin/env bash
# tools/ci-preflight.sh - CI-20 preflight for the governance gates.
#
# The seven governance gates (G1/G2/G4/G5/G6/G7/G9) run in the main Linux and
# macOS CI jobs next to G0/G8. Before any of them starts, prove the two things a
# silent skip would hide: Python >= 3.7 is on PATH, and every script the gates
# dispatch is in the tree. A missing item names itself and exits 1 -- the job is
# red, never "skip".
#
# Usage: bash tools/ci-preflight.sh
# Exit: 0 every prerequisite present, 1 any missing/too old.
set -u

root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$root" || exit 1

fail=0
missing=0

need() {
    if [ ! -e "$1" ]; then
        echo "ci-preflight: FAIL: missing $1" >&2
        fail=1
        missing=$((missing + 1))
    fi
}

for tool in python3 git tar; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ci-preflight: FAIL: '$tool' is not on PATH" >&2
        fail=1
        missing=$((missing + 1))
    fi
done

if command -v python3 >/dev/null 2>&1; then
    py="$(python3 -c 'import platform; print(platform.python_version())' 2>/dev/null || true)"
    if python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 7) else 1)' 2>/dev/null; then
        echo "ci-preflight: python3 ${py:-unknown} (>= 3.7)"
    else
        echo "ci-preflight: FAIL: python3 ${py:-unknown} is older than 3.7" >&2
        fail=1
    fi
fi

# `tools/linux-verify.sh` (D-44/D-45) is the local complement that replays the
# runner dialect (GCC warnings, dash /bin/sh) in containers. It is not a gate
# here, but a missing copy means nobody can reproduce a Linux-only red.
#
# The gate entry plus every script the `g1 g2 g4 g5 g6 g7 g9` dispatch needs,
# and the OO subsection `oo` dispatches to (tools/oo-gates.sh, D-099 S7-01).
# This list is the no-skip contract: delete a script and CI stops here.
for f in \
    tools/check.sh \
    tools/oo-gates.sh \
    tools/check-naming.py \
    tools/gates/naming-baseline.tsv \
    tools/check-oo-view.py \
    tools/check-oo-ddr.py \
    tools/type_cap_report.py \
    tools/module_check.py \
    tools/p85_inventory.py \
    tools/gates/type-cap-baseline.tsv \
    docs/design/oo-type-spec.tsv \
    tools/gates/phase_id.py \
    tools/gates/phase_card.py \
    tools/gates/free_fn_check.py \
    tools/gates/ct-free-baseline.tsv \
    tools/gates/type_level_check.py \
    tools/gates/type-level-baseline.tsv \
    tools/gates/acc_map.py \
    tools/gates/issue_ledger.py \
    tools/gates/secret_scan.py \
    tools/gates/spec_pin.py \
    tools/check-feature-matrix.py \
    tools/migrate_lint.py \
    test/docs/check-docs.py \
    selfhost/check-warnings.sh \
    selfhost/seed-files.sh \
    tools/linux-verify.sh \
    bootstrap/MANIFEST.sha256 \
    AGENTS.md \
    docs/governance-map.tsv \
    docs/spec/ai-coding-workflow.md
do
    need "$f"
done

if [ "$fail" -ne 0 ]; then
    echo "ci-preflight: FAIL ($missing missing prerequisite(s))" >&2
    exit 1
fi
echo "ci-preflight: OK (all governance gate prerequisites present)"
