#!/usr/bin/env python3
"""dogfood_metrics.py - SH-126 S11: the dogfooding ratchet.

The self-hosted compiler is its own first customer: code that moves into a
new unit must use the language it implements (S10), not carry the C idioms
along. This tool counts, per responsibility domain, two families of signals
and pins them in `tools/dogfood_baseline.json`:

  C-style (only down):   `switch (`, `snprintf(`, fixed `char x[N]`
                         buffers / array fields, file-scope `g_*` state.
  L2 features (only up): `match (`, `Vec<`, vector operations, `ct_intern*`,
                         `errdefer`.

`--check` compares the tree with the baseline: a C-style count above the pin
or an L2 count below it is a ratchet failure. The baseline is refreshed by
`--write-baseline` when a batch changes a domain by design (the commit that
runs it also records why).

Usage: python3 tools/dogfood_metrics.py --check [--root R]
       python3 tools/dogfood_metrics.py --write-baseline [--root R]
       python3 tools/dogfood_metrics.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import json
import os
import re
import sys
import tempfile

CT = os.path.join("selfhost", "ct-ast")
BASELINE = os.path.join("tools", "dogfood_baseline.json")

DOWN = [
    ("switch", re.compile(r"\bswitch\s*\(")),
    ("snprintf", re.compile(r"\bsnprintf\s*\(")),
    ("fixed_buf", re.compile(r"\bchar\s+\w+\s*\[\s*[0-9]+\s*\]")),
    ("array_field", re.compile(
        r"(?m)^\s+(?:const\s+)?[A-Za-z_]\w*(?:\s*\*)?\s+\w+\s*"
        r"\[\s*[0-9]+\s*\]\s*;")),
    # exported file-scope state is the C idiom; a unit-private `static`
    # instance is encapsulation and is not counted.
    ("global_state", re.compile(
        r"(?m)^pub\s+struct\s+\w+\s+g_\w+\s*;")),
]
UP = [
    ("match", re.compile(r"\bmatch\s*\(")),
    ("vec", re.compile(r"\bVec\s*<")),
    ("vec_op", re.compile(r"\.\s*(?:push|len|release|at|get)\s*\(")),
    ("intern", re.compile(r"\b(?:ct_intern(?:f|_len)?|(?:ct_)?InternNs::intern(?:_len)?)\s*\(")),
    ("errdefer", re.compile(r"\berrdefer\b")),
]


def domain_of(rel):
    parts = rel.replace("\\", "/").split("/")
    # selfhost/ct-ast/<module>[/...] or lib/core/...
    if parts[0] == "selfhost" and len(parts) > 3:
        return parts[2]
    return parts[0]


def strip_comments_and_literals(text):
    """DG-06: blank out C comments and string/char literals, keep newlines.

    `count_text` used to match raw source, so an `errdefer` in a doc comment or
    a `Vec<` inside a string was counted as a real usage (the review measured
    43 vs 1, 118 vs 35, 43 vs 29). Newlines stay so the line-anchored patterns
    in `DOWN` keep working, and the replacement is a space so tokens on either
    side do not fuse.
    """
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i)
            if j < 0:
                j = n
            out.append(" " * (j - i))
            i = j
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append("".join("\n" if ch == "\n" else " " for ch in text[i:j]))
            i = j
            continue
        if c in "\"'":
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2
                    continue
                if text[j] == c:
                    j += 1
                    break
                if text[j] == "\n":
                    break
                j += 1
            out.append("".join("\n" if ch == "\n" else " " for ch in text[i:j]))
            i = j
            continue
        out.append(c)
        i += 1
    return "".join(out)


def count_text(text):
    body = strip_comments_and_literals(text)
    out = {}
    for name, rx in DOWN + UP:
        out[name] = len(rx.findall(body))
    return out


def scan(root):
    domains = {}
    base = os.path.join(root, CT)
    for dirpath, _dirs, files in os.walk(base):
        for fname in files:
            if not fname.endswith(".ct"):
                continue
            path = os.path.join(dirpath, fname)
            rel = os.path.relpath(path, root)
            dom = domain_of(rel)
            with open(path, encoding="utf-8") as fh:
                text = fh.read()
            add = count_text(text)
            row = domains.setdefault(dom, {k: 0 for k, _ in DOWN + UP})
            for k, v in add.items():
                row[k] += v
    # lib/core is part of the compiler's closure too
    lib = os.path.join(root, "lib")
    if os.path.isdir(lib):
        for dirpath, _dirs, files in os.walk(lib):
            for fname in files:
                if not fname.endswith(".ct"):
                    continue
                path = os.path.join(dirpath, fname)
                rel = os.path.relpath(path, root)
                dom = domain_of(rel)
                with open(path, encoding="utf-8") as fh:
                    text = fh.read()
                add = count_text(text)
                row = domains.setdefault(dom, {k: 0 for k, _ in DOWN + UP})
                for k, v in add.items():
                    row[k] += v
    return {d: domains[d] for d in sorted(domains)}


def load_baseline(root):
    path = os.path.join(root, BASELINE)
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def compare(cur, base):
    errs = []
    for dom in sorted(set(base) | set(cur)):
        if dom not in cur:
            errs.append("domain `%s` disappeared from the tree" % dom)
            continue
        if dom not in base:
            errs.append("domain `%s` has no pinned baseline" % dom)
            continue
        for name, _rx in DOWN:
            if cur[dom][name] > base[dom][name]:
                errs.append("%s: C-style `%s` rose %d -> %d (ratchet is"
                            " down-only)" % (dom, name, base[dom][name],
                                             cur[dom][name]))
        for name, _rx in UP:
            if cur[dom][name] < base[dom][name]:
                errs.append("%s: L2 `%s` fell %d -> %d (ratchet is up-only)"
                            % (dom, name, base[dom][name], cur[dom][name]))
    return errs


def write_baseline(root, data):
    path = os.path.join(root, BASELINE)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2, sort_keys=True)
        fh.write("\n")
    return path


def print_table(data):
    names = [n for n, _ in DOWN] + [n for n, _ in UP]
    print("%-22s %s" % ("domain", " ".join("%9s" % n for n in names)))
    for dom in sorted(data):
        print("%-22s %s" % (dom, " ".join("%9d" % data[dom][n]
                                          for n in names)))


def fixture_tree():
    return {
        "selfhost/ct-ast/lir/A.h.ct":
            "pub struct A {\n    int unused;\n}\n\n"
            "pub int a_go(int k)\n{\n    match ((K){ .tag = k }) {\n"
            "        K.OK() => { return 1; }\n    }\n    return 0;\n}\n",
        "selfhost/ct-ast/lir/B.h.ct":
            "pub struct B {\n    int rows[64];\n}\n\n"
            "pub int b_go(int k)\n{\n    switch (k) {\n"
            "        case 0: return 1;\n    }\n    return 0;\n}\n",
    }


def baseline_of(root):
    return scan(root)


def selftest():
    fails = []

    def expect(name, mutate, want_errors, direction=None):
        with tempfile.TemporaryDirectory() as root:
            for rel, text in fixture_tree().items():
                path = os.path.join(root, rel)
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w", encoding="utf-8") as fh:
                    fh.write(text)
            base = scan(root)
            if mutate:
                mutate(root)
            cur = scan(root)
            errs = compare(cur, base)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))
            if direction:
                pass

    def edit(rel, old, new):
        def mutate(root):
            path = os.path.join(root, rel)
            text = open(path, encoding="utf-8").read()
            assert old in text, old
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text.replace(old, new, 1))
        return mutate

    def add_match(root):
        path = os.path.join(root, "selfhost/ct-ast/lir/B.h.ct")
        text = open(path, encoding="utf-8").read()
        text += "\npub int b_more(int k)\n{\n    match ((K){ .tag = k }) {\n" \
                "        K.OK() => { return 1; }\n    }\n    return 0;\n}\n"
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)

    def drop_match(root):
        path = os.path.join(root, "selfhost/ct-ast/lir/A.h.ct")
        text = open(path, encoding="utf-8").read()
        text = text.replace("    match ((K){ .tag = k }) {\n"
                            "        K.OK() => { return 1; }\n    }\n", "")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)

    expect("a clean tree is green", None, False)
    expect("a new switch is red",
           edit("selfhost/ct-ast/lir/B.h.ct",
                "pub int b_go(int k)\n{",
                "pub int b_go(int k)\n{\n    switch (k) { case 7: break; }"),
           True)
    expect("a new fixed buffer is red",
           edit("selfhost/ct-ast/lir/B.h.ct",
                "int rows[64];", "int rows[64];\n    char name[32];"), True)
    expect("a dropped match is red", drop_match, True)
    expect("another match is green", add_match, False)
    expect("a removed switch is green",
           edit("selfhost/ct-ast/lir/B.h.ct",
                "    switch (k) {\n        case 0: return 1;\n    }\n", ""),
           False)
    expect("a re-added global state is red",
           edit("selfhost/ct-ast/lir/B.h.ct",
                "pub struct B {", "pub struct B g_b;\n\npub struct B {"),
           True)

    if fails:
        for f in fails:
            print("FAIL: %s" % f, file=sys.stderr)
        print("dogfood_metrics: FAIL (%d selftest case(s))" % len(fails),
              file=sys.stderr)
        return 1
    print("dogfood_metrics: selftest OK (4 negatives red, 2 improvements"
          " green, clean copy green)")
    return 0


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--print", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if args.write_baseline:
        data = scan(args.root)
        path = write_baseline(args.root, data)
        print("dogfood_metrics: wrote %s (%d domains)" % (path, len(data)))
        return 0
    if args.print:
        print_table(scan(args.root))
        return 0
    if args.check:
        cur = scan(args.root)
        try:
            base = load_baseline(args.root)
        except OSError:
            print("dogfood_metrics: FAIL (%s is missing; run"
                  " --write-baseline)" % BASELINE, file=sys.stderr)
            return 1
        errs = compare(cur, base)
        if errs:
            for e in errs:
                print("FAIL: %s" % e, file=sys.stderr)
            print("dogfood_metrics: FAIL (%d finding(s))" % len(errs),
                  file=sys.stderr)
            return 1
        print("dogfood_metrics: OK (%d domains, C-style down-only / L2"
              " up-only vs %s)" % (len(cur), BASELINE))
        return 0
    ap.print_usage()
    return 2


if __name__ == "__main__":
    sys.exit(main())
