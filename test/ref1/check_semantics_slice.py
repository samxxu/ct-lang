#!/usr/bin/env python3
"""check_semantics_slice.py - R3-4 fixture: the `semantics` slice exists.

W3 builds the `semantics` slice (roadmap §3 R3-4): `Memory` moves into
`selfhost/ct-ast/semantics/`, its diagnostic-path surface becomes an entry
(`mem_path` / `mem_set_path`) instead of a direct `->mem->path` field read, and
the slice imports neither `backend::emit` nor `backend::lir`.

  * `semantics/module.toml` declares `module = "semantics"`;
  * `semantics/Memory.h.ct` declares `Memory` in `namespace semantics;`;
  * no `import backend::emit` / `import backend::lir` under `semantics/`;
  * 0 `->mem->path` direct reads tree-wide; the entry pair is declared and
    actually used by the tree.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SEM = os.path.join(ROOT, "selfhost", "ct-ast", "semantics")


def tree_files(ext=".ct"):
    for dp, _dn, fn in os.walk(os.path.join(ROOT, "selfhost", "ct-ast")):
        for f in fn:
            if f.endswith(ext):
                yield os.path.join(dp, f)


def main():
    fails = []

    if not os.path.isdir(SEM):
        fails.append("selfhost/ct-ast/semantics/ does not exist")
        sem_units = []
    else:
        sem_units = sorted(f for f in os.listdir(SEM) if f.endswith(".ct"))
        if "Memory.h.ct" not in sem_units:
            fails.append("semantics/Memory.h.ct is missing")
        mt = os.path.join(SEM, "module.toml")
        if not os.path.isfile(mt):
            fails.append("semantics/module.toml is missing")
        else:
            text = open(mt, encoding="utf-8").read()
            if not re.search(r'^module\s*=\s*"semantics"\s*$', text, re.M):
                fails.append("semantics/module.toml does not declare module = semantics")
            owns = re.search(r'^owns\s*=\s*\[(.*?)\]', text, re.M | re.S)
            if not owns or "Memory.h.ct" not in owns.group(1):
                fails.append("semantics/module.toml does not own Memory.h.ct")

    mem = os.path.join(SEM, "Memory.h.ct")
    mem_text = open(mem, encoding="utf-8").read() if os.path.isfile(mem) else ""
    if mem_text:
        if not re.search(r'^namespace\s+semantics\s*;', mem_text, re.M):
            fails.append("semantics/Memory.h.ct is not in namespace semantics")
        if "pub struct Memory {" not in mem_text:
            fails.append("semantics/Memory.h.ct does not declare Memory")
        for entry in ("mem_path(", "mem_set_path("):
            if entry not in mem_text:
                fails.append("the %s entry is not declared" % entry)

    # boundary: the semantics slice never reaches the back end.
    for f in sem_units:
        text = open(os.path.join(SEM, f), encoding="utf-8").read()
        if re.search(r'^import\s+backend::(emit|lir)', text, re.M):
            fails.append("%s imports the back end" % f)

    # entry-ization: no direct diagnostic-path field read survives.
    direct = 0
    used = 0
    for f in tree_files():
        text = open(f, encoding="utf-8", errors="replace").read()
        direct += len(re.findall(r"->mem->path\b", text))
        used += len(re.findall(r"\bmem_(set_)?path\(", text))
    if direct:
        fails.append("%d direct ->mem->path field reads remain" % direct)
    if used < 2:
        fails.append("the mem_path/mem_set_path entries are not used (found %d)" % used)

    # R3-4 second slice: the rest of `Memory`'s storage is private too. Every
    # field read/write outside the unit goes through a `semantics::mem_*`
    # entry (the same shape `mem_path` set in the first slice).
    mem_entries = (
        "mem_arena", "mem_set_arena", "mem_sym", "mem_set_sym",
        "mem_in_builtin_layer", "mem_set_in_builtin_layer",
        "mem_own_decl", "mem_set_own_decl", "mem_nowner", "mem_set_nowner",
        "mem_own_kind", "mem_set_own_kind", "mem_own_var", "mem_set_own_var",
        "mem_own_base", "mem_set_own_base",
        "mem_leak_active", "mem_set_leak_active",
        "mem_leak_frame", "mem_set_leak_frame",
        "mem_leak_impl", "mem_set_leak_impl",
        "mem_ret_owned", "mem_set_ret_owned",
    )
    for name in mem_entries:
        if ("%s(" % name) not in mem_text:
            fails.append("the semantics::%s entry is not declared" % name)
    mem_fields = ("arena", "sym", "in_builtin_layer", "own_decl", "nowner",
                  "own_kind", "own_var", "own_base", "leak_active",
                  "leak_frame", "leak_impl", "ret_owned")
    field_reads = 0
    entry_calls = 0
    for f in tree_files():
        text = open(f, encoding="utf-8", errors="replace").read()
        field_reads += len(re.findall(r"\bmem->(?:%s)\b" % "|".join(mem_fields), text))
        entry_calls += len(re.findall(r"\bsemantics::mem_[a-z_]+\(", text))
    if field_reads:
        fails.append("%d direct mem-><field> reads remain" % field_reads)
    if entry_calls < 100:
        fails.append("only %d semantics::mem_* entry calls (expected >= 100)" % entry_calls)

    if fails:
        for f in fails:
            print("check_semantics_slice: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_semantics_slice: ok (semantics/%s; 0 direct mem->path reads; "
          "%d mem_path entry calls; 0 direct mem-><field> reads; "
          "%d mem_* entry calls)" % (",".join(sem_units) or "-", used, entry_calls))
    return 0


if __name__ == "__main__":
    sys.exit(main())
