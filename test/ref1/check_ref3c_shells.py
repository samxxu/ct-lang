#!/usr/bin/env python3
"""check_ref3c_shells.py - REF-3c O7.0 companion shell registry fixture.

O7.0 registers the shape of the B2/B4 companions without moving a body:
`tools/ref3c-companion-shells.tsv` (14 hosts / 121 methods) is checked against
the tree by `tools/ref3c_shells.py`, and `--emit` prints the Ct skeleton the
O7.1/O7.5 unit commit will land.

This fixture asserts the D-067 counts and that the registry still points at
real free functions, so a rename in the tree cannot leave a stale shell.

Exit: 0 green, 1 the registry/tool is missing or stale, 2 usage.
"""

import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOL = os.path.join(ROOT, "tools", "ref3c_shells.py")
TABLE = os.path.join(ROOT, "tools", "ref3c-companion-shells.tsv")


def run(*extra):
    return subprocess.run(
        [sys.executable, TOOL, "--root", ROOT] + list(extra),
        capture_output=True, text=True)


def main():
    problems = []
    if not os.path.exists(TOOL):
        problems.append("%s is missing" % TOOL)
    if not os.path.exists(TABLE):
        problems.append("%s is missing" % TABLE)
    if problems:
        for p in problems:
            print("check_ref3c_shells: FAIL: %s" % p)
        return 1
    chk = run("--check")
    if chk.returncode != 0:
        problems.append("--check exited %d: %s"
                        % (chk.returncode,
                           (chk.stdout + chk.stderr).strip()[:400]))
    js = run("--json")
    if js.returncode == 0:
        data = json.loads(js.stdout)
        if data.get("methods") != 121:
            problems.append("methods is %r, D-067 says 121"
                            % (data.get("methods"),))
        batches = data.get("batches") or {}
        if batches.get("O7.1") != 48 or batches.get("O7.5") != 73:
            problems.append("batches %r, expected O7.1 48 / O7.5 73"
                            % (batches,))
        if len(data.get("hosts") or {}) != 14:
            problems.append("hosts %r, expected 14"
                            % (len(data.get("hosts") or {}),))
    else:
        problems.append("--json exited %d" % js.returncode)
    # O7.1 landed: the ParseSupport companions are source methods and
    # `--emit` must not print a second declaration for them.
    landed = run("--emit", "--unit", "grammar/ParseSupport.h.ct")
    if landed.returncode != 0:
        problems.append("--emit (landed) exited %d" % landed.returncode)
    for needle in ("pub struct ct_PsOwnNs", "ps_mem_own_decl", "MISSING"):
        if needle in landed.stdout:
            problems.append("--emit (landed) still prints %r" % needle)
    # O7.5 landed too: every registered host is a source method now, so
    # `--emit` has nothing left to skeleton for the Emitter unit.
    em = run("--emit", "--unit", "emit/Emitter.h.ct")
    if em.returncode != 0:
        problems.append("--emit (O7.5) exited %d" % em.returncode)
    else:
        for needle in ("pub struct ct_EmitBind", "pub static void bind",
                       "ct_emit_bind"):
            if needle in em.stdout:
                problems.append("--emit (O7.5) still prints %r" % needle)
    # `--json --check` must stay machine-readable: the human check output
    # belongs on stderr, not in the JSON document.
    jc = run("--json", "--check")
    try:
        json.loads(jc.stdout)
    except ValueError:
        problems.append("--json --check does not emit pure JSON")
    if problems:
        for p in problems:
            print("check_ref3c_shells: FAIL: %s" % p)
        return 1
    print("check_ref3c_shells: ok (14 hosts, 121 methods: O7.1 48 / O7.5 73)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
