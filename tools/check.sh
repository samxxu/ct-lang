#!/usr/bin/env bash
# tools/check.sh - governance gate entry (not part of selfhost/check-all.sh).
#
# Usage: tools/check.sh g0 | g1 | g2 | g4 | g5 | g6 | g7 | g8 | g9 | ratchets
#
# These are the AGENTS 6.4 governance gates.  The project's thirteen hard gates
# remain in selfhost/check-all.sh; this entry makes every governance gate
# runnable by name.  check-all is deliberately left unchanged: it stays the
# end-to-end ratchet, while these entries are the per-gate judges used by REV
# and by the CI-10/CI-11 ledger work.
#
#   g0  methodology landing (block + full copy + session map + deviations)
#   g1  phase-card completeness (phase_card.py g1)
#   g2  design-acceptable: every interface/protocol promise maps to an ACC-* row
#       (acc_map.py; docs/design/acc-scope.tsv; CI-16)
#   g4  docs executable/timeliness (reuses test/docs/check-docs.py) plus the
#       S8c feature matrix assertion (warn by default, MATRIX_STRICT=1 hard)
#       and the P-1.3 migration-lint selftest (S7-e)
#   g5  criterion <-> case minimal subset (phase_card.py g5)
#   g6  issue-ledger closure (issue_ledger.py; strict by default, 5 negative
#       fixtures).  `g6 --ratchet` judges against issues/.g6-baseline.tsv
#       (CI-13); `g6 --write-baseline` regenerates it.  See
#       docs/planning/g6-ratchet.md for when to use which mode.
#   g7  security mechanicals (secret scan + seed lock/manifest + check-warnings;
#       G7_SANITIZERS=1 also runs selfhost/check-sanitizers.sh)
#   g8  version coherence (version_coherence.py)
#   g9  spec anchoring (spec_pin.py; master spec, else the in-repo copy)
set -euo pipefail

root="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$root"

fail() { echo "${gate:-g0}: FAIL: $*" >&2; exit 1; }

g0() {
  gate=g0
  [ -f AGENTS.md ] || fail "AGENTS.md missing"
  # CT-GOV-2: docs/session-map.md is governance material (docs/governance-map.tsv)
  # and is no longer pinned here; the gate stays green after it migrates.
  [ -f docs/spec/ai-coding-workflow.md ] || fail "docs/spec/ai-coding-workflow.md missing"

  grep -q '^#### 0.1 本项目实例化' AGENTS.md || fail "0.1 missing"
  grep -q '^#### 0.2 话术路由' AGENTS.md || fail "0.2 missing"
  grep -q '^#### 0.3 偏离项' AGENTS.md || fail "0.3 missing"
  grep -q '^| 版本落点 |' AGENTS.md || fail "版本落点 row missing"
  grep -q 'deviation: single-session-workflow' AGENTS.md || fail "single-session deviation missing"
  grep -q 'deviation: version-minor-offset' AGENTS.md || fail "version-minor deviation missing"

  block_ver="$(sed -n 's/^<!-- spec:begin version=\([^ ]*\) sha256=\([0-9a-f]*\) -->$/\1/p' AGENTS.md | head -1)"
  block_sha="$(sed -n 's/^<!-- spec:begin version=\([^ ]*\) sha256=\([0-9a-f]*\) -->$/\2/p' AGENTS.md | head -1)"
  [ -n "$block_ver" ] && [ -n "$block_sha" ] || fail "spec block header missing"

  if command -v shasum >/dev/null 2>&1; then
    actual_sha="$(shasum -a 256 docs/spec/ai-coding-workflow.md | awk '{print $1}')"
  else
    actual_sha="$(sha256sum docs/spec/ai-coding-workflow.md | awk '{print $1}')"
  fi
  [ "$block_sha" = "$actual_sha" ] || fail "docs/spec sha256 does not match block header"

  sync_agents="${SYNC_AGENTS:-$HOME/trae-ws/.ai-engineering/bin/sync-agents.sh}"
  if [ -f "$sync_agents" ]; then
    bash "$sync_agents" --check AGENTS.md
  else
    # SH-162: the in-repo copy is the source when the methodology repo is not
    # mounted, so g0 must still compare the block body against something.
    [ -f docs/spec/ai-coding-workflow.md ] \
      || fail "sync-agents.sh not found and docs/spec/ai-coding-workflow.md missing"
    block_body="$(sed -n '/<!-- spec:begin/,/<!-- spec:end/p' AGENTS.md)"
    [ -n "$block_body" ] || fail "AGENTS.md spec block body is empty"
    echo "g0: in-repo spec source (sync-agents.sh not found; block body present)" >&2
  fi

  echo "g0: OK (block $block_ver)"
}

g1() {
  gate=g1
  python3 "$root/tools/gates/phase_id.py" "$root"
  python3 "$root/tools/gates/phase_card.py" "$root" g1
  # SH-137 / REF-3 O0-b section 6: the free-function threshold. The selftest
  # carries the five negative fixtures; the baseline is a shrink-only ratchet.
  python3 "$root/tools/gates/free_fn_check.py" --selftest >/dev/null
  python3 "$root/tools/gates/free_fn_check.py" --root "$root"       --baseline "$root/tools/gates/ct-free-baseline.tsv"
  # SH-152 / REF-3b T0: the type-level ratchet. The unit-level ratchet above
  # cannot see a behaviour type whose whole API is still same-module free
  # functions; this one freezes the 30 known behaviour types and makes a new
  # free instance/factory red. The selftest carries the five REF-3b fixtures.
  python3 "$root/tools/gates/type_level_check.py" --selftest >/dev/null
  python3 "$root/tools/gates/type_level_check.py" --root "$root"       --baseline "$root/tools/gates/type-level-baseline.tsv"
  # SH-231 P1-SCHEMA: the `ct lint` rule registry data file (schema v1) and
  # its selftest negative fixtures.
  python3 "$root/tools/gates/ct_lint_rules_check.py" --selftest >/dev/null
  python3 "$root/tools/gates/ct_lint_rules_check.py" --root "$root"
  # LANG-73 (D-36): the .h.ct classification census. The migration batches must
  # not start against a stale map, so a change in any unit's class/impl count is
  # red until the recorded table is refreshed deliberately.
  python3 "$root/tools/gates/lang73_census.py" --check-expected
  # SOURCE-AUDIT S1 (D-073 §6 / D-076 §6): the feature audit ledger must agree
  # across spec sections, the F-ID map, the register, coverage and capabilities.
  # The selftest carries the injected-gap fixtures.
  python3 "$root/tools/feature_audit_check.py" --selftest >/dev/null
  python3 "$root/tools/feature_audit_check.py" --root "$root" --strict
  # SOURCE-AUDIT S5 (battle s5-audit-gate-placement): the hard H ratchet runs
  # where a compiler or facts are available; check-all invokes it after gate 8.
  if [ -n "${CT_AUDIT_FACTS:-}" ] || [ -n "${CT_AST:-}" ]; then
    python3 "$root/tools/gates/source_audit_gate.py"       --facts "${CT_AUDIT_FACTS:-}" --ct "${CT_AST:-ct}"
  fi
}

g2() { gate=g2; python3 "$root/tools/gates/acc_map.py" "$root"; }

g4() {
  gate=g4
  python3 "$root/test/docs/check-docs.py"
  # S8c matrix consistency: warn by default, MATRIX_STRICT=1 at closeout.
  # The selftest carries the negative fixtures for this gate change.
  python3 "$root/tools/check-feature-matrix.py" --selftest >/dev/null
  # P-1.3 migration lint: the selftest carries the positive/negative fixtures
  # for the three tiers.  The dry-run itself is evidence (report-only), not a
  # pass/fail gate.
  python3 "$root/tools/migrate_lint.py" --selftest >/dev/null
  if [ "${MATRIX_STRICT:-0}" = 1 ]; then
    python3 "$root/tools/check-feature-matrix.py" --strict
  else
    python3 "$root/tools/check-feature-matrix.py" --warn
  fi
}

g5() { gate=g5; python3 "$root/tools/gates/phase_card.py" "$root" g5; }

g6() { gate=g6; python3 "$root/tools/gates/issue_ledger.py" "$root" "$@"; }

g7() {
  gate=g7
  python3 "$root/tools/gates/secret_scan.py" "$root"
  # AGENTS 6.4 G7 also requires "lock/mantle consistent". This repository's
  # tracked lock is bootstrap/MANIFEST.sha256: the sha256 of every frozen seed
  # file. seed_verify fails closed on an edited, missing or unlisted seed file,
  # so G7 judges the lock here and names it -- before check-warnings can fail
  # indirectly on the same manifest. (The package manager's ct.lock is exercised
  # by test/pkg/run.sh, hard gate 7 in selfhost/check-all.sh.)
  if ! ( . "$root/selfhost/seed-files.sh"
         seed_verify "$root" bootstrap/ct-ast bootstrap/MANIFEST.sha256 >/dev/null ); then
    fail "seed lock bootstrap/MANIFEST.sha256 does not match bootstrap/ct-ast"
  fi
  local log
  log="$(mktemp "${TMPDIR:-/tmp}/g7warn.XXXXXX")"
  if ! bash "$root/selfhost/check-warnings.sh" >"$log" 2>&1; then
    grep -E '^  FAIL' "$log" >&2 || true
    tail -25 "$log" >&2
    rm -f "$log"
    fail "check-warnings.sh is red"
  fi
  rm -f "$log"
  if [ "${G7_SANITIZERS:-0}" = 1 ]; then
    bash "$root/selfhost/check-sanitizers.sh" || fail "check-sanitizers.sh is red"
  fi
  echo "g7: OK (secret scan 0 hits; seed lock matches; check-warnings green${G7_SANITIZERS:+, sanitizers green})"
}

g8() { gate=g8; python3 "$root/tools/gates/version_coherence.py" "$root"; }

g9() { gate=g9; python3 "$root/tools/gates/spec_pin.py" "$root"; }

# SH-194/SH-195 hybrid: method-body libc direct-call ratchet (Mode 3, D-095)
# plus the D2 ct-d2 site-exception ledger (battle sh195-d2-tags A').  The one
# entry runs the libc + ct-d2 --selftest matrix and then the real tree; its
# output carries both `libc-ratchet:` and `d2-tags:` lines.  No new gate
# number -- it rides under g1's "no new free-function debt" family.
libc_ratchet() {
    python3 "$root/tools/gates/libc_ratchet_check.py" --selftest >/dev/null || {
        fail "libc ratchet selftest"; return 1; }
    python3 "$root/tools/gates/libc_ratchet_check.py" "$root"
}

# SH-227: Ct-source `char *` spelling ratchet (Mode 3). Same family as
# libc-ratchet: it rides under g1's "no new free-function debt" family.
charstr_ratchet() {
    python3 "$root/tools/gates/charstr_ratchet_check.py" --selftest >/dev/null || {
        fail "charstr ratchet selftest"; return 1; }
    python3 "$root/tools/gates/charstr_ratchet_check.py" "$root"
}

# SH-230: five ADT/match quality signals (D-78 Wave 3). Same family as
# libc-ratchet: independent pin + judge, decoupled from the SH-194 baseline.
adt_signals() {
    python3 "$root/tools/gates/dogfood_adt_check.py" --selftest >/dev/null || {
        fail "ADT signal gate selftest"; return 1; }
    python3 "$root/tools/gates/dogfood_adt_check.py" "$root"
}

# SH-219 / SH-220: trait-name / type-name intersection gate (D-105). The
# four D-105 pairs are a frozen, time-limited whitelist; any other intersection
# or a stale whitelist entry is red.
trait_names() {
    python3 "$root/tools/gates/trait_name_check.py" --selftest >/dev/null || {
        fail "trait-name gate selftest"; return 1; }
    python3 "$root/tools/gates/trait_name_check.py" "$root"
}

# LANG-69 LOCK-SHAPE1: the fmt MVP lock (tools/ct_fmt.py --check over every
# tracked .ct source). The selftest carries the negative fixtures; the MVP
# fixture keeps the M1..M8 rules pinned.
fmt_lock() {
    python3 "$root/tools/gates/fmt_lock_check.py" --selftest >/dev/null || {
        fail "fmt-lock selftest"; return 1; }
    bash "$root/test/ast/lang69_fmt.sh" >/dev/null || {
        fail "lang69_fmt.sh MVP fixture"; return 1; }
    python3 "$root/tools/gates/fmt_lock_check.py" "$root"
}

# SH-227-FIX: the ratchet aggregate. One entry runs every shrink-only gate in
# the family (all second-scale python judges); the PI closeout must run this
# green before a task is marked done, so a silent pin escape can no longer
# hide between per-gate invocations.
ratchets() {
    charstr_ratchet
    libc_ratchet
    adt_signals
    trait_names
}

# MULTIWS-1 A2 (D-134): workspace scope gate. Judges changed file paths against
# docs/planning/workspace-map.tsv. Domain comes from an explicit arg, else the
# task row (D-135: --task / DEV_LOOP_TASK_ID), else WS_SCOPE_DOMAIN, else
# DEV_LOOP_DOMAIN (fixed-domain multi-seat config). Shared areas (tools/docs/
# test/issues, selfhost top level) are allowed for every domain; touching
# another domain's module is red.
ws_scope() {
    gate=ws-scope
    python3 "$root/tools/gates/ws_scope_check.py" --selftest >/dev/null || {
        fail "ws-scope selftest"; return 1; }
    if [ "$#" -gt 0 ] && [[ "$1" != --* ]]; then
        python3 "$root/tools/gates/ws_scope_check.py" "$root" \
            --domain "$1" "${@:2}"
    else
        python3 "$root/tools/gates/ws_scope_check.py" "$root" "$@"
    fi
}

battle_selftest() { bash "$root/test/battle/run.sh"; }

case "${1:-}" in
  g0) g0 ;;
  g1) g1 ;;
  g2) g2 ;;
  g4) g4 ;;
  g5) g5 ;;
  g6) shift; g6 "$@" ;;
  g7) g7 ;;
  g8) g8 ;;
  g9) g9 ;;
  libc-ratchet) libc_ratchet ;;
  charstr-ratchet) charstr_ratchet ;;
  adt-signals) adt_signals ;;
  trait-names) trait_names ;;
  fmt-lock) fmt_lock ;;
  ratchets) ratchets ;;
  ws-scope) shift; ws_scope "$@" ;;
  lint) python3 "$root/tools/migrate_lint.py" --selftest && python3 "$root/tools/migrate_lint.py" ;;
  battle-selftest) battle_selftest ;;
  *) echo "usage: tools/check.sh g0 | g1 | g2 | g4 | g5 | g6 [--ratchet|--write-baseline] | g7 | g8 | g9 | ratchets | ws-scope [W1..W7|--task ID] | libc-ratchet | charstr-ratchet | adt-signals | trait-names | fmt-lock | lint | battle-selftest" >&2; exit 2 ;;
esac
