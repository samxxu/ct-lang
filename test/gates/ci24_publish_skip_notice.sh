#!/usr/bin/env bash
# CI-24: when a tag is outside PUBLISH_TAGS the release workflow skips publish.
# That must be visible in the run summary instead of a silent green run.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
wf="$root/.github/workflows/release.yml"
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL ci24: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; }

if [ ! -f "$wf" ]; then
    bad "the release workflow exists" "$wf"
    echo "ci24: $pass passed, $fail failed"; exit 1
fi

# The notice has to come from a job that runs for every tag (the publish job is
# skipped by its own `if:`), and it has to be a summary line.
if grep -q 'publish: skipped (tag not in PUBLISH_TAGS)' "$wf"; then
    ok "a skipped publish is announced in the run summary"
else
    bad "a skipped publish is announced in the run summary" \
        "no 'publish: skipped (tag not in PUBLISH_TAGS)' line"
fi

if grep -B3 'publish: skipped (tag not in PUBLISH_TAGS)' "$wf" | grep -q 'GITHUB_STEP_SUMMARY'; then
    ok "the notice lands in \$GITHUB_STEP_SUMMARY"
else
    bad "the notice lands in \$GITHUB_STEP_SUMMARY"
fi

# The notice must be on the always-running side: a step inside `build`, not in
# `publish` (which is skipped exactly when this message is needed).
if python3 - "$wf" <<'PY'
import sys, re
text = open(sys.argv[1]).read()
idx = text.find('publish: skipped (tag not in PUBLISH_TAGS)')
if idx < 0:
    sys.exit(1)
publish = text.find('\n  publish:')
build = text.find('\n  build:')
sys.exit(0 if build >= 0 and idx < publish and idx > build else 1)
PY
then
    ok "the notice is emitted from the build job"
else
    bad "the notice is emitted from the build job"
fi

echo "ci24: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
