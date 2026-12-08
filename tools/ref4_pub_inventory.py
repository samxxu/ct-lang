#!/usr/bin/env python3
"""REF-4 R4-0: inventory top-level `pub` function declarations in selfhost/ct-ast.

Read-only.  A declaration is a top-level chunk (brace depth 0) that starts with
`pub` and ends with `;` and whose declarator is a function.  For each one the
inventory records:

  file:line          the declaration
  name               the declared function name
  cls                dup_pub      same-file definition also carries `pub`;
                                  the declaration is redundant source
                     pub_source   same-file definition has no `pub`; the
                                  declaration is the only export marker
                     dup_pub_sigdiff  same, but the signatures differ (review
                                  before deleting)
                     pub_source_sigdiff  same, signatures differ (review)
                     xunit_pub    no same-file definition, but another unit
                                  defines it with `pub`; the declaration is the
                                  header that publishes the cross-unit symbol
                     xunit        a definition exists in another unit without
                                  `pub` (needs review)
                     extern       `pub extern`, ABI-only by design
                     no_def       no definition anywhere (needs review)
  def_file:line      the definition the row resolves to (empty when none)
  def_pub            whether that definition carries `pub`
  attr               declaration carries `__attribute__((...))`
  doc                a comment block sits directly above the declaration
  decl               the declaration, whitespace-collapsed

TSV on stdout.  Usage: ref4_pub_inventory.py [repo-root]
"""

import os
import re
import sys

IDENT = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")


def strip_comments_and_strings(text):
    """Blank comments/strings but keep newlines so offsets and lines survive."""
    out = []
    i = 0
    n = len(text)
    state = None
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state is None:
            if c == "/" and nxt == "/":
                out.append("  ")
                i += 2
                state = "line"
                continue
            if c == "/" and nxt == "*":
                out.append("  ")
                i += 2
                state = "block"
                continue
            if c == '"':
                out.append(" ")
                i += 1
                state = "str"
                continue
            if c == "'":
                out.append(" ")
                i += 1
                state = "chr"
                continue
            out.append(c)
            i += 1
            continue
        if state == "line":
            out.append("\n" if c == "\n" else " ")
            if c == "\n":
                state = None
            i += 1
            continue
        if state == "block":
            if c == "*" and nxt == "/":
                out.append("  ")
                i += 2
                state = None
                continue
            out.append("\n" if c == "\n" else " ")
            i += 1
            continue
        # string / char literal
        closer = '"' if state == "str" else "'"
        if c == "\\" and nxt:
            out.append("  ")
            i += 2
            continue
        if c == closer:
            out.append(" ")
            i += 1
            state = None
            continue
        out.append("\n" if c == "\n" else " ")
        i += 1
    return "".join(out)


def line_of(text, off):
    return text.count("\n", 0, off) + 1


def preprocessor_line_at(clean, i):
    """True when position i is inside a line that starts with `#`."""
    ls = clean.rfind("\n", 0, i) + 1
    return clean[ls:i].lstrip().startswith("#")


def top_level_chunks(clean):
    """Yield (start, end, text) for every top-level statement.

    A chunk is terminated by a depth-0 `;` or by the depth-0 `{` that opens a
    definition/trait/struct body.  Preprocessor lines are skipped."""
    chunks = []
    depth = 0
    start = 0
    i = 0
    n = len(clean)
    while i < n:
        if clean[i] == "\n" and preprocessor_line_at(clean, i):
            ls = clean.rfind("\n", 0, i) + 1
            le = clean.find("\n", i)
            i = n if le < 0 else le + 1
            start = i if depth == 0 else start
            continue
        c = clean[i]
        if c == "{":
            if depth == 0:
                chunks.append((start, i + 1, clean[start:i + 1]))
            depth += 1
            i += 1
            continue
        if c == "}":
            depth -= 1
            i += 1
            if depth == 0:
                start = i
            continue
        if c == ";" and depth == 0:
            chunks.append((start, i + 1, clean[start:i + 1]))
            start = i + 1
            i += 1
            continue
        i += 1
    return chunks


def func_name(sig):
    """Function name from a declarator: identifier before the first depth-0 '('.

    Returns None when the chunk has no function declarator (struct/trait/impl/
    namespace/global bodies)."""
    depth = 0
    for i, c in enumerate(sig):
        if c == "(":
            if depth == 0:
                k = i + 1
                while k < len(sig) and sig[k] in " \t\n\r":
                    k += 1
                if k < len(sig) and sig[k] == "*":
                    return None   # function-pointer declarator / global
                j = i - 1
                while j >= 0 and sig[j] in " \t\n\r":
                    j -= 1
                k = j
                while k >= 0 and (sig[k].isalnum() or sig[k] == "_"):
                    k -= 1
                name = sig[k + 1:j + 1]
                if not name or not (name[0].isalpha() or name[0] == "_"):
                    return None
                return name
            depth += 1
        elif c == ")":
            depth -= 1
    return None


def is_fnptr_global(sig, name):
    return re.search(r"\(\s*\*\s*" + re.escape(name) + r"\s*\)", sig) is not None


def split_sig(sig, name):
    """Return (return-type, parameter-list) text for a function declarator."""
    depth = 0
    for i, c in enumerate(sig):
        if c == "(":
            if depth == 0:
                # find matching close
                d2 = 0
                j = i
                while j < len(sig):
                    if sig[j] == "(":
                        d2 += 1
                    elif sig[j] == ")":
                        d2 -= 1
                        if d2 == 0:
                            break
                    j += 1
                ret = sig[:i]
                k = ret.rfind(name)
                ret = ret[:k] if k >= 0 else ret
                ret = re.sub(r"^\s*(pub|static|extern|inline)\b\s*", "", ret)
                return norm_sig(ret), norm_sig(sig[i + 1:j])
            depth += 1
        elif c == ")":
            depth -= 1
    return "", ""


def norm_sig(s):
    s = " ".join(s.split())
    s = re.sub(r"\s*([*,;])\s*", r"\1", s)
    return s


def previous_line(text, line_start):
    """Start offset of the line before `line_start`, or -1."""
    if line_start == 0:
        return -1
    prev_end = line_start - 1
    if text[prev_end] != "\n":
        return -1
    return text.rfind("\n", 0, prev_end) + 1


def leading_comments(text, off):
    """The comment block that ends immediately above the line holding `off`."""
    line_start = text.rfind("\n", 0, off) + 1
    if text[line_start:off].strip():
        return ""
    ls = previous_line(text, line_start)
    collected = []
    while ls >= 0:
        le = text.find("\n", ls)
        if le < 0:
            le = len(text)
        s = text[ls:le].strip()
        if s.startswith("//"):
            collected.append(text[ls:le])
            ls = previous_line(text, ls)
            continue
        if s.endswith("*/"):
            # The last `/*` before the closing `*/` opens this block (C
            # comments do not nest).
            bs = text.rfind("/*", 0, le)
            if bs < 0:
                break
            collected.append(text[bs:le])
            ls = previous_line(text, bs)
            continue
        break
    return "\n".join(reversed(collected)).strip()


def parse(path):
    text = open(path, encoding="utf-8", errors="replace").read()
    clean = strip_comments_and_strings(text)
    decls = []
    defs = []
    for start, _end, chunk in top_level_chunks(clean):
        lead = len(chunk) - len(chunk.lstrip())
        decl_start = start + lead
        body = chunk.strip()
        if body.endswith(";"):
            sig = body[:-1].rstrip()
            stem = sig.lstrip()
            if not re.match(r"pub\b", stem):
                continue
            if "__attribute__" not in sig:
                pass
            name = func_name(sig)
            if not name or is_fnptr_global(sig, name):
                continue
            ret, params = split_sig(sig, name)
            decls.append(dict(
                line=line_of(text, decl_start), name=name,
                extern=bool(re.search(r"\bextern\b", stem)),
                attr="__attribute__" in sig,
                doc=leading_comments(text, decl_start),
                ret=ret, params=params,
                decl=" ".join(sig.split())))
        elif body.endswith("{"):
            sig = body[:-1].rstrip()
            name = func_name(sig)
            if not name or is_fnptr_global(sig, name):
                continue
            stem = sig.lstrip()
            ret, params = split_sig(sig, name)
            defs.append(dict(
                line=line_of(text, decl_start), name=name,
                pub=bool(re.match(r"pub\b", stem)),
                static=bool(re.match(r"static\b", stem)),
                ret=ret, params=params))
    return decls, defs


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else ".")
    src = os.path.join(root, "selfhost", "ct-ast")
    files = []
    for dirpath, _dirs, names in os.walk(src):
        for fn in names:
            if fn.endswith(".ct"):
                files.append(os.path.join(dirpath, fn))
    files.sort()
    per_file = {}
    all_defs = {}
    for path in files:
        rel = os.path.relpath(path, root)
        decls, defs = parse(path)
        per_file[rel] = decls
        for d in defs:
            all_defs.setdefault(d["name"], []).append((rel, d))
    rows = []
    for rel, decls in per_file.items():
        for d in decls:
            same = [(f, x) for f, x in all_defs.get(d["name"], []) if f == rel]
            other = [(f, x) for f, x in all_defs.get(d["name"], []) if f != rel]
            if same:
                f, x = same[0]
                same_sig = (x["ret"] == d["ret"] and x["params"] == d["params"])
                if x["pub"]:
                    cls = "dup_pub" if same_sig else "dup_pub_sigdiff"
                else:
                    cls = "pub_source" if same_sig else "pub_source_sigdiff"
                def_file, def_line, def_pub = f, x["line"], "yes" if x["pub"] else "no"
                sig_match = "yes" if same_sig else "no"
            elif d["extern"]:
                cls, def_file, def_line, def_pub = "extern", "", "", ""
                sig_match = ""
            elif other:
                x = other[0][1]
                cls = "xunit_pub" if x["pub"] else "xunit"
                def_file, def_line = other[0][0], x["line"]
                def_pub = "yes" if x["pub"] else "no"
                sig_match = "yes" if (x["ret"] == d["ret"] and x["params"] == d["params"]) else "no"
            else:
                cls, def_file, def_line, def_pub = "no_def", "", "", ""
                sig_match = ""
            rows.append(dict(file=rel, line=d["line"], name=d["name"], cls=cls,
                             def_file=def_file, def_line=def_line,
                             def_pub=def_pub, sig_match=sig_match,
                             attr="yes" if d["attr"] else "no",
                             doc="yes" if d["doc"] else "no", decl=d["decl"]))
    cols = ["file", "line", "name", "cls", "def_file", "def_line", "def_pub",
            "sig_match", "attr", "doc", "decl"]
    out = sys.stdout
    out.write("\t".join(cols) + "\n")
    for r in rows:
        out.write("\t".join(str(r[c]) for c in cols) + "\n")


if __name__ == "__main__":
    main()
