#!/usr/bin/env python3
"""migration_scan.py - the v1-PH-5 migration surface (S2).

The phase hard-cuts the old static-call spellings:

    Type.name(...)          -> Type::name(...)
    Type<Args>.name(...)    -> Type<Args>::name(...)
    ns::Type.name(...)      -> ns::Type::name(...)

and later the Arena free functions (`arena_get/alloc/nnode/truncate/node`)
become methods.  The phase card judges the migration by grep; this tool is the
same judgement with the two things grep cannot do:

  * comments and string literals do not count as call sites (`--dot`), and
  * the frozen/historical documents stay out of scope by path, not by
    line-by-line hand review.

Scopes:
    examples   examples/**/*.ct + examples/*/README*.md
    test       test/**/*.ct         (S4's negative fixtures excluded by name)
    docs       current-facing docs only: docs/*.md, lib/core/README*.md,
               examples/*/README*.md; historical dirs excluded

Exit: 0 clean, 1 findings, 2 usage/IO.

Usage:
    python3 tools/migration_scan.py --dot --scope examples
    python3 tools/migration_scan.py --dot --scope all
    python3 tools/migration_scan.py --arena --scope selfhost
"""
import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The card C13 regexes.  `[a-z_]` after the dot keeps ADT constructors
# (`Shape.Circle`) and `Type::Member` values out.
DOT_TYPE_RE = re.compile(
    r"\b[A-Z][A-Za-z0-9_]*(<[^<>]*>)?\s*\.\s*[a-z_][A-Za-z0-9_]*\s*\(")
DOT_NS_RE = re.compile(
    r"\b([a-z_][A-Za-z0-9_]*::)+[A-Z][A-Za-z0-9_]*\s*\.\s*[a-z_][A-Za-z0-9_]*\s*\(")

# Documentation spells some calls outside a fence (glossary tables, README
# prose).  These patterns are the static-call subset the phase migrates; they
# deliberately do not match instance-method notation such as `Str.print()`.
DOC_PATTERNS = [
    re.compile(r"U16String\.(?:from_utf8|from_utf16)\s*\("),
    re.compile(r"String\.from_utf16\s*\("),
    re.compile(r"Str\.(?:from_char_str|from_bytes)\s*\("),
    re.compile(r"(?:[a-z_][A-Za-z0-9_]*::)+[A-Z][A-Za-z0-9_]*\."
               r"[a-z_][A-Za-z0-9_]*\s*\("),
    re.compile(r"\bCounter\.make\s*\("),
    re.compile(r"\bTicker\.bump\s*\("),
    re.compile(r"\bClock\.ticks\s*\("),
]

# Frozen cards, historical proposals/evidence and the phase's own design
# document keep their pre-cut spellings on purpose (card §5; ARCH §2.6).
DOC_EXCLUDE_DIRS = (
    "docs/spec/",
    "docs/history/",
    "docs/reviews/",
    "docs/review/",
    "docs/decisions/",
    "docs/design/",
    "docs/planning/",
    "docs/proposals/",
    "docs/phases/",
    "docs/roadmap.md",
    "docs/snippets/",
)

# S4's negative fixtures spell the old form so the hard error can be asserted.
TEST_EXCLUDE = (
    "test/ast/errors/static_dot_nongeneric.ct",
    "test/ast/errors/static_dot_generic.ct",
    "test/ast/errors/static_dot_qualified.ct",
)

ARENA_FN_RE = re.compile(r"\barena_(get|alloc|nnode|truncate)\s*\(")
ARENA_NODE_RE = re.compile(r"ast::arena_node\s*\(")
ARENA_EXCLUDE = ("selfhost/ct-ast/ast/Arena.type.ct",)


def strip_code(text):
    """Blank comments and string/char literals, keep newlines and offsets."""
    out = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i)
            if j < 0:
                j = n
            out.append(" " * (j - i))
            i = j
            continue
        if ch == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append("".join("\n" if c == "\n" else " " for c in text[i:j]))
            i = j
            continue
        if ch in "\"'":
            quote = ch
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2
                    continue
                if text[j] == quote:
                    j += 1
                    break
                j += 1
            out.append("".join("\n" if c == "\n" else " " for c in text[i:j]))
            i = j
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def walk(base, suffix):
    for dirpath, dirnames, files in os.walk(os.path.join(ROOT, base)):
        dirnames.sort()
        for name in sorted(files):
            if name.endswith(suffix):
                path = os.path.join(dirpath, name)
                yield path.replace(ROOT + os.sep, ""), path


def ct_files(scope):
    if scope == "examples":
        bases, suffix = ["examples"], ".ct"
    elif scope == "test":
        bases, suffix = ["test"], ".ct"
    elif scope == "docs":
        return []
    elif scope == "selfhost":
        bases, suffix = ["selfhost"], ".ct"
    elif scope == "lib":
        bases, suffix = ["lib"], ".ct"
    else:
        bases, suffix = ["examples", "test", "selfhost", "lib"], ".ct"
    for base in bases:
        for rel, path in walk(base, suffix):
            yield rel, path


def doc_files():
    rels = []
    for base in ("docs",):
        for dirpath, dirnames, files in os.walk(os.path.join(ROOT, base)):
            dirnames.sort()
            for name in sorted(files):
                if not name.endswith(".md"):
                    continue
                path = os.path.join(dirpath, name)
                rel = path.replace(ROOT + os.sep, "")
                if any(rel.startswith(x) for x in DOC_EXCLUDE_DIRS):
                    continue
                rels.append((rel, path))
    for rel, path in walk("lib/core", ".md"):
        if rel.endswith("README.md") or rel.endswith("README.en.md"):
            rels.append((rel, path))
    for rel, path in walk("examples", ".md"):
        rels.append((rel, path))
    return rels


def scan_dot(scope):
    findings = []
    if scope in ("test", "all"):
        excludes = TEST_EXCLUDE
    else:
        excludes = ()
    for rel, path in ct_files(scope):
        if any(rel.endswith(x) for x in excludes):
            continue
        with open(path, encoding="utf-8", errors="replace") as fh:
            code = strip_code(fh.read())
        for lineno, line in enumerate(code.split("\n"), 1):
            spans = []
            hits = []
            for m in DOT_NS_RE.finditer(line):
                spans.append((m.start(), m.end()))
                hits.append(m.group(0).strip())
            masked = line
            for a, b in spans:
                masked = masked[:a] + " " * (b - a) + masked[b:]
            for m in DOT_TYPE_RE.finditer(masked):
                hits.append(m.group(0).strip())
            for hit in hits:
                findings.append("%s:%d: %s" % (rel, lineno, hit))
    return findings


def scan_docs():
    findings = []
    for rel, path in doc_files():
        # S5a owns the normative rewrite of §4.51 (the paragraph that still
        # describes the old spelling); S2c only migrates the examples outside
        # it, so the section is skipped rather than half-edited.
        spec_section = rel.startswith("docs/language-spec") and rel.endswith(".md")
        in_451 = False
        with open(path, encoding="utf-8", errors="replace") as fh:
            for lineno, line in enumerate(fh, 1):
                if spec_section and line.startswith("## "):
                    in_451 = line.startswith("## 4.51 ")
                if in_451:
                    continue
                for pat in DOC_PATTERNS:
                    for m in pat.finditer(line):
                        findings.append("%s:%d: %s" % (rel, lineno,
                                                       m.group(0).strip()))
                        break
    return findings


def scan_arena(scope):
    findings = []
    if scope == "selfhost":
        bases = ["selfhost"]
    else:
        bases = ["examples", "test", "selfhost", "lib"]
    for base in bases:
        for rel, path in ct_files(base):
            findings += _arena_file(rel, path)
    return findings


def _arena_file(rel, path):
    findings = []
    if rel in ARENA_EXCLUDE:
        return findings
    with open(path, encoding="utf-8", errors="replace") as fh:
        code = strip_code(fh.read())
    for lineno, line in enumerate(code.split("\n"), 1):
        for pat in (ARENA_FN_RE, ARENA_NODE_RE):
            for m in pat.finditer(line):
                findings.append("%s:%d: %s" % (rel, lineno,
                                               m.group(0).strip()))
    return findings


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dot", action="store_true", help="scan the dot forms")
    ap.add_argument("--arena", action="store_true",
                    help="scan the Arena free-function calls")
    ap.add_argument("--scope", default="all",
                    choices=["examples", "test", "docs", "selfhost", "all"])
    args = ap.parse_args()
    if not (args.dot or args.arena):
        ap.error("choose --dot or --arena")
    findings = []
    if args.arena:
        findings += scan_arena(args.scope)
    if args.dot:
        if args.scope in ("examples", "test", "all"):
            findings += scan_dot(args.scope)
        if args.scope in ("docs", "all"):
            findings += scan_docs()
    if findings:
        for line in findings:
            print(line)
        print("migration_scan: %d finding(s)" % len(findings), file=sys.stderr)
        return 1
    print("migration_scan: clean (%s)" % args.scope)
    return 0


if __name__ == "__main__":
    sys.exit(main())
