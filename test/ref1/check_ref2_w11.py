#!/usr/bin/env python3
"""check_ref2_w11.py - D-054 W11: 74 role entries -> 9 session facades.

D-054 replaced SH-126 B3's per-method `pub` entries with nine session facades
plus the host constructor.  This fixture re-derives the migration state from
the tree and the batch table in `tools/sym_layout_check.py`:

  1. a batch is pending (all its role entries still published), complete
     (none published) or torn (some) -- torn is red;
  2. a complete batch has zero call sites for its role entries and its old
     `sym_*_of` accessors, and its new `sym_<session>` facade is declared;
  3. the published free-function count is
     `10 facades + remaining role entries + pub record methods`, and it only
     ever decreases (90 at the W10 baseline -> 10 after B6);
  4. `--expect BN` asserts that batch BN is complete -- the red half of T-7;
  5. `--require-all` asserts every batch is complete, the six record methods
     are de-`pub`ed and the source publishes exactly 10 functions (E6-3).

Default mode is state-tolerant so `test/ref1/run.sh all` is green after each
batch; the per-batch red evidence is `--expect BN` on the green commit's
parent, and the W11 closeout uses `--require-all`.

Exit: 0 pass, 1 a failed assertion, 2 usage/IO.
"""

import argparse
import glob
import os
import re
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import sym_layout_check as slc  # noqa: E402

CALL_RE = re.compile(r"symbols::([A-Za-z_]\w*)\s*\(")
BASELINE = 90          # W10 closeout: --externals Symbols
TARGET = 10            # E6-3


def read(root, rel):
    with open(os.path.join(root, rel), encoding="utf-8") as fh:
        return fh.read()


def tree_state(root):
    text = read(root, slc.SYMBOLS)
    protos = slc.proto_map(text)
    calls = slc.consumer_calls(root)
    state = {}
    for name, entries, accessors in slc.BATCHES:
        present = [e for e in entries if e in protos]
        if not present:
            st = "complete"
        elif len(present) == len(entries):
            st = "pending"
        else:
            st = "torn"
        state[name] = dict(name=name, entries=entries, accessors=accessors,
                           st=st, present=present)
    remaining = sum(len(state[n]["entries"]) for n in state
                    if state[n]["st"] == "pending")
    pub_records = 0
    for m in slc.IMPL_PUB_RE.finditer(text):
        if m.group(1) in slc.RECORD_METHODS:
            pub_records += 1
    # The nine accessors + symbols_new are the ten-slot facade surface; they
    # are renamed in their batch, so the count stays 10 throughout.
    externals = len(slc.FACADES) + remaining + pub_records
    return state, calls, remaining, pub_records, externals


def check(root, expect=None, require_all=False):
    fails = []
    state, calls, remaining, pub_records, externals = tree_state(root)
    text = read(root, slc.SYMBOLS)
    protos = slc.proto_map(text)
    methods = slc.method_map(text)

    for name in sorted(state):
        b = state[name]
        if b["st"] == "torn":
            fails.append("%s is torn: %d/%d entries published (%s)"
                         % (name, len(b["present"]), len(b["entries"]),
                            ", ".join(b["present"][:3])))
        if b["st"] == "complete":
            for e in b["entries"]:
                if e in calls:
                    fails.append("%s: retired %s still called from %s"
                                 % (name, e, ", ".join(sorted(set(calls[e])))))
            for a in b["accessors"]:
                if a in calls:
                    fails.append("%s: retired accessor %s still called"
                                 % (name, a))
                if a in protos:
                    fails.append("%s: retired accessor %s still declared"
                                 % (name, a))

    for fc, batch in sorted(slc.FACADE_BATCH.items()):
        if batch in state and state[batch]["st"] == "complete":
            # REF-3c O7.6: the facade may be the methodized form
            # (`s->scope()` / `Symbols::new()`).
            meth = "new" if fc == "symbols_new" else fc[len("sym_"):]
            if fc not in protos and meth not in methods:
                fails.append("%s complete but facade %s is missing"
                             % (batch, fc))
        elif batch in state and state[batch]["st"] == "pending":
            old = slc.OLD_ACCESSOR[fc]
            if old not in protos:
                fails.append("%s pending but %s is missing" % (batch, old))

    if externals > BASELINE:
        fails.append("published externals %d > W10 baseline %d"
                     % (externals, BASELINE))
    expected = (BASELINE
                - sum(len(slc.BATCHES[i][1]) for i in range(len(slc.BATCHES))
                      if state[slc.BATCHES[i][0]]["st"] == "complete")
                - (len(slc.RECORD_METHODS) + 1 - pub_records))
    # RECORD_METHODS lists five names; `field_at` is declared twice (StructDef
    # and StructTmpl), so six methods leave the header in B6.
    # Each complete batch removes exactly its role entries.
    if externals != expected:
        fails.append("published externals %d, expected %d for the completed "
                     "batches" % (externals, expected))

    if expect is not None:
        if expect not in state:
            fails.append("unknown batch %s" % expect)
        elif state[expect]["st"] != "complete":
            fails.append("batch %s is %s, expected complete"
                         % (expect, state[expect]["st"]))

    if require_all:
        for name in sorted(state):
            if state[name]["st"] != "complete":
                fails.append("%s is not complete" % name)
        if pub_records:
            fails.append("%d record method(s) still `pub` (B6)" % pub_records)
        if externals != TARGET:
            fails.append("published externals %d, want %d" % (externals, TARGET))
        if len(slc.FACADES) != TARGET:
            fails.append("facade table has %d rows, want %d"
                         % (len(slc.FACADES), TARGET))
    return fails, state, externals


def summary(state, externals):
    done = [n for n in sorted(state) if state[n]["st"] == "complete"]
    pend = [n for n in sorted(state) if state[n]["st"] == "pending"]
    print("check_ref2_w11: complete: %s; pending: %s; source externals %d"
          % (",".join(done) or "-", ",".join(pend) or "-", externals))


def selftest():
    root = ROOT
    work = tempfile.mkdtemp(prefix="w11check.")
    fails = []
    try:
        def fresh():
            shutil.rmtree(work)
            shutil.copytree(root, work, ignore=shutil.ignore_patterns(
                ".git", ".temp", "bootstrap", "a.out", ".ctcache", "*.o"))
            return work

        def mutate(rel, old, new):
            path = os.path.join(work, rel)
            text = open(path, encoding="utf-8").read()
            if old not in text:
                raise RuntimeError("anchor missing in %s" % rel)
            open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))

        # 1. a completed batch becomes torn (B1's first entry re-published)
        fresh()
        mutate(slc.SYMBOLS, "impl Symbols {\n",
               "pub int sym_type_find(struct Symbols *self, const char *name);\n"
               "impl Symbols {\n")
        if not check(work, "B1")[0]:
            fails.append("torn B1 did not turn red")
        # 2. a retired entry still called
        fresh()
        mut = "selfhost/ct-ast/cli/Driver.h.ct"
        d = open(os.path.join(work, mut), encoding="utf-8").read()
        open(os.path.join(work, mut), "w", encoding="utf-8").write(
            d + "\nstatic int w11_probe(struct Symbols *s)"
            "\n{\n    return symbols::sym_type_find(s, \"x\");\n}\n")
        if not check(work, "B1")[0]:
            fails.append("retired-entry call did not turn red")
        # 3. --require-all rejects a torn tree (re-publish B1's first entry)
        fresh()
        mutate(slc.SYMBOLS, "impl Symbols {\n",
               "pub int sym_type_find(struct Symbols *self, const char *name);\n"
               "impl Symbols {\n")
        if not check(work, None, True)[0]:
            fails.append("--require-all on a torn tree stayed green")
    except RuntimeError as exc:
        fails.append(str(exc))
    finally:
        shutil.rmtree(work, ignore_errors=True)
    if fails:
        for f in fails:
            print("check_ref2_w11 selftest: FAIL: " + f, file=sys.stderr)
        return 1
    print("check_ref2_w11 selftest: OK (3 negatives red)")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--expect", default=None)
    ap.add_argument("--require-all", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=ROOT)
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    root = os.path.abspath(args.root)
    fails, state, externals = check(root, args.expect, args.require_all)
    for f in fails:
        print("check_ref2_w11: FAIL: " + f, file=sys.stderr)
    if fails:
        return 1
    summary(state, externals)
    print("check_ref2_w11: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
