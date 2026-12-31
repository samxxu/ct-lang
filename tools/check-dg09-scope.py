#!/usr/bin/env python3
"""DG-09 file-scope mutable state (D-117, battle sh209-dg09-scope C').

Counting unit: a DEFINITION (one file-scope data definition = 1). File counts
are reported for audit only and are never a pass/fail criterion.

Scan rule (D-117 "扫描口径（唯一，机器可判定）"), implemented once here:

  1. surface: selfhost/ct-ast/**/*.ct, recursive, sorted;
  2. block and line comments are blanked to spaces (newlines kept, so every
     offset keeps its line and column);
  3. string and character literal BODIES are then blanked too (newlines kept).
     The clear must happen before any brace is counted: `fputs("{\\"warnings\\":[")`
     used to drift the depth and drop every later definition in the file;
  4. a statement starts at brace depth 0 and bracket depth 0, and runs to the
     first `;` at the same depth.  A statement followed at that depth by `{`
     is a BLOCK HEAD -- `struct`/`union`/`trait`/`impl`/`enum` bodies,
     function bodies and namespace blocks are skipped whole, so a `static`
     inside any of them (notably `get()`'s function-local `static`) is out of
     scope.  One exception: a `struct`/`union` definition's trailing
     declarators (`struct X { ... } *y;`) ARE file-scope definitions;
  5. the declarator grammar accepts `[...]` subscripts (a table is a
     definition), any `*` level, `<...>` type arguments containing commas,
     `struct X` member types, `= <initialiser>` (whose braces are not a block
     head), and several declarators in one declaration;
  6. `static`/`pub` may be absent; a statement at file scope whose head is not
     one of the excluded forms is a data definition.  Excluded: `#` lines,
     `import`/`using`, `struct X;` forward declarations, `typedef`, function
     prototypes (a bare declaration ending in `)`), and every non-data head;
  7. `const`-qualified definitions are the immutable tables DG-09 never
     counted (`DiagCodeNs`'s `g_diag_codes[]` class): excluded, reported
     separately as `const_tables`.

Classification (mutually exclusive, D-117 §裁定):

  (a) value shape: non-const, NOT a struct/union value, and a pointer whose
      target is not struct/union -- scalars, `Vec<...>`, `char *`, `int **`,
      arrays;
  (b) singleton storage: `struct X y` value ∪ `struct X *y` handle.  The
      state of a `struct X *` lives in the X instance; the pointer is only
      the holding slot (verdict K4), so it belongs to (b), not (a).

Names carry no meaning: `grammar/Mem2Writes.type.ct`'s `mem2_args` /
`mem2_calls` carry no `g_` prefix and are still counted (a).

`ns_stateful_types`: a zero-field `*Ns` type whose `impl` body references a
file-scope data name.  Audit unit only (D-117 E3), reported and ratcheted --
never a substitute for the (a)/(b) definition counts, and `ns_behavior` (which
reads only the naming table and is structurally 0) is not consulted.

Baselines (D-117 §快照仲裁): the first run of this tool is the frozen
baseline.  `tools/gates/dg09-scope-baseline.tsv` holds the three numbers;
`tools/gates/dg09-b-register.tsv` holds the (b) rows as
`file<TAB>line<TAB>name`.  Neither may be raised without a new D.

Usage:
  check-dg09-scope.py [--root DIR] --class a      (a) count + rows; rc=1 if > 0
  check-dg09-scope.py [--root DIR] --class b      (b)/(types) ratchet; rc=1 if up
  check-dg09-scope.py [--root DIR] --class ns-stateful
  check-dg09-scope.py [--root DIR] --register     register vs scan; rc=1 if diff
  check-dg09-scope.py [--root DIR] --report       the full breakdown
  check-dg09-scope.py [--root DIR] --write-baseline   the first-run snapshot
  check-dg09-scope.py --selftest                  the pinned regressions

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""
import argparse
import os
import re
import subprocess
import sys

BASELINE = os.path.join("tools", "gates", "dg09-scope-baseline.tsv")
REGISTER = os.path.join("tools", "gates", "dg09-b-register.tsv")
SURFACE = os.path.join("selfhost", "ct-ast")

# A statement head that opens a brace-delimited region that is not file scope.
# `struct`/`union` are handled apart: their trailing declarators do count.
HEAD_SKIP = {
    "trait", "impl", "methods", "enum", "namespace", "fn", "mod", "extern", "match",
    "if", "while", "for", "loop", "import", "using", "typedef", "const",
    "static_assert", "return", "export", "unsafe", "defer", "break",
    "continue", "goto", "else", "assert", "asm", "do", "switch",
}
QUALIFIERS = {
    "static", "pub", "inline", "extern", "const", "volatile", "mut",
    "unsafe", "export", "local", "thread_local", "restrict", "__attribute__",
}
IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


# --------------------------------------------------------------------------
# 1. comments, then literal bodies
# --------------------------------------------------------------------------
def _skip_literal(text, i):
    """Index just past the string/char literal opening at `i`."""
    q = text[i]
    j = i + 1
    n = len(text)
    while j < n:
        c = text[j]
        if c == "\\":
            j += 2
            continue
        if c == q:
            return j + 1
        j += 1
    return n


def strip_comments(text):
    """Blank `/* */` and `//` comments; every newline and offset is kept."""
    out = list(text)
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            for k in range(i, j):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        elif c == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i)
            j = n if j < 0 else j
            for k in range(i, j):
                out[k] = " "
            i = j
        elif c in "\"'":
            i = _skip_literal(text, i)      # a literal cannot hide a comment
        else:
            i += 1
    return "".join(out)


def strip_literals(text):
    """Blank the BODY of every string / char literal (quotes stay)."""
    out = list(text)
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c in "\"'":
            j = _skip_literal(text, i)
            for k in range(i + 1, max(i + 1, j - 1)):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        else:
            i += 1
    return "".join(out)


def preprocess(text):
    """Comments first, then literals -- the order D-117 K1 asks for."""
    return strip_literals(strip_comments(text))


# --------------------------------------------------------------------------
# 2. file-scope statements
# --------------------------------------------------------------------------
def _match_brace(code, i):
    d = 0
    n = len(code)
    while i < n:
        if code[i] == "{":
            d += 1
        elif code[i] == "}":
            d -= 1
            if d == 0:
                return i + 1
        i += 1
    return n


ESSENTIAL, DATA, BLOCK = "essential", "data", "block"


def statements(code):
    """Yield (start_offset, stmt, trailing, pdep) for file-scope statements.

    `trailing` is None for an ordinary statement and the declarator tail
    (`*y, z[4]`) for a struct/union definition; `pdep` is the paren depth the
    statement started at (non-zero inside an `enum X { ... }` list, which is
    not file scope).  A `#...` line is its own pseudo-statement, and an
    `import`/`using` line ends at its own newline: a directive must never
    absorb the declaration that follows it on the next line.
    """
    i, n = 0, len(code)
    start = -1            # start offset of the open statement, -1 when none
    start_pdep = 0        # paren depth when the open statement started
    pdep = 0              # paren / bracket depth
    while i < n:
        c = code[i]
        if c == "\n":
            if start >= 0 and _own_line_directive(code[start:i]):
                yield start, code[start:i].strip(), None, start_pdep
                start = -1
            i += 1
            continue
        if c == "{" and pdep == 0:
            head = "" if start < 0 else code[start:i].strip()
            if head.endswith("="):
                # a brace initialiser: it belongs to the open statement
                i = _match_brace(code, i)
                if start < 0:
                    start = i
                continue
            if _is_type_body(head):
                # `struct X { ... }` body: the fields are not file scope, the
                # trailing declarators are
                end = _match_brace(code, i)
                # the declarator tail runs to the next `;` at paren depth 0;
                # a `{` first means this body had no declarator at all, and a
                # newline after `}` with nothing but blanks means the same --
                # a following declaration must never be read as a declarator
                j = end
                while j < n and code[j] != ";":
                    if code[j] == "\n" and not code[end:j].strip():
                        break
                    if code[j] in "{}":
                        break               # no declarator tail at all
                    j += 1
                if j < n and code[j] == ";":
                    yield start, head, code[end:j], start_pdep
                    i = j + 1
                else:
                    yield start, head, "", start_pdep
                    i = end
                start = -1
                continue
            # any other `{` at file scope opens a block body (impl / trait /
            # fn / enum / ...) whose interior is not file scope.  A `typedef
            # struct { ... } N;` head is kept open to its own `;` so that `N`
            # is never mistaken for a data definition; every other head is
            # closed here.
            i = _match_brace(code, i)
            if not head.lstrip().startswith("typedef"):
                start = -1
            continue
        if c in "([":
            pdep += 1
        elif c in ")]":
            pdep = max(0, pdep - 1)
        elif c == ";" and pdep == 0:
            if start >= 0:
                yield start, code[start:i].strip(), None, start_pdep
            start = -1
            i += 1
            continue
        # a preprocessor line is atomic: `#` must start the line and no
        # statement may be open
        if c == "#" and start < 0 and not code[_line_start(code, i):i].strip():
            j = code.find("\n", i)
            j = n if j < 0 else j
            yield i, code[i:j].strip(), None, pdep
            i = j
            continue
        if start < 0 and not c.isspace():
            start = i
            start_pdep = pdep
        i += 1


def _is_type_body(head):
    """True when a statement head opens a `struct`/`union` body.

    `pub struct X`, `struct X use Trait` and a bare `struct X` all match; a
    field head (`Vec<Warn> warns`) or a `typedef struct ...` does not.
    """
    toks = head.split()
    if not toks or toks[0] == "typedef":
        return False                    # `typedef` never declares an object
    for t in toks[:3]:
        if t in ("struct", "union"):
            return True
        if t not in QUALIFIERS:
            return False
    return False


def _own_line_directive(text):
    """True when the text so far is a directive that ends at a newline."""
    head = text.strip()
    if not head:
        return False                    # nothing open: nothing to close
    if head.split()[0] in ("import", "using", "namespace", "mod"):
        return True
    return False


def _line_start(code, i):
    """Offset of the first character of the line holding `i`."""
    j = code.rfind("\n", 0, i)
    return 0 if j < 0 else j + 1


# --------------------------------------------------------------------------
# 3. one statement -> data definition(s)
# --------------------------------------------------------------------------
def split_top(text, sep=","):
    """Split at top-level `sep` (brackets, braces, parens, `<...>`)."""
    parts, cur, depth = [], [], 0
    for c in text:
        if c in "([{<":
            depth += 1
        elif c in ")]}>":
            depth = max(0, depth - 1)
        elif c == sep and depth == 0:
            parts.append("".join(cur))
            cur = []
            continue
        cur.append(c)
    parts.append("".join(cur))
    return parts


def top_level_eq(s):
    depth = 0
    for i, c in enumerate(s):
        if c in "([{<":
            depth += 1
        elif c in ")]}>":
            depth = max(0, depth - 1)
        elif c == "=" and depth == 0:
            if (i + 1 < len(s) and s[i + 1] == "=") or (i and s[i - 1] in "!<>="):
                continue
            return i
    return -1


def is_forward(s):
    """`struct X;` -- a forward declaration with no declarator at all."""
    toks = s.split()
    if len(toks) < 2 or toks[0] not in ("struct", "union"):
        return False
    if toks[1].rstrip(";") != toks[1].rstrip(";") or True:
        pass
    return toks[1].rstrip(";").isidentifier() and "".join(toks[2:]) in ("", ";")


def is_prototype(s):
    """`int f(int);` -- a bare declaration whose argument list ends the line."""
    s = s.rstrip()
    if not s.endswith(")"):
        return False
    d = 0
    for c in s:
        if c == "(":
            d += 1
        elif c == ")":
            d -= 1
    return d == 0


def strip_qualifiers(s):
    """Return (rest, has_static, has_const) with leading qualifiers removed."""
    has_static = has_const = False
    if s.lstrip().startswith("#"):
        return s, False, False          # a preprocessor line is never a decl
    while True:
        m = re.match(r"[ \t]*([A-Za-z_][A-Za-z0-9_]*)\b", s)
        if not m or m.group(1) not in QUALIFIERS:
            break
        w = m.group(1)
        has_static = has_static or w == "static"
        has_const = has_const or w == "const"
        s = s[m.end():]
    return s, has_static, has_const


def _decl_name(part):
    """(name, column) of one comma-free declarator, before any `[` / `=`.

    `g_tbl[CT_MAX]` -> g_tbl at 11; `*g_y` -> g_y; `Vec<struct X> v` -> v;
    `(*fp)(int)` -> fp.  The declarator name is the identifier that closes the
    declarator: identifiers inside `<...>`, `(...)` and `[...]` are type
    arguments, a parameter list or a subscript, never the name.
    """
    depth = 0
    last = None
    i = 0
    while i < len(part):
        c = part[i]
        if c in "([" or c == "<":
            depth += 1
            if c == "[" and depth == 1:
                break                   # a top-level subscript ends the name
        elif c in ")]" or c == ">":
            depth = max(0, depth - 1)
        elif c == "=" and depth == 0:
            break
        elif c.isspace():
            i += 1
            continue
        m = IDENT.match(part, i)
        if m:
            if depth == 0:
                last = (m.group(0), i)
            i = m.end()
            continue
        i += 1
    return last


def analyse(head, tail, is_struct_def, pdep=0):
    """Classify one file-scope statement.

    Returns ('skip'|'forward'|'prototype'|'data', payload) where payload for
    'data' is a list of (name, column, class, is_const) tuples.  `pdep` is the
    paren depth at which the statement started; a statement that opens inside
    an `enum X { ... }` (or any other paren-held list) is not file scope.
    """
    s = head.strip()
    toks = s.split()
    if not toks:
        return "skip", None
    if pdep > 0:
        return "skip", None
    if "typedef" in toks[:2]:
        return "skip", None             # a typedef names a type, not data
    if is_struct_def:
        # `struct X { ... } *y, tbl[4];` -- the fields are not file scope, the
        # trailing declarators are, and a `struct X *` is a (b) handle.
        rows = [(name, col, "b", False) for (name, col) in _tail_names(tail)]
        return ("data", rows) if rows else ("skip", None)
    if s.startswith("#"):
        return "skip", None             # a preprocessor line declares no data
    body, _has_static, has_const = strip_qualifiers(s)
    toks = body.split()
    if not toks:
        return "skip", None
    if toks[0] in HEAD_SKIP:
        return "skip", None
    if is_forward(body):
        return "forward", None
    if is_prototype(body):
        return "prototype", None
    eq = top_level_eq(body)
    decls = split_top(body if eq < 0 else body[:eq])
    spec = None
    rows = []
    for idx, part in enumerate(decls):
        got = _decl_name(part)
        if not got:
            continue
        name, col = got
        if idx == 0:
            spec = part[:col]
        rows.append((name, col, None, None))
    if not rows:
        return "skip", None
        # a known C type followed by nothing is a function body head
    klass = classify(spec or "")
    return "data", [(n, c, klass, has_const) for (n, c, _, _) in rows]


def _tail_names(tail):
    """Names declared after a struct body: `} *g_y, tbl[4];`.

    A `use TraitA, TraitB;` tail is a trait list, not a declarator list.
    """
    out = []
    tail = tail.strip()
    if not tail:
        return out
    if tail.split()[0] == "use":
        return out
    tail = tail.lstrip("*").strip()
    if not tail:
        return out
    eq = top_level_eq(tail)
    if eq >= 0:
        tail = tail[:eq]
    for part in split_top(tail):
        n = _decl_name(part)
        if n:
            out.append(n)
    return out


# --------------------------------------------------------------------------
# 4. classification, surface walk
# --------------------------------------------------------------------------
def classify(spec):
    """(a) value shape vs (b) singleton storage, from the type spelling.

    `struct X y` and `struct X *y` are (b); `union U *p` is (b) too.  A
    container of structs (`Vec<struct ct_mem2_arg> mem2_args`), a scalar, a
    `char *` / `int **` and an array are all (a).
    """
    s = " ".join(spec.split())
    toks = s.split()
    depth = 0
    core = []
    for c in s:
        if c == "<":
            depth += 1
        elif c == ">":
            depth = max(0, depth - 1)
        if c == "*":
            core.append("*" if depth == 0 else " ")
            continue
        core.append(c if depth == 0 else " ")
    core = " ".join("".join(core).split())
    head = core.split()[0] if core.split() else ""
    if head in ("struct", "union"):
        return "b"                      # struct value or struct * handle
    return "a"


def scan_text(src):
    """Every file-scope, non-const data definition of one source text."""
    code = preprocess(src)
    out = []
    for start, stmt, tail, pdep in statements(code):
        kind, rows = analyse(stmt, tail or "", tail is not None, pdep)
        if kind != "data":
            continue
        line = src.count("\n", 0, start) + 1
        for (name, col, klass, is_const) in rows:
            out.append({"line": line, "name": name, "class": klass,
                        "const": is_const})
    return out


def ct_files(root):
    """Every `.ct` unit on the scan surface, sorted, as repo-relative paths."""
    out = []
    for dirpath, dirnames, filenames in os.walk(os.path.join(root, SURFACE)):
        dirnames.sort()
        for fn in sorted(filenames):
            if fn.endswith(".ct"):
                out.append(os.path.relpath(os.path.join(dirpath, fn), root))
    return out


def scan_dir(root):
    rows = []
    for rel in ct_files(root):
        for r in scan_text(open(os.path.join(root, rel), encoding="utf-8",
                                errors="replace").read()):
            r["file"] = rel
            rows.append(r)
    return rows


# --------------------------------------------------------------------------
# 5. the audit unit: zero-field *Ns types that reach file-scope state
# --------------------------------------------------------------------------
def _structs(src):
    """{name: (line, [field_head...])} for every struct/union body."""
    code = preprocess(src)
    out = {}
    for start, stmt, tail, pdep in statements(code):
        if tail is None or pdep:
            continue
        toks = stmt.split()
        if not toks or toks[0] == "typedef":
            continue
        names = [t for t in toks if t not in QUALIFIERS]
        if len(names) < 2 or names[0] not in ("struct", "union"):
            continue
        name = names[1]
        fields = _field_heads(code, start)
        out[name] = (src.count("\n", 0, start) + 1, fields)
    return out


def _field_heads(code, start):
    """Statement heads directly inside the body that opens at/after `start`."""
    i = code.find("{", start)
    if i < 0:
        return []
    end = _match_brace(code, i)
    heads, j, cur = [], i + 1, None
    depth = 0
    while j < end - 1:
        c = code[j]
        if c == "{":
            depth += 1
        elif c == "}":
            depth = max(0, depth - 1)
        elif c == ";" and depth == 0:
            if cur is not None:
                heads.append(code[cur:j].strip())
            cur = None
        elif cur is None and not c.isspace():
            cur = j
        j += 1
    return [h for h in heads if h]


def impl_bodies(src):
    """[(target, [offsets])] for every `impl [<..>] T for X { ... }` block."""
    out = []
    code = preprocess(src)
    i = 0
    while True:
        m = re.compile(r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\b").search(src, i)
        if not m:
            break
        brace = code.find("{", m.end())
        if brace < 0:
            break
        head = " ".join(src[m.end():brace].split())
        body = code[brace + 1:_match_brace(code, brace) - 1]
        out.append((head, body))
        i = brace + 1
    return out


def ns_stateful_types(src):
    """`*Ns` types that are zero-field AND whose impl body names MUTABLE data.

    The reachability set is the unit's own file-scope mutable definitions
    (`(a)` + `(b)`, `const` tables excluded: reading a `const` table through a
    zero-field namespace is not hidden mutable state) plus every `g_*` name the
    unit mentions, which covers a definition another unit owns.  This is the
    audit unit only (D-117 E3) and it is ratcheted, never a substitute for
    the definition counts.
    """
    structs = _structs(src)
    rows = scan_text(src)
    defs = set(r["name"] for r in rows if not r["const"])
    # a `g_*` owned by another unit is reachable too; an immutable table of
    # this unit is not state (a namespace that only reads it is pure)
    defs |= set(re.findall(r"\bg_[A-Za-z0-9_]+", strip_comments(src)))
    const_here = set(r["name"] for r in rows if r["const"])
    hits = []
    for head, body in impl_bodies(src):
        toks = [t for t in re.split(r"[\s<\>,]+", head) if t]
        if not toks:
            continue
        target = toks[-1] if "for" in toks else toks[0]
        if not target.endswith("Ns") or target not in structs:
            continue
        fields = structs[target][1]
        if fields:
            continue                    # a field-bearing type is not zero-field
        used = set(re.findall(r"\b([A-Za-z_][A-Za-z0-9_]*)\b", body))
        if used & (defs - const_here):
            hits.append(target)
    return sorted(set(hits))


def count_ns_stateful(root):
    types = {}
    for rel in ct_files(root):
        for t in ns_stateful_types(open(os.path.join(root, rel),
                                        encoding="utf-8", errors="replace").read()):
            types.setdefault(t, set()).add(rel)
    return types


# --------------------------------------------------------------------------
# 6. baselines
# --------------------------------------------------------------------------
def read_baseline(root):
    path = os.path.join(root, BASELINE)
    out = {}
    if not os.path.isfile(path):
        return out
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) >= 2:
            out[parts[0]] = int(parts[1])
    return out


def write_baseline(root, values):
    path = os.path.join(root, BASELINE)
    head = subprocess.run(["git", "rev-parse", "--short", "HEAD"],
                          cwd=root, capture_output=True, text=True)
    rev = head.stdout.strip() if head.returncode == 0 else "unknown"
    lines = [
        "# DG-09 scope baseline (D-117 §快照仲裁; only-down ratchet).",
        "# unit=definition: one file-scope mutable data definition = 1.",
        "# a_mutable_defs is the exit target (0); the gate reports it and",
        "# ratchets it down meanwhile. b_mutable_defs and",
        "# ns_stateful_types only decrease. Raise = a new D (口径变更).",
        "# Regenerate with: python3 tools/check-dg09-scope.py --write-baseline",
        "#",
        "# key\tvalue\tunit\tnote",
    ]
    notes = {
        "a_mutable_defs": ("definition", "target 0; ratchet down (snapshot %s)" % rev),
        "b_mutable_defs": ("definition", "only down (snapshot %s)" % rev),
        "ns_stateful_types": ("type", "only down (snapshot %s)" % rev),
    }
    for key in ("a_mutable_defs", "b_mutable_defs", "ns_stateful_types"):
        unit, note = notes[key]
        lines.append("%s\t%d\t%s\t%s" % (key, values[key], unit, note))
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def read_register(root):
    path = os.path.join(root, REGISTER)
    rows = []
    if not os.path.isfile(path):
        return rows
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) >= 3:
            rows.append((parts[0], parts[1], parts[2]))
    return rows


def write_register(root, rows):
    path = os.path.join(root, REGISTER)
    head = subprocess.run(["git", "rev-parse", "--short", "HEAD"],
                          cwd=root, capture_output=True, text=True)
    rev = head.stdout.strip() if head.returncode == 0 else "unknown"
    out = [
        "# DG-09 (b) singleton storage register (D-117).",
        "# One row per (b) definition: file<TAB>line<TAB>name.",
        "# `--register` requires this set to equal the scan exactly: a missing",
        "# row and a stale row are both red. A (b) migration片 deletes its rows",
        "# in the same commit that removes the definitions.",
        "# Regenerate with: python3 tools/check-dg09-scope.py --write-baseline",
        "#",
        "# file\tline\tname\tsnapshot",
    ]
    for (f, ln, nm) in rows:
        out.append("%s\t%s\t%s\t%s" % (f, ln, nm, rev))
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out) + "\n")


# --------------------------------------------------------------------------
# 7. commands
# --------------------------------------------------------------------------
def counts(rows):
    a = [r for r in rows if r["class"] == "a" and not r["const"]]
    b = [r for r in rows if r["class"] == "b" and not r["const"]]
    c = [r for r in rows if r["const"]]
    return a, b, c


def cmd_class_a(root):
    rows = scan_rows(root)
    a, _, _ = counts(rows)
    files = sorted({r["file"] for r in a})
    print("dg09(a): a_mutable_defs=%d  (target 0)  files=%d [info]"
          % (len(a), len(files)))
    for r in a:
        print("  %s:%d  %s" % (r["file"], r["line"], r["name"]))
    base = read_baseline(root)
    if "a_mutable_defs" in base and len(a) > base["a_mutable_defs"]:
        print("dg09(a): VIOLATION a_mutable_defs=%d rose above baseline %d"
              % (len(a), base["a_mutable_defs"]))
        return 1
    if "a_mutable_defs" in base:
        print("dg09(a): ratchet ok (a=%d <= baseline=%d, remaining=%d)"
              % (len(a), base["a_mutable_defs"], len(a)))
    return 0 if len(a) == 0 else 1


def scan_rows(root):
    return scan_dir(root)


def cmd_class_b(root):
    rows = scan_rows(root)
    _, b, _ = counts(rows)
    types = count_ns_stateful(root)
    base = read_baseline(root)
    bad = []
    for key, got in (("b_mutable_defs", len(b)),
                     ("ns_stateful_types", len(types))):
        want = base.get(key)
        if want is None:
            bad.append("%s has no baseline row" % key)
        elif got > want:
            bad.append("%s=%d rose above baseline %d" % (key, got, want))
    print("dg09(b): b_mutable_defs=%d  baseline=%s  ns_stateful_types=%d  "
          "baseline=%s  files=%d [info]"
          % (len(b), base.get("b_mutable_defs", "-"), len(types),
             base.get("ns_stateful_types", "-"), len({r["file"] for r in b})))
    for msg in bad:
        print("dg09(b): VIOLATION " + msg)
    if bad:
        return 1
    print("dg09(b): ratchet ok")
    return 0


def cmd_ns_stateful(root):
    types = count_ns_stateful(root)
    print("dg09(ns-stateful): types=%d  files=%d"
          % (len(types), len({f for fs in types.values() for f in fs})))
    for t in sorted(types):
        print("  %s\t%s" % (t, ",".join(sorted(types[t]))))
    return 0


def cmd_register(root):
    rows = scan_rows(root)
    _, b, _ = counts(rows)
    scanned = sorted((r["file"], str(r["line"]), r["name"]) for r in b)
    registered = sorted(tuple(x) for x in read_register(root))
    missing = [r for r in scanned if r not in set(registered)]
    stale = [r for r in registered if r not in set(scanned)]
    print("dg09(b-register): rows=%d  scan=%d  diff=%d"
          % (len(registered), len(scanned), len(missing) + len(stale)))
    for r in missing:
        print("  missing (in scan, not registered): %s:%s %s" % r)
    for r in stale:
        print("  stale (registered, not in scan): %s:%s %s" % r)
    return 0 if not missing and not stale else 1


def cmd_report(root):
    rows = scan_rows(root)
    a, b, c = counts(rows)
    types = count_ns_stateful(root)
    files = len(ct_files(root))
    print("dg09-scope report  surface=%s/**/*.ct  files=%d" % (SURFACE, files))
    print("  definitions (mutable): %d" % (len(a) + len(b)))
    print("  (a) a_mutable_defs   : %d in %d file(s)"
          % (len(a), len({r["file"] for r in a})))
    print("  (b) b_mutable_defs   : %d in %d file(s)"
          % (len(b), len({r["file"] for r in b})))
    print("  const_tables (excluded): %d" % len(c))
    print("  ns_stateful_types    : %d in %d file(s)"
          % (len(types), len({f for fs in types.values() for f in fs})))
    print("  -- (a) --")
    for r in a:
        print("    %s:%d\t%s" % (r["file"], r["line"], r["name"]))
    print("  -- (b) per file --")
    per = {}
    for r in b:
        per.setdefault(r["file"], []).append(r)
    for f in sorted(per):
        print("    %-52s %d" % (f, len(per[f])))
    print("  -- ns_stateful_types --")
    for t in sorted(types):
        print("    %s" % t)
    return 0


# --------------------------------------------------------------------------
# 8. selftest: the defects the earlier scanners shipped
# --------------------------------------------------------------------------
FIXTURES = {}

FIXTURES["array_subscript"] = ("""
static struct Row g_tbl[CT_MAX];
static int g_idx[4];
""", {"g_tbl": "b", "g_idx": "a"})

FIXTURES["literal_braces"] = ("""
static void f(FILE *jf)
{
    fputs("{\\"warnings\\":[", jf);
    fputc('{', jf);
}
static struct Diag g_diag;
static int g_after;
""", {"g_diag": "b", "g_after": "a"})

FIXTURES["trait_impl_bodies"] = ("""
trait FooOps {
    int  run(void);
}
impl FooOps for Foo {
    static struct Foo g_in_impl;
    int run(void)
    {
        static int g_in_method;
        return 1;
    }
}
impl BarNs {
    pub static int  two(void) { return 2; }
}
pub struct Foo {
    int a;
} use FooOps;
static int g_outside;
""", {"g_outside": "a"})

FIXTURES["struct_body"] = ("""
struct PatCtx {
    int  lblk;
    int  kind;
    struct PatCtx *next;
}
static struct PatCtx g_pat;
""", {"g_pat": "b", "lblk": None, "kind": None, "next": None})

FIXTURES["prototype"] = ("""
static void put_json_parse(FILE *f, const char *s);
static int sb_raw_zero_init(struct OwnHost *self, int init);
int shell_header(void);
""", {})

FIXTURES["same_line_multi"] = ("""
static int g_a; static int g_b;
int g_c;
""", {"g_a": "a", "g_b": "a", "g_c": "a"})

FIXTURES["cross_line"] = ("""
static struct ParseSupport
    g_support;
static Vec<struct ct_mem2_arg>
    mem2_args;
""", {"g_support": "b", "mem2_args": "a"})

FIXTURES["const_table"] = ("""
static const struct DiagCodeRow g_diag_codes[] = {
    { 1, "x" },
    { 2, "y" },
};
static const char *g_unit_path = "";
""", {})

FIXTURES["forward_decl"] = ("""
struct StrPool;
impl StrPool {
    pub static struct StrPool *get(void)
    {
        static struct StrPool *pool;
        return pool;
    }
}
struct UnitCNameRow {
    const char *type;
};
static struct UnitCNameRow g_ct_cnames[CT_CNAME_MAX];
""", {"g_ct_cnames": "b", "pool": None})

FIXTURES["function_local_static"] = ("""
pub static struct StrPool *get(void)
{
    static struct StrPool *pool;
    static int g_guarded;
    return pool;
}
""", {"pool": None, "g_guarded": None})

FIXTURES["struct_pointer_is_b"] = ("""
/* struct by tag with the pointer is still (b) */
static struct ChkHost *g_chk;
static struct ChkHost g_chk_value;
static int g_scalar;
static char **g_iset;
static int *g_ilen;
""", {"g_chk": "b", "g_chk_value": "b", "g_scalar": "a",
      "g_iset": "a", "g_ilen": "a"})

FIXTURES["namespace_block"] = ("""
namespace ast;
import source::Intern;
""", {})

FIXTURES["typedef_and_static"] = ("""
typedef struct ct_mem2_arg {
    int caller;
} ct_mem2_arg;
static unsigned long g_hash;
""", {"ct_mem2_arg": None, "g_hash": "a"})


def selftest():
    """Pin every defect the battle found in the two earlier scanners."""
    failures = []

    def check(name, cond, detail=""):
        if not cond:
            failures.append("%s: %s" % (name, detail))

    for name in sorted(FIXTURES):
        src, want = FIXTURES[name]
        got = {r["name"]: r["class"] for r in scan_text(src)
               if not r["const"]}
        for key, klass in want.items():
            if klass is None:
                check(name, key not in got,
                      "expected %r to be out of scope, got %r"
                      % (key, got.get(key)))
            else:
                check(name, got.get(key) == klass,
                      "expected %r in (%s), got %r"
                      % (key, klass, got.get(key)))
        extra = set(got) - set(want)
        check(name, not extra, "unexpected definitions %s" % sorted(extra))

    # E6 (D-117): the exit criteria may name neither `ns_behavior` nor a file
    # count, and the tool never reads the naming table that feeds ns_behavior.
    here = open(__file__, encoding="utf-8").read()
    for fn in ("cmd_class_a", "cmd_class_b", "cmd_register"):
        body = here.split("def %s(" % fn, 1)[1].split("\ndef ", 1)[0]
        check("E6/" + fn, "ns_behavior" not in body,
              "%s mentions ns_behavior" % fn)
        # "files=N [info]" is a report field; no comparison may read it
        for line in body.splitlines():
            if "files=" in line and ("[info]" in line or "print" in line):
                continue
            check("E6/%s/files" % fn, "files=" not in line,
                  "%s compares on a file count" % fn)
    check("no_naming_table", "oo-type" + "-spec" not in here,
          "the tool reads the naming table that feeds ns_behavior")

    # ns_stateful_types: a zero-field Ns whose impl reads file data
    src = """
static struct Diag g_diag;
pub struct DiagNs {
}
impl DiagNs {
    pub static int  n(void)
    {
        return g_diag.nwarns;
    }
}
pub struct EmptyNs {
}
impl EmptyNs {
    pub static int  k(void) { return 1; }
}
pub struct HolderNs {
    int x;
}
impl HolderNs {
    pub static int  m(void) { return g_diag.nsem; }
}
"""
    got = ns_stateful_types(src)
    check("ns_stateful", got == ["DiagNs"], "got %r" % (got,))

    # the surface must still be readable and the numbers must be self-consistent
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if os.path.isdir(os.path.join(root, SURFACE)):
        rows = scan_dir(root)
        a, b, c = counts(rows)
        check("surface_scan", len(rows) == len(a) + len(b) + len(c),
              "classification is not a partition")
        names = [(r["file"], r["line"], r["name"]) for r in a + b]
        check("surface_unique", len(names) == len(set(names)),
              "the same definition is counted twice")

    if failures:
        for f in failures:
            print("check-dg09-scope selftest: FAIL: " + f)
        return 1
    print("check-dg09-scope selftest: ok (%d fixture group(s): array "
          "subscript, literal braces, trait/impl bodies, struct body, "
          "prototype, same-line multi, cross-line, const table, forward "
          "declaration, function-local static, struct pointer -> (b), "
          "namespace/import, typedef)" % len(FIXTURES))
    return 0


# --------------------------------------------------------------------------
# 9. main
# --------------------------------------------------------------------------
def main(argv=None):
    ap = argparse.ArgumentParser(
        description="DG-09 file-scope mutable state gate (D-117)")
    ap.add_argument("--root", default=None,
                    help="repository root (default: the tree holding this tool)")
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--class", dest="klass",
                   choices=["a", "b", "ns-stateful"])
    g.add_argument("--register", action="store_true")
    g.add_argument("--report", action="store_true")
    g.add_argument("--write-baseline", action="store_true")
    g.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    root = a.root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if not os.path.isdir(os.path.join(root, SURFACE)):
        print("check-dg09-scope: no %s under %s" % (SURFACE, root),
              file=sys.stderr)
        return 2
    if a.write_baseline:
        rows = scan_dir(root)
        aa, bb, _ = counts(rows)
        types = count_ns_stateful(root)
        write_baseline(root, {"a_mutable_defs": len(aa),
                              "b_mutable_defs": len(bb),
                              "ns_stateful_types": len(types)})
        write_register(root, sorted((r["file"], r["line"], r["name"])
                                    for r in bb))
        print("dg09: baseline written a_mutable_defs=%d b_mutable_defs=%d "
              "ns_stateful_types=%d" % (len(aa), len(bb), len(types)))
        return 0
    if a.klass == "a":
        return cmd_class_a(root)
    if a.klass == "b":
        return cmd_class_b(root)
    if a.klass == "ns-stateful":
        return cmd_ns_stateful(root)
    if a.register:
        return cmd_register(root)
    return cmd_report(root)


if __name__ == "__main__":
    sys.exit(main())
