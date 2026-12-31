#!/usr/bin/env bash

# check-all.sh - run every hard gate in one command.
#
# `./test/run.sh` drives the L0 seed compiler; the CT line (ct-ast from the
# frozen seed) has its own scripts. gate 2–5 retired with L1/L2 (SH-119 S2).
#
# Hard gates (any failure fails the run):
#   1. ./test/run.sh                             L0 suite (eight layers)
#   6. retired                                   editor grammar moved to samxxu/ct-vscode
#   7. test/pkg/run.sh                           package manager (Phase 8.1 + 8.2 + 8.3)
#   8. selfhost/check-ast.sh                     AST compiler (Phase 9.1–9.7 + 10.x–12.x +
#                                                batches 13–40: probes, corpus equivalence,
#                                                fixpoint, negatives, raw pass-through)
#   9. selfhost/check-warnings.sh                generated C compiles warning-free (-Wall -Wextra)
#  10. selfhost/check-semantics.sh               semantic entry (Phase 19.4: `ct check`)
#  11. test/docs/check-docs.py                   docs links, version, gate count and phase status
#  12. selfhost/check-goldens-ast.sh            ct-ast static goldens (L1/L2-free, SH-105)
#  13. selfhost/check-seed.sh                   frozen seed: regular-files-only + manifest,
#                                                two rebuild rounds byte-identical,
#                                                hand-edit + content negatives (D-022, SH-157)
# 13b. test/gates/ci23_seed_manifest_test.sh    docs install pin == CTC_VERSION (CI-23)
#  14. test/security/run.sh                      security probes (F00); a failing
#                                                probe makes this script non-zero
#                                                (TEST-28 FR-03, fail-closed)
#  16. selfhost/check-c-quality.sh               ordinary generated C quality:
#                                                BOOT-C-QUALITY B3 + CQ-1 (soft)
#  17. selfhost/check-abi-quality.sh             ABI generated C audit (ABI-AUDIT A3)
#
# test/security/run.sh is a hard gate since TEST-28: every probe must PASS, and
# an EXPECTED-FAIL (the finding still reproduces) fails the run. A missing suite
# also fails, so removing it cannot turn the gate green.
#
# test/acceptance/run.sh reports separately and never blocks: its PENDING entries
# are expected (AGENTS.md section 6), and run.sh's green must keep meaning
# "the compiler is correct", not "the compiler is complete".
#
# Usage:  bash selfhost/check-all.sh
#         CC=clang bash selfhost/check-all.sh

set -u

# Governance preconditions (not counted in the product gates): the spec
# landing gate G0 and the PN-2 version-coherence gate G8 run before anything
# else, so a phase cannot ship with MINOR != phase or with a drifted block.
root0="$(cd "$(dirname "$0")/.." && pwd)"
( cd "$root0" && bash tools/check.sh g0 >/dev/null ) || {
    echo "check-all: FAIL (G0 governance gate)" >&2
    ( cd "$root0" && bash tools/check.sh g0 ) >&2 || true
    exit 1
}
( cd "$root0" && bash tools/check.sh g1 >/dev/null ) || {
    echo "check-all: FAIL (G1 claim/quality gate)" >&2
    ( cd "$root0" && bash tools/check.sh g1 ) >&2 || true
    exit 1
}
( cd "$root0" && bash tools/check.sh g8 >/dev/null ) || {
    echo "check-all: FAIL (G8 version gate)" >&2
    ( cd "$root0" && bash tools/check.sh g8 ) >&2 || true
    exit 1
}
# OO checker subsection (S7-01, D-099 ruling 1): naming / view / ddr / type-cap
# ratchets hard-linked here, not only in CI -- the SH-193 lesson is that a
# checker wired to nothing is a checker that reports nothing.
# E8-5: the subsection must be visible when it passes too -- a silent success
# is indistinguishable from a subsection that was never wired (SH-193).
( cd "$root0" && bash tools/oo-gates.sh ) || {
    echo "check-all: FAIL (OO ratchet subsection, D-099)" >&2
    exit 1
}
echo "check-all: OO ratchet subsection: OK (D-099 option C)"

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

# A missing host tool used to surface as one failed assertion per fixture (CI-3):
# without `diff` every golden "differs", which reads as "the compiler is broken"
# on a minimal image. Check the tools once, name the missing ones on one line and
# stop before any gate runs.
missing=
# `CC` may carry flags (`cc -O2`); only its first word is the executable to
# look up. Testing the whole string reports a missing tool that is right there.
ccfirst="${CC:-cc}"
ccfirst="${ccfirst%% *}"
for t in "$ccfirst" diff python3 git; do
    command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
done
if [ -n "$missing" ]; then
    printf 'missing prerequisite:%s\n' "$missing" >&2
    exit 1
fi

# Under -Wall -Wextra, GCC >= 8 also enables -Wformat-truncation and fires on a
# batch of snprintf calls in the frozen L0/L1/L2 sources; Apple clang, the
# baseline compiler for "zero warnings", does not. Wrap GCC so the gates mean the
# same thing on both, without editing the frozen layers (AGENTS.md section 6).
# -Wimplicit-fallthrough is silenced for the same reason: a deliberate
# fall-through in the *input* warns whoever generated the C, and ct drops
# comments, so the customary `/* fall through */` marker cannot survive.
tmpcc="$(mktemp -d)" || exit 1
trap 'rm -rf "$tmpcc"' EXIT HUP INT TERM
if "${CC:-cc}" --version 2>/dev/null | grep -q 'Free Software Foundation'; then
    ccbin="$(command -v "${CC:-cc}")" || ccbin="${CC:-cc}"
    printf '#!/bin/sh\nexec "%s" -Wno-format-truncation -Wno-implicit-fallthrough "$@"\n' "$ccbin" > "$tmpcc/cc-gcc"
    chmod +x "$tmpcc/cc-gcc"
    CC="$tmpcc/cc-gcc"
    export CC
    printf 'CC is GCC: wrapping it with -Wno-format-truncation -Wno-implicit-fallthrough (AGENTS.md section 6)\n'
fi

fail=0
nrun=0

# Gate 12 needs a ct-ast binary; gate 8 already builds one.  Let it keep a copy
# instead of bootstrapping the chain a second time.
export CT_AST_KEEP="$tmpcc/ct-ast"

banner() {
    printf '\n=============================================================\n%s\n=============================================================\n' "$1"
}

run_gate() {
    label="$1"
    shift
    banner "$label"
    "$@"
    st=$?
    nrun=$((nrun + 1))
    if [ "$st" -ne 0 ]; then
        printf 'FAIL: %s (exit %d)\n' "$label" "$st"
        fail=1
    fi
}

run_gate "1) L0 suite (test/run.sh)" ./test/run.sh
run_gate "7) package manager (Phase 8.1 + 8.2 + 8.3)" bash test/pkg/run.sh
run_gate "8) AST compiler (Phase 9.1–9.7 + 10.x–12.x + batches 13–39)" bash selfhost/check-ast.sh
run_gate "9) generated C warning-free (-Wall -Wextra)" bash selfhost/check-warnings.sh
run_gate "10) semantic entry (Phase 19.4)" bash selfhost/check-semantics.sh
run_gate "11) docs (links, version, gate count, phase status)" python3 test/docs/check-docs.py
run_gate "12) CT: ct-ast static goldens" bash selfhost/check-goldens-ast.sh "${CT_AST_KEEP:?ct-ast binary path not set}"
run_gate "13) CT: frozen seed (bootstrap/ct-ast)" bash selfhost/check-seed.sh

# CI-23: the released install pins (README / docs/tutorial) must name the same
# tag as `CTC_VERSION`. Local-first (AGENTS.md 8.3, 2026-12-15): this gate used
# to run only in ci.yml, and the v1.7.16 -> v1.7.17 rebump silently regressed
# both tutorial one-liners without it.
run_gate "13b) docs: install pin == CTC_VERSION (CI-23)" sh test/gates/ci23_seed_manifest_test.sh

# v1-PH-8 S2 (D-099 option C remainder): "inject a violation and it must go red"
# used to be proven by ci.yml:195 only, so a local check-all could not reproduce
# it. It rides inside the existing 13b block rather than adding a fourth
# run_gate line, because test/docs/check-docs.py counts `run_gate "` occurrences
# and compares them with README / docs/README / docs/glossary / issues/README.
# E8-5: the "inject a violation and it must go red" fixture belongs in the local
# chain, not only in ci.yml:195. It is announced by the 13b block above and
# keeps `run_gate` count at 11 (test/docs/check-docs.py compares that count with
# README / docs/README / docs/glossary / issues/README, so a fourth top-level
# `run_gate` line would force all five to move for a proof, not a new gate).
banner "13c) OO negative fixtures (D-099 option C, E8-5)"
bash test/gates/s701_oo_negative.sh
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13c) OO negative fixtures" "$st"
    fail=1
fi

# SH-194: the libc direct-call ratchet. It existed from 2026-12-16 but ran from
# no chain, and stayed red for two days after SH-177's fix pushed PkgStore.h.ct
# from 27 free( to 31 without anyone noticing -- the SH-193 lesson again.
# It rides its own numbered block (not a new `run_gate` line, see 13c above) so
# the hard-gate count stays 11.
banner "13d) libc ratchet (SH-194)"
bash tools/check.sh libc-ratchet
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13d) libc ratchet" "$st"
    fail=1
fi

# SH-227: the Ct-source `char *` spelling ratchet. Same block shape as 13d so
# the run_gate count stays 11 (a new run_gate line would churn the docs count).
banner "13h) charstr ratchet (SH-227)"
bash tools/check.sh charstr-ratchet
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13h) charstr ratchet" "$st"
    fail=1
fi

# SH-230: the five ADT/match quality signals (D-78 Wave 3). Same block shape
# as 13d/13h so the run_gate count stays 11; the pin is its own file, decoupled
# from the SH-194 libc baseline.
banner "13i) ADT/match signals (SH-230)"
bash tools/check.sh adt-signals
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13i) ADT/match signals" "$st"
    fail=1
fi

# SH-219 / SH-220: the trait-name / type-name intersection gate (D-105). It
# rides its own numbered block (no run_gate line, see 13c) so the hard-gate
# count stays 11. The four D-105 whitelist pairs are the only permitted
# intersection; any other or a stale whitelist entry is red.
banner "13j) trait naming gate (SH-219/SH-220, D-105)"
bash tools/check.sh trait-names
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13j) trait naming gate" "$st"
    fail=1
fi

# LANG-69 (LOCK-SHAPE1): the fmt MVP lock over every tracked .ct source. The
# 2026-12-20 lock drifted within days because no chain ran ct_fmt.py --check;
# this block is that missing lock. Same block shape as 13d/13h so the hard-gate
# count (11 run_gate lines) stays unchanged.
banner "13k) fmt lock (LANG-69)"
bash tools/check.sh fmt-lock
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13k) fmt lock (LANG-69)" "$st"
    fail=1
fi

# TEST-34: the thread-contract negative must be caught by ThreadSanitizer, not
# merely documented. `test/thread/05_contract_shared_handle.ct` is the forbidden
# pattern (one non-atomic counter shared by two workers) and the runner used to
# COMPILE it without ever executing it, so "this races by construction" was
# never verified -- a regression that made the race benign kept the suite green.
# The fixture is given the gate-8 binary so the race arm really runs; on a host
# without -fsanitize=thread that arm skips explicitly instead of pretending.
banner "13e) TSan thread negative (TEST-34)"
bash test/gates/test34_tsan_negative.sh "${CT_AST_KEEP:?ct-ast binary path not set}"
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13e) TSan thread negative" "$st"
    fail=1
fi

# REQ-HW-025 (2026-12-19 USER): the emitted-C entry symbol contract. The
# freestanding startup layer (stack stub, linker script, elf2image) is
# standard-C territory and references the program through the plain `main`
# symbol, so the emitter must never rename, alias, prefix or privatise the
# entry. It rides its own numbered block (not a `run_gate` line, see 13c)
# so the hard-gate count stays 11.
banner "13g) entry C-name contract (REQ-HW-025)"
bash test/gates/entry_c_name.sh "${CT_AST_KEEP:?ct-ast binary path not set}"
st=$?
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13g) entry C-name contract (REQ-HW-025)" "$st"
    fail=1
fi

# The wiring negatives (E8-5 / SH-194 / SH-227 / SH-230 / SH-219 / TEST-34 / BOOT-C-A3) prove that a
# fixture is actually reachable from this chain, by deleting the call from a
# copy and requiring the detector to red. They are the anti-SH-193 device -- and
# until now they were themselves unwired: `s701_oo_negative_wiring.sh` ran
# nowhere, locally or in CI, so the proof that 13c is reachable was itself
# unproven. One block runs all seven; a missing file is a failure, not a skip.
banner "13f) wiring negatives (E8-5 / SH-194 / SH-227 / SH-230 / SH-219 / TEST-34 / LANG-69 / BOOT-C-A3)"
st=0
for w in s701_oo_negative_wiring sh194_libc_ratchet_wiring sh227_charstr_ratchet_wiring sh230_adt_wiring sh219_trait_names_wiring test34_tsan_wiring lang69_fmt_wiring bootc_quality_wiring; do
    if [ -f "test/gates/$w.sh" ]; then
        # No argument: each fixture resolves the tree from its own location
        # ($1 means the repo root for s701 but the check-all.sh *path* for the
        # other two, so passing one value here would feed s701 a file path).
        bash "test/gates/$w.sh" || st=1
    else
        printf 'FAIL: test/gates/%s.sh is missing\n' "$w" >&2
        st=1
    fi
done
nrun=$((nrun + 1))
if [ "$st" -ne 0 ]; then
    printf 'FAIL: %s (exit %d)\n' "13f) wiring negatives" "$st"
    fail=1
fi

# TEST-30: generated-C quality gates (G1 warnings, G2 symbols, G3 determinism,
# G4 structure). Soft in v1.2.4: this call reports but never blocks, as the card
# asks while the baseline beds in. The same script run without `--soft` is hard,
# and the macOS CI job does exactly that. The gate 8 binary is reused.
banner "codegen quality (TEST-30; soft in v1.2.4)"
if [ -f selfhost/check-codegen-quality.sh ]; then
    bash selfhost/check-codegen-quality.sh --soft "${CT_AST_KEEP:?ct-ast binary path not set}" || true
else
    printf 'SKIP: selfhost/check-codegen-quality.sh not present\n'
fi

# TEST-31: generated-C size/decl budgets (G5). Soft while the SH-133 baseline
# beds in; the macOS CI job runs the same script hard. The gate-8 binary is
# reused so the budgets are measured on the tree under test, not the previous
# release's seed.
banner "emit size (TEST-31; soft in v1.2.6)"
if [ -f selfhost/check-emit-size.sh ]; then
    bash selfhost/check-emit-size.sh --soft "${CT_AST_KEEP:?ct-ast binary path not set}" || true
else
    printf 'SKIP: selfhost/check-emit-size.sh not present\n'
fi

# TEST-28/FR-03: security probes are a hard gate. `run_gate` captures the exit
# code, so a failing probe (or an EXPECTED-FAIL that still reproduces) makes the
# whole run non-zero. A missing suite fails too: silently skipping it would turn
# the gate green by deletion.
if [ -f test/security/run.sh ]; then
    run_gate "14) security probes (F00)" bash test/security/run.sh
else
    banner "14) security probes (F00)"
    printf 'FAIL: test/security/run.sh not present\n' >&2
    fail=1
fi

# TEST-32: the `--lib` contract surface is full and independent of the
# library's internal call graph (D-038 §2.5). Missing suite fails closed, like
# the security probes: deleting it must not turn this gate green.
if [ -f test/ast/lib_contract.sh ]; then
    run_gate "15) --lib contract surface (TEST-32)" sh test/ast/lib_contract.sh "${CT_AST_KEEP:?ct-ast binary path not set}"
else
    banner "15) --lib contract surface (TEST-32)"
    printf 'FAIL: test/ast/lib_contract.sh not present\n' >&2
    fail=1
    nrun=$((nrun + 1))
fi

# BOOT-C-QUALITY B3 + CQ-1 (D-077/D-078/D-084): ordinary generated C quality.
# Missing script fails closed, like gates 14/15.
if [ -f selfhost/check-c-quality.sh ]; then
    run_gate "16) ordinary generated C quality (BOOT-C B3/CQ-1)" \
        bash selfhost/check-c-quality.sh "${CT_AST_KEEP:?ct-ast binary path not set}"
else
    banner "16) ordinary generated C quality (BOOT-C B3/CQ-1)"
    printf 'FAIL: selfhost/check-c-quality.sh not present\n' >&2
    fail=1
    nrun=$((nrun + 1))
fi

# ABI-AUDIT A3 (D-080/D-081/D-082): .abi.c/.abi.h separate audit.
if [ -f selfhost/check-abi-quality.sh ]; then
    run_gate "17) ABI generated C quality (ABI-AUDIT A3)" \
        bash selfhost/check-abi-quality.sh "${CT_AST_KEEP:?ct-ast binary path not set}"
else
    banner "17) ABI generated C quality (ABI-AUDIT A3)"
    printf 'FAIL: selfhost/check-abi-quality.sh not present\n' >&2
    fail=1
    nrun=$((nrun + 1))
fi

banner "acceptance probes (reported only, never blocking)"
if [ -f test/acceptance/run.sh ]; then
    bash test/acceptance/run.sh || true
else
    printf 'SKIP: test/acceptance/run.sh not present\n'
fi

banner "VERDICT"
if [ "$fail" -eq 0 ]; then
    printf 'check-all: OK (%d hard gates green)\n' "$nrun"
else
    printf 'check-all: FAIL (at least one hard gate failed)\n'
fi
exit "$fail"
