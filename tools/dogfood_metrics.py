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
       python3 tools/dogfood_metrics.py --print-main [--root R]
       python3 tools/dogfood_metrics.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.

SH-230 (D-78 Wave 3) adds a second, independent family to `--print`: the five
ADT/match signals

  down-only: synthetic_match_cast, tag_elseif_chains, tag_define_copies
  up-only:   payload_adt_enums, payload_match_arms

They are decoupled from the SH-194 libc ratchet: their pin lives in
`tools/gates/dogfood-adt-baseline.json` and their judge is
`tools/gates/dogfood_adt_check.py`. See the remark lines printed after the
tables for the caliber of each signal.

`--print` keeps the SH-230 contract (the five ADT signals appear first); the
SH-195 D3/D4 per-slice fixtures that consume only the original per-domain
table use `--print-main`.  That flag prints just the main table, so adding a
table to `--print` cannot silently change those readers' row selection.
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

# SH-230 (D-78 Wave 3): ADT/match quality signals. The direction is the same
# kind of ratchet as DOWN/UP above but the pin is a separate file, so a batch
# that changes the ADT story never touches the SH-194 libc baseline.
ADT_SIGNALS = [
    ("synthetic_match_cast", "down"),
    ("tag_elseif_chains", "down"),
    ("tag_define_copies", "down"),
    ("payload_adt_enums", "up"),
    ("payload_match_arms", "up"),
    ("wildcard_kind", "down"),
]
ADT_NAMES = [n for n, _ in ADT_SIGNALS]

# `match ((Enum){ .tag = ... })` synthetic cast.
RE_SYNTHETIC_CAST = re.compile(
    r"\bmatch\s*\(\s*\(\s*[A-Za-z_]\w*\s*\)\s*\{\s*\.tag\s*=")
# A tag/kind/op/aux `#define` (the C enum vocabulary).
RE_TAG_DEFINE = re.compile(
    r"(?m)^[ \t]*#[ \t]*define[ \t]+((?:N|LE|LS|TK|TS|B)_\w+)")
# A variant with at least one payload field: `Name(type field, ...)`.
RE_PAYLOAD_VARIANT = re.compile(
    r"[A-Za-z_]\w*\s*\(\s*[^()]*[A-Za-z_]\w*[^()]*\)")
# A match arm binding at least one payload: `Shape.Circle(r) =>` or `.Circle(r) =>`.
RE_ARM_BINDING = re.compile(
    r"(?:\.\s*|\b[A-Za-z_]\w*\s*\.\s*)\w+\s*\(\s*(?:(?:ref|mut)\s+)*"
    r"[A-Za-z_]\w*[^()]*\)")
RE_ENUM_DECL = re.compile(r"\benum\s+[A-Za-z_]\w*\s*\{")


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


def _skip_ws(text, i):
    while i < len(text) and text[i] in " \t\r\n":
        i += 1
    return i


def _else_if_chain(text, i):
    """Return the conditions of one `if (...) ... else if (...) ...` chain.

    `i` points at the `if` token. The chain walks real statement bodies (a
    balanced `{...}` block, or a single statement up to `;`), so an unrelated
    `else if` later in the file is never pulled into the chain.
    """
    conds = []
    while i < len(text):
        m = re.match(r"(?:else\s+)?if\s*\(", text[i:])
        if not m:
            break
        j = i + m.end() - 1
        depth = 0
        while j < len(text):
            if text[j] == "(":
                depth += 1
            elif text[j] == ")":
                depth -= 1
                if depth == 0:
                    break
            j += 1
        if j >= len(text):
            break
        conds.append(text[i:j + 1])
        k = _skip_ws(text, j + 1)
        if k >= len(text):
            break
        if text[k] == "{":
            depth = 0
            while k < len(text):
                if text[k] == "{":
                    depth += 1
                elif text[k] == "}":
                    depth -= 1
                    if depth == 0:
                        k += 1
                        break
                k += 1
        else:
            semi = text.find(";", k)
            k = semi + 1 if semi >= 0 else k + 1
        k = _skip_ws(text, k)
        nxt = re.match(r"else\s+if\s*\(", text[k:])
        if not nxt:
            break
        i = k + nxt.start()
    return conds


def count_tag_elseif_chains(body):
    """Chains with >= 3 branches that test tag/kind/op/aux (D-78 caliber)."""
    n = 0
    for m in re.finditer(r"\bif\s*\(", body):
        s = m.start()
        if re.search(r"else\s*$", body[:s]):
            continue
        conds = _else_if_chain(body, s)
        if len(conds) >= 3 and re.search(r"tag|kind|op|aux", " ".join(conds)):
            n += 1
    return n


def count_payload_adt_enums(body):
    """Enum declarations carrying at least one payload variant field."""
    n = 0
    for m in RE_ENUM_DECL.finditer(body):
        i = m.end()  # just past the opening `{`
        depth = 1
        while i < len(body) and depth:
            if body[i] == "{":
                depth += 1
            elif body[i] == "}":
                depth -= 1
            i += 1
        decl = body[m.end():i - 1]
        if RE_PAYLOAD_VARIANT.search(decl):
            n += 1
    return n


def count_payload_match_arms(body):
    """Match arms whose pattern binds at least one payload field."""
    n = 0
    for m in re.finditer(r"=>", body):
        start = body.rfind("\n", 0, m.start()) + 1
        if RE_ARM_BINDING.search(body[start:m.start()]):
            n += 1
    return n


def count_wildcard_kind(body, big_enums):
    """LANG-79 A5: a `_ =>` arm in a match on a >=8-variant ADT."""
    n = 0
    for m in re.finditer(r"\bmatch\s*\(", body):
        i = m.end() - 1
        depth = 0
        while i < len(body):
            if body[i] == "(":
                depth += 1
            elif body[i] == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        if i >= len(body):
            continue
        head = body[m.start():i + 1]
        j = i + 1
        while j < len(body) and body[j] in " \t\r\n":
            j += 1
        if j >= len(body) or body[j] != "{":
            continue
        k = j
        depth = 0
        while k < len(body):
            if body[k] == "{":
                depth += 1
            elif body[k] == "}":
                depth -= 1
                if depth == 0:
                    break
            k += 1
        block = body[j:k + 1]
        if not re.search(r"\b_\s*=>", block):
            continue
        for name in big_enums:
            if re.search(r"\b%s\b" % re.escape(name), head):
                n += 1
                break
    return n


def count_enum_variants(body):
    """name -> declared variant count for every ADT-looking enum."""
    out = {}
    for m in re.finditer(r"\benum\s+([A-Za-z_]\w*)\s*(?:<[^>{}]*>)?\s*\{", body):
        i = m.end()
        depth = 1
        while i < len(body) and depth:
            if body[i] == "{":
                depth += 1
            elif body[i] == "}":
                depth -= 1
            i += 1
        decl = body[m.end():i - 1]
        if not decl.strip():
            continue
        d = 0
        count = 1
        for ch in decl:
            if ch in "([{":
                d += 1
            elif ch in ")]}":
                d -= 1
            elif ch == "," and d == 0:
                count += 1
        out[m.group(1)] = count
    return out


def adt_counts(body, big_enums=()):
    """SH-230/LANG-79 per-file ADT/match signals; `body` is stripped."""
    return {
        "synthetic_match_cast": len(RE_SYNTHETIC_CAST.findall(body)),
        "tag_elseif_chains": count_tag_elseif_chains(body),
        "payload_adt_enums": count_payload_adt_enums(body),
        "payload_match_arms": count_payload_match_arms(body),
        "wildcard_kind": count_wildcard_kind(body, big_enums),
    }


def ct_files(root):
    """Every `.ct` file under selfhost/ct-ast and lib, in a stable order."""
    out = []
    for base in (CT, "lib"):
        start = os.path.join(root, base)
        if not os.path.isdir(start):
            continue
        for dirpath, dirs, files in os.walk(start):
            dirs.sort()
            for fname in sorted(files):
                if fname.endswith(".ct"):
                    out.append(os.path.join(dirpath, fname))
    return out


def scan_adt(root):
    """Per-domain ADT/match signals. `tag_define_copies` is cross-file: the
    first definition of a macro name is the canonical one, every later
    definition in scan order counts as a copy in its own domain.
    `wildcard_kind` needs the cross-file >=8-variant ADT set."""
    files = []
    big_enums = set()
    for path in ct_files(root):
        with open(path, encoding="utf-8") as fh:
            body = strip_comments_and_literals(fh.read())
        files.append((path, body))
        for name, cnt in count_enum_variants(body).items():
            if cnt >= 8:
                big_enums.add(name)
    rows = {}
    seen = set()
    for path, body in files:
        rel = os.path.relpath(path, root)
        dom = domain_of(rel)
        row = rows.setdefault(dom, {n: 0 for n in ADT_NAMES})
        for name, v in adt_counts(body, big_enums).items():
            row[name] += v
        for m in RE_TAG_DEFINE.finditer(body):
            if m.group(1) in seen:
                row["tag_define_copies"] += 1
            else:
                seen.add(m.group(1))
    return {d: rows[d] for d in sorted(rows)}


def adt_totals(rows):
    out = {n: 0 for n in ADT_NAMES}
    for row in rows.values():
        for n in ADT_NAMES:
            out[n] += row[n]
    return out


ADT_NOTES = [
    "synthetic_match_cast: `match ((Enum){ .tag = ... })`, down-only.",
    "tag_elseif_chains: `if/else if` chains with >=3 branches whose conditions",
    "  mention tag/kind/op/aux (substring; target_kind/ekind/opc count), down-only",
    "  (D-78 unified caliber).",
    "tag_define_copies: per-file `#define N_*/LE_*/LS_*/TK_*/TS_*/B_*` copies",
    "  beyond the first definition of the name, down-only.",
    "payload_adt_enums: enum declarations with >=1 payload variant field, up-only.",
    "payload_match_arms: match arms binding >=1 payload field, up-only.",
    "wildcard_kind: `_ =>` arms on an ADT with >=8 variants (LANG-79 A5), down-only.",
]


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


def print_adt_table(data):
    print("%-22s %s" % ("adt/scope", " ".join("%20s" % n for n in ADT_NAMES)))
    for dom in sorted(data):
        print("%-22s %s" % (dom, " ".join("%20d" % data[dom][n]
                                           for n in ADT_NAMES)))
    total = adt_totals(data)
    print("%-22s %s" % ("TOTAL", " ".join("%20d" % total[n] for n in ADT_NAMES)))
    for note in ADT_NOTES:
        print("# " + note)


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

    # SH-230: the five ADT/match signals are counted on the same fixture.
    with tempfile.TemporaryDirectory() as root:
        for rel, text in fixture_tree().items():
            path = os.path.join(root, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
        adt = adt_totals(scan_adt(root))
        want = {"synthetic_match_cast": 1, "tag_elseif_chains": 0,
                "tag_define_copies": 0, "payload_adt_enums": 0,
                "payload_match_arms": 0, "wildcard_kind": 0}
        if adt != want:
            fails.append("ADT signals miscount: %s != %s" % (adt, want))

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
    ap.add_argument("--print-main", action="store_true",
                    help="print only the original per-domain table")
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
    if args.print_main:
        print_table(scan(args.root))
        return 0
    if args.print:
        print_adt_table(scan_adt(args.root))
        print()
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
