#!/usr/bin/env python3
"""Field-level visibility for the source-audit (S0, F-44).

`ct build --emit-model` gives symbol / function / trait facts, but it reports
EVERY struct field as `"visibility":"unknown"` -- a `pub` field and a private
one come out identical (measured 2026-12-17, battle `s0-audit-json-schema` §13).
F-44 is *about* field visibility, so the model cannot answer it.

This scans the source instead. It is the "scan" half of S0's mixed design:
model for symbols, source for field visibility.

Grammar it recognises (from `test/ast/p73_export.sh`):

    pub struct Conn {
        pub int fd;        <- public field
        int secret;        <- private field
    }

A field's visibility is the `pub` keyword directly before its type. Structs
are matched by brace balance, so nested braces in array dims or `if` inside a
default-method body do not end the struct early.

Usage:
    field_visibility.py <file.ct>...       # table
    field_visibility.py --json <file.ct>...  # machine form
Exit: 0 always for a report; never claims a struct it could not parse.
"""
import argparse
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "selfhost", "ct-ast")

# `pub struct Name {` / `struct Name {`
STRUCT_RE = re.compile(r"^\s*(pub\s+)?struct\s+([A-Za-z_][A-Za-z0-9_]*)\s*\{")
# A field declaration inside a struct body: optional `pub`, a type, a name, `;`.
FIELD_RE = re.compile(
    r"^\s*(pub\s+)?"
    r"((?:const\s+)?[A-Za-z_][A-Za-z0-9_]*(?:\s*\*)*"
    r"(?:\s*<[^;{}]*>)?)"
    r"\s+([A-Za-z_][A-Za-z0-9_]*)"
    r"\s*(\[[^\]]*\])?"
    r"\s*;"
)


def strip_comments(text):
    """Drop comments so a commented-out field is not counted."""
    out = []
    in_block = False
    for line in text.splitlines():
        s = line
        if in_block:
            end = s.find("*/")
            if end < 0:
                out.append("")
                continue
            s = s[end + 2:]
            in_block = False
        while True:
            start = s.find("/*")
            if start < 0:
                break
            end = s.find("*/", start + 2)
            if end < 0:
                s = s[:start]
                in_block = True
                break
            s = s[:start] + s[end + 2:]
        lc = s.find("//")
        if lc >= 0:
            s = s[:lc]
        out.append(s)
    return out


def scan(path):
    """Return list of {struct, struct_public, fields} for one file."""
    raw = open(path, "r", encoding="utf-8").read()
    lines = strip_comments(raw)
    out = []
    i = 0
    n = len(lines)
    while i < n:
        m = STRUCT_RE.match(lines[i])
        if not m:
            i += 1
            continue
        spub = bool(m.group(1))
        sname = m.group(2)
        # Collect body lines up to the matching brace.
        depth = 0
        body = []
        j = i
        first = True
        closed = False
        while j < n:
            seg = lines[j]
            if first:
                b = seg.find("{")
                seg = seg[b + 1:] if b >= 0 else seg
                first = False
            # Count braces on the whole (post-header) segment.
            open_here = seg.count("{")
            close_here = seg.count("}")
            depth += open_here
            if close_here:
                # Body ends at the first unmatched close.
                extra = close_here - depth
                if extra >= 0:
                    close_at = seg.find("}")
                    body.append(seg[:close_at])
                    closed = True
                    break
                depth -= close_here
            body.append(seg)
            j += 1
        fields = []
        for seg in body:
            fm = FIELD_RE.match(seg)
            if not fm:
                continue
            fields.append({
                "name": fm.group(3),
                "type": fm.group(2).strip(),
                "public": bool(fm.group(1)),
            })
        out.append({
            "struct": sname,
            "struct_public": spub,
            "fields": fields,
            "file": os.path.relpath(path, ROOT),
            "parsed": closed,
        })
        i = j + 1
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true", help="machine form")
    ap.add_argument("--all", action="store_true",
                    help="scan every unit under selfhost/ct-ast")
    ap.add_argument("files", nargs="*")
    args = ap.parse_args()

    files = list(args.files)
    if args.all:
        for dirpath, _d, fns in os.walk(SRC):
            for fn in sorted(fns):
                if fn.endswith(".ct"):
                    files.append(os.path.join(dirpath, fn))
    if not files:
        print("usage: field_visibility.py [--json] [--all] <file.ct>...", file=sys.stderr)
        return 1

    rows = []
    for f in files:
        if not os.path.isfile(f):
            print("skip %s (not a file)" % f, file=sys.stderr)
            continue
        for s in scan(f):
            rows.append(s)

    if args.json:
        json.dump({"schema": "ct.field_visibility", "schema_version": 1,
                   "structs": rows}, sys.stdout, indent=2)
        sys.stdout.write("\n")
        return 0

    total_pub = 0
    total_priv = 0
    unparsed = 0
    print("%-26s %-24s %-6s %s" % ("file", "struct", "field", "visibility"))
    for s in rows:
        if not s["parsed"]:
            unparsed += 1
            print("%-26s %-24s %-6s %s" % (s["file"][-26:], s["struct"], "-", "UNPARSED"))
            continue
        for fl in s["fields"]:
            v = "pub" if fl["public"] else "private"
            if fl["public"]:
                total_pub += 1
            else:
                total_priv += 1
            print("%-26s %-24s %-10s %s" % (s["file"][-26:], s["struct"], fl["name"], v))
    print("\n%d struct(s), %d pub field(s), %d private field(s)%s"
          % (len(rows), total_pub, total_priv,
             (", %d UNPARSED" % unparsed) if unparsed else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
