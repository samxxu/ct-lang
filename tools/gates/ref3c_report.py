#!/usr/bin/env python3
"""ref3c_report.py - REF-3c O7.0 merged free/type/cap report (D-067 B1/B10).

REF-3c batches have three acceptance axes that used to be quoted separately:

  * `free_fn_check`: legacy free functions per unit (the 1,425 number);
  * `type_level_check`: behaviour types, pinned debt, free instances/factories;
  * `type_cap_report`: the real method face and the only-down cap baseline.

One summary keeps a batch report honest: a batch cannot claim "no new free
functions" while a new type-level debt or a cap growth lands unseen.  This
tool only reads the three existing authorities; it does not add a gate.

Modes:
  (default)   print the merged summary
  --check     run the three checks and exit non-zero if any fails
  --json      machine-readable summary (`--check` adds the check exit codes)

Exit: 0 pass, 1 a check failed, 2 usage / environment error.
"""

import argparse
import contextlib
import json
import os
import sys
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, HERE)

import free_fn_check as ffc  # noqa: E402
import type_cap_report as tcr  # noqa: E402
import type_level_check as tlc  # noqa: E402

CATEGORIES = ("pure", "callback", "ffi", "entry", "factory", "test")


def summarize(root):
    free, _labels = ffc.scan_tree(root)
    cats = Counter()
    legacy = 0
    units = set()
    for fn in free:
        units.add(fn["path"])
        if fn["labels"]:
            cats[fn["labels"][0][0]] += 1
        else:
            legacy += 1
    _, free_sha = ffc.load_baseline(ffc.DEFAULT_BASELINE)

    _types, facts = tlc.stats(root, tlc.load_exceptions(tlc.DEFAULT_EXCEPTIONS))
    pinned = sum(1 for f in facts.values()
                 if f["instance"] or f["factory"] or f["methods"] == 0)
    instances = sum(len(f["instance"]) for f in facts.values())
    factories = sum(len(f["factory"]) for f in facts.values())
    _, tl_sha = tlc.load_baseline(tlc.DEFAULT_BASELINE)

    cap_facts = tcr.facts(root)
    cap_base, cap_sha = tcr.load_baseline(tcr.DEFAULT_BASELINE)
    rows = tcr.debt_rows(cap_facts)
    over = sum(1 for _key, f, _fields in rows if f["kind"] != "row")
    rowm = sum(1 for _key, f, _fields in rows if f["kind"] == "row")

    return {
        "root": root,
        "free": {
            "units": len(units),
            "legacy": legacy,
            "tagged": sum(cats.values()),
            "categories": {c: cats.get(c, 0) for c in CATEGORIES},
            "baseline": free_sha,
        },
        "type_level": {
            "behaviour_types": len(facts),
            "pinned": pinned,
            "free_instance": instances,
            "free_factory": factories,
            "baseline": tl_sha,
        },
        "type_cap": {
            "pinned": len(cap_base),
            "over_cap": over,
            "row_with_methods": rowm,
            "baseline": cap_sha,
        },
    }


def run_checks(root):
    print("== free_fn_check ==")
    free_rc = ffc.check(root, ffc.DEFAULT_BASELINE, False)
    print("== type_level_check ==")
    tl_rc = tlc.check(root, tlc.DEFAULT_BASELINE, tlc.DEFAULT_EXCEPTIONS)
    print("== type_cap_report ==")
    cap_rc = tcr.check(root, tcr.DEFAULT_BASELINE)
    return {"free_fn": free_rc, "type_level": tl_rc, "type_cap": cap_rc}


def print_summary(data):
    f = data["free"]
    tl = data["type_level"]
    cap = data["type_cap"]
    cats = " ".join("%s=%d" % (c, f["categories"][c]) for c in CATEGORIES)
    print("ref3c_report: root=%s" % data["root"])
    print("free         units=%d legacy=%d tagged=%d (%s) baseline=%s"
          % (f["units"], f["legacy"], f["tagged"], cats,
             f["baseline"] or "-"))
    print("type-level   behaviour=%d pinned=%d free_instance=%d "
          "free_factory=%d baseline=%s"
          % (tl["behaviour_types"], tl["pinned"], tl["free_instance"],
             tl["free_factory"], tl["baseline"] or "-"))
    print("type-cap     pinned=%d over_cap=%d row_with_methods=%d baseline=%s"
          % (cap["pinned"], cap["over_cap"], cap["row_with_methods"],
             cap["baseline"] or "-"))


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=ROOT)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)
    if not os.path.isdir(os.path.join(a.root, "selfhost", "ct-ast")):
        print("ref3c_report: no selfhost/ct-ast under %s" % a.root,
              file=sys.stderr)
        return 2
    data = summarize(a.root)
    rcs = None
    if a.check:
        if a.json:
            # `--json` owns stdout; the human check lines go to stderr so the
            # document stays parseable (`--json --check` is a supported pair).
            with contextlib.redirect_stdout(sys.stderr):
                rcs = run_checks(a.root)
        else:
            rcs = run_checks(a.root)
        data["checks"] = rcs
    if a.json:
        print(json.dumps(data, indent=2, sort_keys=True))
    else:
        print_summary(data)
        if rcs is not None:
            for name, rc in rcs.items():
                print("check %-10s %s" % (name, "PASS" if rc == 0 else "FAIL"))
            if any(rc != 0 for rc in rcs.values()):
                print("ref3c_report: FAIL", file=sys.stderr)
                return 1
            print("ref3c_report: OK")
    return 1 if rcs and any(rc != 0 for rc in rcs.values()) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
