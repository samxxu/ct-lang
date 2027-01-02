#!/usr/bin/env bash
# ct_gov2_decoupling.sh - CT-GOV-2: governance externalisation decoupling.
#
# Pins the mechanisms that let CT-GOV-3 move governance material out of the
# language repo without breaking any gate:
#   1. docs/governance-map.tsv is the single pointer table (path -> URL);
#   2. check-docs.py resolves governance paths through that table instead of
#      hardcoded per-file exemptions / existence pins;
#   3. seedpaths.sh no longer hardcodes the j6-evidence execution allowlist;
#   4. type_cap_report.py takes its decisions directory from --decisions-dir
#      or CT_DECISIONS_DIR;
#   5. g0 no longer pins docs/session-map.md;
#   6. the decision-reading fixtures accept CT_DECISIONS_DIR + governance map.
#
# Usage: bash test/gates/ct_gov2_decoupling.sh
# Exit: 0 pass, 1 fail.
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
bad() { fail=$((fail + 1)); echo "FAIL ct_gov2: $1" >&2; }
ok()  { echo "ok   $1"; }

MAP="docs/governance-map.tsv"

# 1) the governance pointer table exists and is well formed
if [ -f "$MAP" ]; then
    ok "governance-map.tsv exists"
else
    bad "$MAP missing"
fi

python3 - "$MAP" <<'PY'
import sys
path = sys.argv[1]
rows = 0
for lineno, raw in enumerate(open(path, encoding="utf-8"), 1):
    line = raw.rstrip("\n")
    if not line.strip() or line.startswith("#"):
        continue
    parts = line.split("\t")
    if len(parts) < 3:
        print(f"bad row {lineno}: expected 3 TAB columns: {line!r}")
        sys.exit(1)
    local, url, state = parts[0], parts[1], parts[2]
    if not url.startswith("https://github.com/samxxu/ct-governance/"):
        print(f"bad row {lineno}: url is not in ct-governance: {url!r}")
        sys.exit(1)
    if state not in ("planned", "migrated"):
        print(f"bad row {lineno}: state must be planned|migrated: {state!r}")
        sys.exit(1)
    rows += 1
if rows < 1:
    print("governance-map.tsv has no rows")
    sys.exit(1)
PY
if [ $? -eq 0 ]; then ok "governance-map.tsv rows are well formed"; else bad "governance-map.tsv malformed"; fi

# 2) check-docs.py consumes the map: a missing j6 ledger mapped to governance
#    is a pointer, not a red; an unmapped missing ledger stays red; a
#    governance path is inactive prose.
python3 - "$root" <<'PY'
import importlib.util
import os
import shutil
import sys
import tempfile

root = sys.argv[1]
spec = importlib.util.spec_from_file_location(
    "check_docs", os.path.join(root, "test", "docs", "check-docs.py")
)
cd = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cd)

base = cd.ROOT
work = tempfile.mkdtemp(prefix="ctgov2-cd.")
try:
    os.makedirs(os.path.join(work, "docs"))
    shutil.copy(os.path.join(root, "docs", "governance-map.tsv"),
                os.path.join(work, "docs", "governance-map.tsv"))
    cd.ROOT = work
    errors = []
    cd.check_j6_ledger(errors)
    if errors:
        print("mapped j6 ledger still red: %s" % errors[0])
        sys.exit(1)
    if cd.ct_is_active("docs/decisions/D-001.md"):
        print("governance decisions path is still active prose")
        sys.exit(1)
    os.remove(os.path.join(work, "docs", "governance-map.tsv"))
    errors = []
    cd.check_j6_ledger(errors)
    if not errors:
        print("unmapped missing j6 ledger stayed green")
        sys.exit(1)
finally:
    cd.ROOT = base
    shutil.rmtree(work, ignore_errors=True)
PY
if [ $? -eq 0 ]; then ok "check-docs resolves governance paths via the map"; else bad "check-docs map mechanism red"; fi

# 3) seedpaths.sh retired the hardcoded j6-evidence execution allowlist
if grep -q 'j6-evidence/p7' test/ast/seedpaths.sh; then
    bad "seedpaths.sh still hardcodes the j6-evidence allowlist"
else
    ok "seedpaths.sh has no j6-evidence allowlist"
fi
if sh test/ast/seedpaths.sh >/tmp/ctgov2-seedpaths.out 2>&1; then
    ok "seedpaths.sh green"
else
    bad "seedpaths.sh red: $(tail -1 /tmp/ctgov2-seedpaths.out)"
fi

# 4) type_cap_report decision directory is configurable (flag and env)
tmpdec="$(mktemp -d "${TMPDIR:-/tmp}/ctgov2-dec.XXXXXX")"
trap 'rm -rf "$tmpdec"' EXIT
printf '%s\n' \
    '- module: demo' \
    '- type: Pinned' \
    '- kind_before: host' \
    '- kind_after: row' >"$tmpdec/D-9999.md"
out=$(python3 tools/type_cap_report.py --amend --decision D-9999 \
    --decisions-dir "$tmpdec" 2>&1)
case "$out" in
    *signer*) ok "--decisions-dir is honoured" ;;
    *) bad "--decisions-dir ignored: $(printf '%s' "$out" | head -1)" ;;
esac
out=$(CT_DECISIONS_DIR="$tmpdec" python3 tools/type_cap_report.py \
    --amend --decision D-9999 2>&1)
case "$out" in
    *signer*) ok "CT_DECISIONS_DIR is honoured" ;;
    *) bad "CT_DECISIONS_DIR ignored: $(printf '%s' "$out" | head -1)" ;;
esac

# 5) g0 no longer pins docs/session-map.md
g0work="$(mktemp -d "${TMPDIR:-/tmp}/ctgov2-g0.XXXXXX")"
trap 'rm -rf "$tmpdec" "$g0work"' EXIT
mkdir -p "$g0work/docs/spec" "$g0work/tools"
cp AGENTS.md "$g0work/AGENTS.md"
cp docs/spec/ai-coding-workflow.md "$g0work/docs/spec/"
cp tools/check.sh "$g0work/tools/"
if ( cd "$g0work" && SYNC_AGENTS=/nonexistent bash tools/check.sh g0 ) \
    >/tmp/ctgov2-g0.out 2>&1; then
    ok "g0 passes without docs/session-map.md"
else
    bad "g0 still pins session-map: $(tail -1 /tmp/ctgov2-g0.out)"
fi

# 6) the decision-reading fixtures are configurable / map-aware
for f in test/gates/sh180_amend_decision.sh test/ast/p77_docs.sh \
         test/ast/p81_box.sh; do
    if grep -q 'CT_DECISIONS_DIR' "$f"; then
        ok "$f reads CT_DECISIONS_DIR"
    else
        bad "$f does not read CT_DECISIONS_DIR"
    fi
done
for f in test/ref1/check_ref2_w9.py test/ref1/check_ref2_w12.py; do
    if grep -q 'CT_DECISIONS_DIR' "$f" && grep -q 'governance-map' "$f"; then
        ok "$f reads CT_DECISIONS_DIR + governance-map"
    else
        bad "$f is not decision-dir configurable / map aware"
    fi
done

echo
if [ "$fail" -eq 0 ]; then
    echo "ct_gov2_decoupling: OK"
else
    echo "ct_gov2_decoupling: FAIL ($fail failure(s))"
fi
[ "$fail" -eq 0 ]
