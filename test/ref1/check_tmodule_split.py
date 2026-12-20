#!/usr/bin/env python3
"""check_tmodule_split.py - R4-2 fixture: `TModule` is split into records.

The W4 baseline `pub struct TModule` (tir/TModuleTypes.type.ct) carries
53 fields: 13 table pools (pointer/count/capacity triples), a file table, ten
coverage counters and the TGraph.  R4-2 (roadmap §2.3 / §3) turns the storage
into records and leaves `TModule` a thin composition, so that:

  * R4-2a moves the coverage counters into `TirStats` and the file table into
    `TirFiles` (`TModule` 53 -> 42 fields, two links);
  * R4-2b moves the thirteen pools into `TirPools` / `TirBody` / `TirAdt`
    (`TModule` <= 15 fields, six links);
  * every baseline leaf field survives exactly once across the records -- a
    field dropped or duplicated on the way is red;
  * no consumer reads a `TModule` field directly: the old `m->field` and
    `self->field` spellings are gone, replaced by the `tmod_*` entries.

`--slice a` judges only the stats/files split, `--slice b` adds the pools.

Exit: 0 pass, 1 a failed assertion.
"""

import argparse
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 15

# Baseline leaf fields, in declaration order (W4 start, e65f70f27).
POOLS = [
    "units", "nunits", "ucap",
    "decls", "ndecls", "dcap",
    "types", "ntypes", "tcap",
    "exprs", "nexprs", "ecap",
    "stmts", "nstmts", "scap",
]
BODY = [
    "scopes", "nscopes", "sccap",
    "vars", "nvars", "vcap",
    "cleanups", "ncleanups", "ccap",
    "insts", "ninsts", "icap",
    "members", "nmembers", "mcap",
]
ADT = [
    "structs", "nstructs", "stcap",
    "adts", "nadts", "adcap",
    "roots", "nroots", "rcap",
]
FILES = ["files", "nfiles", "fcap"]
STATS = [
    "stat_fallback_type", "stat_unknown_target", "stat_void_expr",
    "stat_raw_expr", "stat_units_seen", "stat_exprs_seen", "stat_stmts_seen",
    "stat_scopes_seen", "stat_cleanups_seen", "stat_ms",
]
ORIGINAL = POOLS + BODY + ADT + FILES + STATS + ["graph"]

# After R4-2b `TModule` is a composition of six records.
LINKS_B = {
    "pools": "TirPools",
    "body": "TirBody",
    "adt": "TirAdt",
    "files": "TirFiles",
    "stats": "TirStats",
    "graph": "TGraph",
}


def struct_fields(unit, name):
    """Declared field names of one struct (module_check's scanner, names only)."""
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = mc.STRUCT_RE.match(line)
        if not m or m.group(3) != name:
            continue
        depth = line.count("{") - line.count("}")
        out = []
        for body in lines[i + 1:]:
            if depth == 0:
                break
            if depth == 1 and mc.FIELD_RE.match(body):
                decl = body.strip().rstrip(";")
                if "[" in decl:
                    mm = re.match(r".*?([A-Za-z_]\w*)\s*\[", decl)
                else:
                    ids = re.findall(r"[A-Za-z_]\w*", decl)
                    mm = re.search(r"([A-Za-z_]\w*)$", ids[-1]) if ids else None
                if mm:
                    out.append(mm.group(1))
            depth += body.count("{") - body.count("}")
        return out
    return []


def find_struct(units, name):
    """Return (unit, fields, is_pub) for one struct declaration."""
    for u in units:
        for line in u.code.splitlines():
            m = mc.STRUCT_RE.match(line)
            if m and m.group(3) == name:
                return u, struct_fields(u, name), bool(m.group(1))
    return None, None, False


def is_link(unit, link, record):
    return re.search(r"\bstruct\s+%s\s+%s\b" % (re.escape(record),
                                               re.escape(link)),
                     unit.code) is not None


def tmodule_impl_unit(units):
    for u in units:
        if u.rel.endswith(os.path.join("tir", "TModule.type.ct")):
            return u
    return None


def has_entry(units, name):
    """The `pub struct <Record> *<entry>(struct TModule *self)` declaration."""
    unit = tmodule_impl_unit(units)
    if unit is None:
        return False
    # R4-2 defined the entries as free functions; REF-3c O7.4 moved the six
    # record accessors onto `ct_TmodLinks` as static methods, so accept both
    # spellings (the shape assertion, not the semantics, follows the unit).
    pat = re.compile(r"^\s*(?:pub\s+)?static\s+struct\s+(\w+)\s+\*\s*%s"
                     r"\s*\(\s*struct\s+TModule\s+\*" % re.escape(name),
                     re.M)
    m = pat.search(unit.code)
    return m is not None


def direct_reads(units, fields):
    """Occurrences of a baseline field reached through a `TModule` receiver.

    `m` and `self` are the only two spellings the tree used; `tb->m` and
    `w->m` end in the same receiver.  A record access after the split is
    `self->pools.decls` (not matched) and an entry call is `tmod_pools(m)->decls`
    (not matched), so a hit is a real direct read.
    """
    names = "|".join(re.escape(f) for f in fields)
    plain = re.compile(r"(?<![A-Za-z0-9_>.])m\s*->\s*(%s)\b(?![.\w])" % names)
    chain = re.compile(r"[A-Za-z_]\w*(?:->[A-Za-z_]\w*)*->m\s*->\s*(%s)\b(?![.\w])"
                       % names)
    selfread = re.compile(r"\bself\s*->\s*(%s)\b(?![.\w])" % names)
    hits = []
    for u in units:
        # `build/AmalgamWriter.h.ct` names its merge context `m`; that `m` is
        # a `ct_amal_merge` with a `decls` list of its own, not a TModule.
        if u.rel.endswith(os.path.join("build", "AmalgamWriter.h.ct")):
            continue
        for m in plain.finditer(u.code):
            line = u.code.splitlines()[u.code.count("\n", 0, m.start())]
            if re.match(r"\s*return\s+&\w+(?:->\w+)*;\s*$", line):
                continue  # a record-link accessor owns its link
            hits.append("%s: m->%s" % (u.rel, m.group(1)))
        for m in chain.finditer(u.code):
            hits.append("%s: ...->m->%s" % (u.rel, m.group(1)))
        if u.rel.endswith(os.path.join("tir", "TModule.type.ct")):
            for m in selfread.finditer(u.code):
                # The accessors themselves own the link: `&self->files` /
                # `&self->graph` is an address, not a field read.
                if m.start() > 0 and u.code[m.start() - 1] == "&":
                    continue
                line = u.code.splitlines()[u.code.count("\n", 0, m.start())]
                if re.match(r"\s*return\s+&\w+(?:->\w+)*;\s*$", line):
                    continue
                hits.append("%s: self->%s" % (u.rel, m.group(1)))
    return hits


def judge_slice_a(units, fails):
    mod_unit, mod_fields, mod_pub = find_struct(units, "TModule")
    if mod_unit is None:
        fails.append("TModule is not declared in the tree")
        return
    if not mod_pub:
        fails.append("TModule is not `pub struct` (the module model stays public)")

    stats_unit, stats_fields, _ = find_struct(units, "TirStats")
    files_unit, files_fields, _ = find_struct(units, "TirFiles")
    if stats_unit is None:
        fails.append("TirStats is not declared")
    elif sorted(stats_fields) != sorted(STATS):
        fails.append("TirStats fields %s != baseline stats %s"
                     % (" ".join(stats_fields), " ".join(STATS)))
    if files_unit is None:
        fails.append("TirFiles is not declared")
    elif sorted(files_fields) != sorted(FILES):
        fails.append("TirFiles fields %s != baseline files %s"
                     % (" ".join(files_fields), " ".join(FILES)))

    if len(mod_fields) > 42:
        fails.append("TModule has %d fields (R4-2a cap 42)" % len(mod_fields))
    if "stats" not in mod_fields or not is_link(mod_unit, "stats", "TirStats"):
        fails.append("TModule has no `struct TirStats stats` link")
    if "files" not in mod_fields or not is_link(mod_unit, "files", "TirFiles"):
        fails.append("TModule has no `struct TirFiles files` link")

    if stats_unit is not None and not has_entry(units, "tmod_stats"):
        fails.append("tmod_stats entry is missing from TModule.type.ct")
    if files_unit is not None and not has_entry(units, "tmod_files"):
        fails.append("tmod_files entry is missing from TModule.type.ct")

    hits = direct_reads(units, STATS + FILES)
    if hits:
        fails.append("%d direct TModule stats/files reads remain (e.g. %s)"
                     % (len(hits), hits[0]))


def judge_slice_b(units, fails):
    mod_unit, mod_fields, _ = find_struct(units, "TModule")
    if mod_unit is None:
        fails.append("TModule is not declared in the tree")
        return
    if len(mod_fields) > CAP:
        fails.append("TModule has %d fields (cap %d)" % (len(mod_fields), CAP))
    if sorted(mod_fields) != sorted(LINKS_B):
        fails.append("TModule fields %s != composition %s"
                     % (" ".join(mod_fields), " ".join(sorted(LINKS_B))))
    for link, record in LINKS_B.items():
        if link not in mod_fields:
            continue
        if not is_link(mod_unit, link, record):
            fails.append("TModule.%s is not a `struct %s`" % (link, record))

    for name, want in (("TirPools", POOLS), ("TirBody", BODY), ("TirAdt", ADT)):
        unit, fields, _ = find_struct(units, name)
        if unit is None:
            fails.append("%s is not declared" % name)
        elif sorted(fields) != sorted(want):
            fails.append("%s fields %s != baseline %s"
                         % (name, " ".join(fields), " ".join(want)))
        if unit is not None and not has_entry(units, "tmod_" + name[3:].lower()):
            fails.append("tmod_%s entry is missing from TModule.type.ct"
                         % name[3:].lower())

    # Every baseline leaf survives exactly once across the records, none
    # remains on TModule.
    have = []
    for name in ("TirPools", "TirBody", "TirAdt", "TirFiles", "TirStats"):
        _, fields, _ = find_struct(units, name)
        have.extend(fields or [])
    # `graph` is a single value, not a pool triple: it stays a `TModule` link.
    missing = [f for f in ORIGINAL if f not in have and f != "graph"]
    extra = [f for f in have if f not in ORIGINAL]
    dup = sorted({f for f in have if have.count(f) > 1})
    if missing:
        fails.append("%d baseline fields are gone: %s"
                     % (len(missing), " ".join(missing)))
    if extra:
        fails.append("%d fields were not in baseline TModule: %s"
                     % (len(extra), " ".join(extra)))
    if dup:
        fails.append("fields declared more than once: %s" % " ".join(dup))

    hits = direct_reads(units, ORIGINAL)
    if hits:
        fails.append("%d direct TModule field reads remain (e.g. %s)"
                     % (len(hits), hits[0]))


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--slice", choices=["a", "b", "all"], default="all")
    args = ap.parse_args(argv)
    root = os.path.join(HERE, "..", "..")
    units = mc.scan_units(root)
    fails = []
    if args.slice in ("a", "all"):
        judge_slice_a(units, fails)
    if args.slice in ("b", "all"):
        judge_slice_b(units, fails)
    if fails:
        for f in fails:
            print("check_tmodule_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    if args.slice == "a":
        print("check_tmodule_split: ok (R4-2a: TirStats %d + TirFiles %d, "
              "TModule 42, 0 direct reads)"
              % (len(STATS), len(FILES)))
    else:
        print("check_tmodule_split: ok (R4-2b: TModule 6 <= %d; records "
              "%d/%d/%d/%d/%d; %d fields preserved; 0 direct reads)"
              % (CAP, len(POOLS), len(BODY), len(ADT), len(FILES),
                 len(STATS), len(ORIGINAL)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
