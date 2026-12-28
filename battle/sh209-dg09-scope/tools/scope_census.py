#!/usr/bin/env python3
"""battle/sh209-dg09-scope REV census: file-scope mutable state in selfhost/ct-ast.

Counts, per file, every non-`const` `g_*` definition at brace depth 0 after
comment/string stripping, and classifies it as value-shape (a) or singleton
storage (b).  Read-only.  Usage:
    python3 battle/sh209-dg09-scope/tools/scope_census.py [--csv]
"""
import collections
import os
import re
import sys

ROOT = "selfhost/ct-ast"


def strip(text):
    out = []
    i = 0
    n = len(text)
    state = "code"
    while i < n:
        c = text[i]
        if state == "code":
            if c == "/" and i + 1 < n and text[i + 1] == "*":
                state = "block"
                out.append("  ")
                i += 2
                continue
            if c == "/" and i + 1 < n and text[i + 1] == "/":
                while i < n and text[i] != "\n":
                    out.append(" ")
                    i += 1
                continue
            if c == '"':
                state = "str"
                out.append(" ")
                i += 1
                continue
            out.append(c)
            i += 1
        elif state == "block":
            if c == "*" and i + 1 < n and text[i + 1] == "/":
                state = "code"
                out.append("  ")
                i += 2
                continue
            out.append("\n" if c == "\n" else " ")
            i += 1
        else:
            if c == "\\":
                out.append("  ")
                i += 2
                continue
            if c == '"':
                state = "code"
            out.append("\n" if c == "\n" else " ")
            i += 1
    return "".join(out)


DECL = re.compile(
    r"^(pub\s+)?static\s+(?!const\b)(.+?)\b(g_[A-Za-z0-9_]*)\s*"
    r"(?:=\s*([^;]*))?;")
SCALAR = re.compile(
    r"^(int|char|long|unsigned|size_t|float|double|short|bool|ssize_t|"
    r"FILE)\b")


def classify(ty):
    if "*" in ty:
        return "a-ptr"
    if ty.startswith("struct "):
        return "b-struct"
    if SCALAR.match(ty):
        return "a-scalar"
    return "a-other"


def main():
    rows = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames.sort()
        for fn in sorted(filenames):
            if not fn.endswith(".ct"):
                continue
            path = os.path.join(dirpath, fn)
            text = strip(open(path, encoding="utf-8", errors="replace").read())
            depth = 0
            for lineno, line in enumerate(text.split("\n"), 1):
                if depth == 0:
                    m = DECL.match(line.strip())
                    if m:
                        ty = m.group(2).strip()
                        rows.append({
                            "file": path,
                            "line": lineno,
                            "type": ty,
                            "name": m.group(3),
                            "init": (m.group(4) or "").strip(),
                            "kind": classify(ty),
                        })
                depth += line.count("{") - line.count("}")
    per_file = collections.defaultdict(list)
    per_kind = collections.Counter()
    for r in rows:
        per_file[r["file"]].append(r)
        per_kind[r["kind"]] += 1
    print("HEAD", os.popen("git rev-parse --short HEAD").read().strip())
    print(f"total file-scope non-const g_* definitions: {len(rows)}")
    for k in sorted(per_kind):
        print(f"  {k}: {per_kind[k]}")
    print(f"files with >=1: {len(per_file)}")
    a_files = [f for f, rs in per_file.items()
               if any(r["kind"].startswith("a-") for r in rs)]
    b_only = [f for f, rs in per_file.items()
              if all(r["kind"] == "b-struct" for r in rs)]
    pure_value = [f for f, rs in per_file.items()
                  if not any(r["kind"] == "b-struct" for r in rs)]
    print(f"files containing value-shape (a) state: {len(a_files)}")
    print(f"files whose every definition is singleton storage (b only):"
          f" {len(b_only)}")
    print(f"files with no struct singleton (pure value shape):"
          f" {len(pure_value)}")
    if "--csv" in sys.argv:
        print("file,line,type,name,init,kind")
        for r in rows:
            print(f"{r['file']},{r['line']},{r['type']},{r['name']},"
                  f"{r['init'].replace(',', ' ')},{r['kind']}")
    else:
        print("\n-- files with >=1 (count, path) --")
        for f in sorted(per_file):
            print(f"  {len(per_file[f])}\t{f}")
        print("\n-- value-shape (a) definitions --")
        for r in rows:
            if r["kind"].startswith("a-"):
                print(f"  {r['file']}:{r['line']}\t{r['type']} {r['name']}"
                      f" {r['init']}".rstrip())


if __name__ == "__main__":
    main()
