#!/usr/bin/env python3
"""D-033 / Q-7: the emitter spelling paths read LModulePlan rows, not `Symbols`.

The three paths that used to spell their C text from the symbol table (the ABI
header, the ADT lifecycle definitions, the mapping prologues) must read the
`LSpellRow` table the module layer fills (`backend/lir/LModule.h.ct`).  This
probe extracts each named function body from the real source and asserts that
none of its frozen forbidden tokens occurs.  A new helper on one of these paths
has to be added to `FUNCS` below, so growing the scope is a visible change.

The function name list and the forbidden-token table are frozen by
docs/decisions/D-033.md section 4.2.  `--selftest` proves the probe can fail: it
copies the real source to a temporary tree, injects one `self->sym->` line into
`emit_map_prologues`, and requires a non-zero verdict; the pristine copy must be
clean.

Usage:
    python3 test/ir/emit_plan_only.py [<repo-root>]
    python3 test/ir/emit_plan_only.py --selftest [<repo-root>]
"""
import os
import re
import shutil
import sys
import tempfile

EMIT_HEADER = "selfhost/ct-ast/backend/emit/EmitHeader.h.ct"
EMIT_SHELL = "selfhost/ct-ast/backend/emit/EmitShell.h.ct"

# function -> (file, forbidden tokens). The tokens are matched as whole words
# (`_` counts as a word character), so `adt_owns` does not match
# `ct_adt_owns`; `->arena` and `self->units` are matched literally.
FUNCS = [
    ("write_abi_header", EMIT_HEADER,
     ["sym->", "self->sym", "fn_at", "fn_ptype", "fn_pann"]),
    ("emit_adt_life_defs", EMIT_SHELL,
     ["sym->", "frontend::sym::", "ct_adts", "adt_owns", "adt_own_kind",
      "sb_life_prefix_text", "adt_base_type_text"]),
    ("adt_emit_variant_life", EMIT_SHELL,
     ["sym->", "frontend::sym::", "ct_adts", "adt_owns", "adt_own_kind",
      "sb_life_prefix_text", "adt_base_type_text"]),
    ("adt_own_kind_variant", EMIT_SHELL,
     ["sym->", "frontend::sym::", "ct_adts", "adt_owns", "adt_own_kind",
      "sb_life_prefix_text", "adt_base_type_text"]),
    ("emit_map_prologues", EMIT_SHELL,
     ["sym->", "frontend::sym::", "self->units", "e->units", "->arena",
      "N_PP"]),
]


def strip_literals(text):
    """Blank comments and string/char literals, preserving length and lines."""
    out = list(text)
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            while i < n and text[i] != "\n":
                out[i] = " "
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            out[i] = out[i + 1] = " "
            i += 2
            while i < n and not (text[i] == "*" and i + 1 < n and text[i + 1] == "/"):
                if text[i] != "\n":
                    out[i] = " "
                i += 1
            if i < n:
                out[i] = " "
                if i + 1 < n:
                    out[i + 1] = " "
                i += 2
            continue
        if c in "\"'":
            quote = c
            out[i] = " "
            i += 1
            while i < n:
                if text[i] == "\\":
                    out[i] = " "
                    if i + 1 < n and text[i + 1] != "\n":
                        out[i + 1] = " "
                    i += 2
                    continue
                if text[i] == quote:
                    out[i] = " "
                    i += 1
                    break
                if text[i] != "\n":
                    out[i] = " "
                i += 1
            continue
        i += 1
    return "".join(out)


def find_func_body(stripped, name):
    """Return (start, end) of the `{...}` definition body of `name`, or None."""
    pat = re.compile(r"(?:^|\n)[ \t]*(?:pub[ \t]+)?int[ \t]+" + re.escape(name)
                     + r"[ \t]*\(")
    for m in pat.finditer(stripped):
        i = m.end() - 1
        depth = 0
        while i < len(stripped):
            if stripped[i] == "(":
                depth += 1
            elif stripped[i] == ")":
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
        while i < len(stripped) and stripped[i] in " \t\r\n":
            i += 1
        if i >= len(stripped) or stripped[i] != "{":
            continue
        start = i
        depth = 0
        while i < len(stripped):
            if stripped[i] == "{":
                depth += 1
            elif stripped[i] == "}":
                depth -= 1
                if depth == 0:
                    return start, i + 1
            i += 1
    return None


def check_file(root, rel, wanted):
    """Check the wanted {name: [tokens]} functions in one source file."""
    path = os.path.join(root, rel)
    try:
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
    except OSError as exc:
        return [("%s: cannot read: %s" % (rel, exc), 0)]
    stripped = strip_literals(text)
    problems = []
    for name, tokens in wanted.items():
        span = find_func_body(stripped, name)
        if span is None:
            problems.append(("%s: function %s not found (the frozen list must "
                             "be updated in the same change)" % (rel, name), 0))
            continue
        body = stripped[span[0]:span[1]]
        for tok in tokens:
            pat = re.compile(r"(?<![A-Za-z0-9_])" + re.escape(tok)
                             + ("" if tok[-1] in ">*-" else r"(?![A-Za-z0-9_])"))
            hits = list(pat.finditer(body))
            if hits:
                line = text.count("\n", 0, span[0] + hits[0].start()) + 1
                problems.append(("%s:%d: %s: %s x%d"
                                 % (rel, line, name, tok, len(hits)), len(hits)))
    return problems


def check_root(root, funcs=None):
    by_file = {}
    for name, rel, tokens in (funcs or FUNCS):
        by_file.setdefault(rel, {})[name] = tokens
    problems = []
    for rel in sorted(by_file):
        problems.extend(check_file(root, rel, by_file[rel]))
    return problems


def run_check(root):
    problems = check_root(root)
    if problems:
        for msg, _count in problems:
            print("FAIL emit_plan_only: " + msg, file=sys.stderr)
        print("emit_plan_only: FAIL (%d forbidden token group(s) on the "
              "spelling paths)" % len(problems), file=sys.stderr)
        return 1
    print("emit_plan_only: OK (%d frozen functions, 0 forbidden tokens)"
          % len(FUNCS))
    return 0


def selftest(root):
    real = os.path.join(root, EMIT_SHELL)
    with open(real, encoding="utf-8") as fh:
        text = fh.read()
    stripped = strip_literals(text)
    span = find_func_body(stripped, "emit_map_prologues")
    if span is None:
        print("emit_plan_only selftest: FAIL (emit_map_prologues not found)",
              file=sys.stderr)
        return 1
    work = tempfile.mkdtemp(prefix="emitplan.")
    try:
        rel = EMIT_SHELL
        dst = os.path.join(work, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        # pristine copy: the real function must already be clean
        shutil.copyfile(real, dst)
        want = [("emit_map_prologues", EMIT_SHELL,
                 FUNCS[-1][2])]
        clean = check_root(work, want)
        if clean:
            print("emit_plan_only selftest: FAIL (the pristine copy is not "
                  "clean: %s)" % clean[0][0], file=sys.stderr)
            return 1
        # injected copy: one `self->sym->` line inside the body must be caught
        injected = (text[:span[0] + 1] + "\n    self->sym->fn_at(0);"
                    + text[span[0] + 1:])
        with open(dst, "w", encoding="utf-8") as fh:
            fh.write(injected)
        dirty = check_root(work, want)
        if not dirty:
            print("emit_plan_only selftest: FAIL (the injected self->sym-> "
                  "was not caught)", file=sys.stderr)
            return 1
        print("emit_plan_only selftest: OK (one injected self->sym-> is red: "
              "%s)" % dirty[0][0])
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main(argv):
    args = [a for a in argv[1:] if a != "--selftest"]
    selftest_flag = len(args) != len(argv) - 1
    here = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    root = args[0] if args else here
    if selftest_flag:
        return selftest(root)
    return run_check(root)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
