#!/usr/bin/env python3
"""check_ref3c_report.py - REF-3c O7.0 merged free/type report fixture.

O7.0 asks for one summary over the three acceptance axes so a batch report
cannot quote the free-function number without the type-level and cap numbers
(or vice versa).  The judgement lives in `tools/gates/ref3c_report.py`; this
fixture is the REF-1 entry point.

Required facts in `--json`:
  * free: units / legacy / tagged / per-category counts / baseline sha;
  * type_level: behaviour types / pinned types / free instance / free factory;
  * type_cap: pinned types / over-cap behaviour / row-with-methods / baseline.

`--check` must run the three existing checks and exit 0 on the current tree.

Exit: 0 green, 1 the report is missing or inconsistent, 2 usage.
"""

import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOL = os.path.join(ROOT, "tools", "gates", "ref3c_report.py")


def run(*extra):
    return subprocess.run(
        [sys.executable, TOOL, "--root", ROOT] + list(extra),
        capture_output=True, text=True)


def main():
    if not os.path.exists(TOOL):
        print("check_ref3c_report: FAIL: %s is missing" % TOOL)
        return 1
    proc = run("--json")
    if proc.returncode != 0:
        print("check_ref3c_report: FAIL: --json exited %d: %s"
              % (proc.returncode, (proc.stdout + proc.stderr).strip()[:400]))
        return 1
    try:
        data = json.loads(proc.stdout)
    except ValueError as exc:
        print("check_ref3c_report: FAIL: --json is not JSON (%s)" % exc)
        return 1
    problems = []
    free = data.get("free") or {}
    for key in ("units", "legacy", "tagged", "categories", "baseline"):
        if key not in free:
            problems.append("free.%s missing" % key)
    # O7.0 pinned 1425 because it moved no unit.  O7.1+ may only shrink it:
    # the live number must equal the sum of the baseline TSV rows.
    baseline = os.path.join(ROOT, "tools", "gates", "ct-free-baseline.tsv")
    pinned = 0
    with open(baseline, encoding="utf-8") as fh:
        for line in fh:
            if line.startswith("#") or not line.strip():
                continue
            pinned += int(line.rstrip("\n").split("\t")[1])
    if free.get("legacy") != pinned:
        problems.append("free.legacy is %r, baseline rows sum to %d"
                        % (free.get("legacy"), pinned))
    if pinned > 1425:
        problems.append("free baseline grew to %d (O7.0 pin 1425)" % pinned)
    cats = free.get("categories") or {}
    for cat in ("pure", "callback", "ffi", "entry", "factory", "test"):
        if cat not in cats:
            problems.append("free.categories.%s missing" % cat)
    tl = data.get("type_level") or {}
    for key in ("behaviour_types", "pinned", "free_instance", "free_factory"):
        if key not in tl:
            problems.append("type_level.%s missing" % key)
    if tl.get("free_instance") or tl.get("free_factory"):
        problems.append("type_level still has free instance/factory debt")
    cap = data.get("type_cap") or {}
    for key in ("pinned", "over_cap", "row_with_methods", "baseline"):
        if key not in cap:
            problems.append("type_cap.%s missing" % key)
    if not cap.get("pinned"):
        problems.append("type_cap.pinned is empty")

    chk = run("--check")
    if chk.returncode != 0:
        problems.append("--check exited %d: %s"
                        % (chk.returncode,
                           (chk.stdout + chk.stderr).strip()[:400]))
    # `--json --check` must stay machine-readable: the human check output
    # belongs on stderr, not in the JSON document.
    jc = run("--json", "--check")
    try:
        json.loads(jc.stdout)
    except ValueError:
        problems.append("--json --check does not emit pure JSON")
    if problems:
        for p in problems:
            print("check_ref3c_report: FAIL: %s" % p)
        return 1
    print("check_ref3c_report: ok (free=%d legacy, type-level=%d types, "
          "type-cap=%d pinned)"
          % (free["legacy"], tl["behaviour_types"], cap["pinned"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
