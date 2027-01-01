#!/usr/bin/env python3
"""SH-230: ADT/match quality signals (D-78 Wave 3), their own ratchet.

`tools/dogfood_metrics.py --print` carries five ADT/match signals next to the
SH-126 S11 libc ratchet. This gate pins them in their own file so the two
stories never share a baseline:

  down-only (C-style):  synthetic_match_cast, tag_elseif_chains,
                        tag_define_copies
  up-only (the ADT):    payload_adt_enums, payload_match_arms

Calibers (see the remark lines of --print):
  * synthetic_match_cast: `match ((Enum){ .tag = ... })`;
  * tag_elseif_chains: `if/else if` chains with >= 3 branches whose
    conditions mention tag/kind/op/aux as a substring (the D-78 caliber);
  * tag_define_copies: per-file `#define N_*/LE_*/LS_*/TK_*/TS_*/B_*` copies
    beyond the first definition of the name (comments/literals stripped);
  * payload_adt_enums: enum declarations with >= 1 payload variant field;
  * payload_match_arms: match arms binding >= 1 payload field.

Usage:
  dogfood_adt_check.py <repo-root>                  ratchet check against the pin
  dogfood_adt_check.py <repo-root> --report         current counts vs the pin
  dogfood_adt_check.py <repo-root> --write-baseline rewrite the pin
  dogfood_adt_check.py --selftest                   the positive/negative fixtures

`--write-baseline` refuses to make a down-only signal rise or an up-only
signal fall, so it can re-pin improvements and onboarding but not launder a
regression.

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from dogfood_metrics import (  # noqa: E402
    ADT_SIGNALS,
    adt_totals,
    scan_adt,
)

BASELINE = os.path.join("tools", "gates", "dogfood-adt-baseline.json")


def load_baseline(root):
    path = os.path.join(root, BASELINE)
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    return {k: int(v) for k, v in data.items() if not k.startswith("_")}


def write_baseline(root, pin):
    path = os.path.join(root, BASELINE)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(pin, fh, indent=2, sort_keys=True)
        fh.write("\n")
    return path


def compare(cur, pin):
    errs = []
    for name, direction in ADT_SIGNALS:
        want = pin.get(name)
        if want is None:
            errs.append("%s: no pinned baseline" % name)
            continue
        have = cur.get(name, 0)
        if direction == "down" and have > want:
            errs.append("%s: %d > pinned %d (only-down)" % (name, have, want))
        if direction == "up" and have < want:
            errs.append("%s: %d < pinned %d (only-up)" % (name, have, want))
    return errs


def check(root, report=False):
    cur = adt_totals(scan_adt(root))
    try:
        pin = load_baseline(root)
    except (OSError, ValueError):
        print("dogfood-adt: FAIL (%s is missing or unreadable; run"
              " --write-baseline)" % BASELINE, file=sys.stderr)
        return 1
    errs = compare(cur, pin)
    if report:
        for name, direction in ADT_SIGNALS:
            print("%-22s %8d  pin %8s  (%s)"
                  % (name, cur[name], pin.get(name, "-"), direction))
    if errs:
        for e in errs:
            print("dogfood-adt: FAIL: %s" % e, file=sys.stderr)
        return 1
    print("dogfood-adt: OK (%s) [match-wildcard-over-kind report: wildcard_kind=%d]"
          % (" ".join("%s=%d" % (n, cur[n]) for n, _ in ADT_SIGNALS),
             cur.get("wildcard_kind", 0)))
    return 0


def write(root):
    """Re-pin the tree; refusing a down rise / up fall against the old pin."""
    cur = adt_totals(scan_adt(root))
    try:
        pin = load_baseline(root)
    except (OSError, ValueError):
        pin = {}
    worsened = []
    for name, direction in ADT_SIGNALS:
        want = pin.get(name)
        if want is None:
            continue
        if direction == "down" and cur[name] > want:
            worsened.append("%s %d > pinned %d" % (name, cur[name], want))
        if direction == "up" and cur[name] < want:
            worsened.append("%s %d < pinned %d" % (name, cur[name], want))
    if worsened:
        for w in worsened:
            print("dogfood-adt: refusing to pin a regression: %s" % w,
                  file=sys.stderr)
        return 1
    path = write_baseline(root, cur)
    print("dogfood-adt: wrote %s (%s)"
          % (path, " ".join("%s=%d" % (n, cur[n]) for n, _ in ADT_SIGNALS)))
    return 0


FIXTURE = {
    "selfhost/ct-ast/demo/Shape.h.ct": (
        "/* enum Commented { Fake(int a) } does not count */\n"
        "pub enum Shape {\n"
        "    Unit(),\n"
        "    WithPayload(Shape *ptr),\n"
        "}\n"
        "pub enum UnitOnly {\n"
        "    A(),\n"
        "    B(),\n"
        "}\n"
        "pub int go(Shape *s)\n"
        "{\n"
        "    const char *doc = \"match ((Shape){ .tag = 1 })\";\n"
        "    match (s) {\n"
        "        Shape.WithPayload(p) => { return p->tag; }\n"
        "        Shape.Unit() => { return 0; }\n"
        "    }\n"
        "    match ((Shape){ .tag = 1 }) {\n"
        "        Shape.Unit() => { return 2; }\n"
        "    }\n"
        "    if (s->tag == 1) {\n"
        "        return 1;\n"
        "    } else if (s->tag == 2) {\n"
        "        return 2;\n"
        "    } else if (s->tag == 3) {\n"
        "        return 3;\n"
        "    } else if (s->tag == 4) {\n"
        "        return 4;\n"
        "    }\n"
        "    if (s->aux == 1) { return 1; } else if (s->aux == 2) { return 2; }\n"
        "    return 0;\n"
        "}\n"
        "#define B_FIXTURE 1\n"
    ),
    "selfhost/ct-ast/demo/Other.h.ct": (
        "#define B_FIXTURE 1\n"
        "#define N_DUP 2\n"
    ),
    "selfhost/ct-ast/demo/Copy.h.ct": (
        "#define N_DUP 2\n"
    ),
}


def selftest():
    work = tempfile.mkdtemp(prefix="dogfoodadt.")
    try:
        tree = os.path.join(work, "selfhost", "ct-ast", "demo")
        os.makedirs(tree)

        def write_fixture(extra=None):
            for rel, text in FIXTURE.items():
                path = os.path.join(work, rel)
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w", encoding="utf-8") as fh:
                    fh.write(text + (extra or {}).get(rel, ""))

        write_fixture()

        def run(*extra):
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), work] + list(extra),
                capture_output=True, text=True)

        bad = 0

        def expect(name, proc, want_rc, needle=None):
            nonlocal bad
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or (needle and needle not in text):
                print("dogfood_adt_check selftest: FAIL: %s (rc=%d, want %d)\n%s"
                      % (name, proc.returncode, want_rc, text))
                bad += 1

        # Precision: fixture counts are exactly the documented calibers.
        cur = adt_totals(scan_adt(work))
        want = {"synthetic_match_cast": 1, "tag_elseif_chains": 1,
                "tag_define_copies": 2, "payload_adt_enums": 1,
                "payload_match_arms": 1, "wildcard_kind": 0}
        if cur != want:
            print("dogfood_adt_check selftest: FAIL: fixture counts %s != %s"
                  % (cur, want))
            bad += 1

        expect("baseline write", run("--write-baseline"), 0, "wrote")
        expect("green at baseline", run(), 0, "OK")

        # Down-only signals: each planted regression is red.
        write_fixture({"selfhost/ct-ast/demo/Other.h.ct":
                       "pub int extra(int k) { match ((Shape){ .tag = k })"
                       " { Shape.Unit() => { return 1; } } return 0; }\n"})
        expect("new synthetic cast red", run(), 1, "synthetic_match_cast")
        write_fixture({"selfhost/ct-ast/demo/Other.h.ct":
                       "pub int extra(int k) { if (k->tag == 1) { return 1; }"
                       " else if (k->tag == 2) { return 2; }"
                       " else if (k->tag == 3) { return 3; } return 0; }\n"})
        expect("new else-if chain red", run(), 1, "tag_elseif_chains")
        write_fixture({"selfhost/ct-ast/demo/Other.h.ct":
                       "#define B_FIXTURE 1\n#define N_DUP 2\n"
                       "#define TK_EXTRA 3\n"})
        write_fixture({"selfhost/ct-ast/demo/Other.h.ct":
                       "#define B_FIXTURE 1\n#define N_DUP 2\n"
                       "#define TK_EXTRA 3\n",
                       "selfhost/ct-ast/demo/Copy.h.ct":
                       "#define N_DUP 2\n#define TK_EXTRA 3\n"})
        expect("new duplicate define red", run(), 1, "tag_define_copies")

        # Up-only signals: removing payload is red.
        with open(os.path.join(work, "selfhost/ct-ast/demo/Shape.h.ct"),
                  "w", encoding="utf-8") as fh:
            fh.write("pub enum Shape { Unit(), }\n"
                     "pub enum UnitOnly { A(), B(), }\n"
                     "pub int go(Shape *s) { return s->tag; }\n")
        expect("dropped payload enum red", run(), 1, "payload_adt_enums")

        # Restore, then only drop the payload arm.
        write_fixture()
        with open(os.path.join(work, "selfhost/ct-ast/demo/Shape.h.ct"),
                  "w", encoding="utf-8") as fh:
            fh.write(FIXTURE["selfhost/ct-ast/demo/Shape.h.ct"].replace(
                "        Shape.WithPayload(p) => { return p->tag; }\n", ""))
        expect("dropped payload arm red", run(), 1, "payload_match_arms")

        # --write-baseline refuses to launder a regression; improvements re-pin.
        expect("write refuses to raise", run("--write-baseline"), 1,
               "refusing to pin")
        write_fixture()
        with open(os.path.join(work, "selfhost/ct-ast/demo/Shape.h.ct"),
                  "w", encoding="utf-8") as fh:
            fh.write(FIXTURE["selfhost/ct-ast/demo/Shape.h.ct"].replace(
                "#define B_FIXTURE 1\n", ""))
        expect("improvement re-pins", run("--write-baseline"), 0, "wrote")
        # That improvement lowers the pin, so the old duplicated fixture is now
        # an actual rise again: the ratchet still bites after a re-pin.
        write_fixture()
        expect("rise after re-pin red", run(), 1, "tag_define_copies")

        if bad:
            print("dogfood_adt_check: FAIL (%d selftest case(s))" % bad,
                  file=sys.stderr)
            return 1
        print("dogfood_adt_check: selftest OK (5 down/up negatives red,"
              " clean fixture green)")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("root", nargs="?", default=".")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if args.write_baseline:
        return write(args.root)
    return check(args.root, args.report)


if __name__ == "__main__":
    sys.exit(main())
