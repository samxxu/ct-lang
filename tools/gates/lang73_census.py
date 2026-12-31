#!/usr/bin/env python3
"""LANG-73 census: classify every `.h.ct` unit for the migration split.

D-36 asks for a per-file verdict over the 128 `.h.ct` units --
`pure-type / has-single-impl-trait / has-multi-impl-trait / mixed` -- plus a
split-line suggestion, and says the census calibrates the migration segments
(it is a hard prerequisite for the 02-09 batch).

The classification is mechanical and reads only the unit's own text:

    pure-type             no `impl ... for ...` block at all: the unit declares
                          types (and possibly namespace functions) only.
    has-single-impl-trait exactly one trait impl.
    has-multi-impl-trait  two or more trait impls.
    mixed                 has trait impls AND its own `struct`/`enum` type
                          declarations -- the case that needs a split decision,
                          because the type and its trait behaviour would go to
                          different targets.

`impl Foo {` (inherent methods) and `impl Ns {` (namespace) are NOT trait impls
and deliberately do not count; classifying on them would put nearly every unit
in the same bucket.

Usage:
    census.py                 # table to stdout
    census.py --tsv           # tab-separated, for diffing
    census.py --summary       # counts per class and per segment
    census.py --check-expected  # compare against the recorded file

Exit: 0 always for a plain report; `--check-expected` exits 1 on drift.
"""
import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "selfhost", "ct-ast")
EXPECTED = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                        "lang73-census.tsv")

# `impl Trait for Type {` -- a trait implementation.
TRAIT_IMPL_RE = re.compile(r"^\s*impl\s+([A-Za-z_][A-Za-z0-9_]*)\s+for\s+([A-Za-z_][A-Za-z0-9_]*)")
# `impl Foo {` / `impl Ns {` -- inherent or namespace block, not a trait impl.
INHERENT_IMPL_RE = re.compile(r"^\s*(?:impl|methods)\s+([A-Za-z_][A-Za-z0-9_]*)\s*\{")
# Type declarations owned by this unit. Column-0 only: an indented `struct
# stat st;` is a LOCAL VARIABLE, not a type the unit owns, and counting those
# put 47 units into `mixed` on the first run of this tool.
TYPE_DECL_RE = re.compile(r"^(?:pub\s+)?(?:struct|enum)\s+([A-Za-z_][A-Za-z0-9_]*)")
TRAIT_DECL_RE = re.compile(r"^\s*(?:pub\s+)?trait\s+([A-Za-z_][A-Za-z0-9_]*)")


def strip_comments(text):
    """Drop block and line comments so commented-out code is not counted."""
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
    return "\n".join(out)


def classify(path):
    """Return (class, trait_impls, types, traits, lines, note)."""
    with open(path, "r", encoding="utf-8") as f:
        raw = f.read()
    text = strip_comments(raw)
    trait_impls = []
    inherent = []
    types = []
    traits = []
    for line in text.splitlines():
        m = TRAIT_IMPL_RE.match(line)
        if m:
            trait_impls.append("%s for %s" % (m.group(1), m.group(2)))
            continue
        m = INHERENT_IMPL_RE.match(line)
        if m:
            inherent.append(m.group(1))
            continue
        m = TYPE_DECL_RE.match(line)
        if m:
            types.append(m.group(1))
            continue
        m = TRAIT_DECL_RE.match(line)
        if m:
            traits.append(m.group(1))

    # How many DISTINCT traits in this unit are implemented more than once?
    # That -- not the total impl count -- is what D-36 counts: "多实现 trait".
    # Symbols.type.ct has 17 impls but 16 traits, 15 of them singly implemented,
    # so by the rule it needs almost no splitting. Counting impls per FILE put
    # it in `split` wrongly; the planning-line survey caught this.
    per_trait = {}
    for spec in trait_impls:
        name = spec.split(" for ")[0]
        per_trait[name] = per_trait.get(name, 0) + 1
    multi_impl_traits = sum(1 for v in per_trait.values() if v > 1)

    n = len(trait_impls)
    if n == 0:
        cls = "pure-type"
        note = ""
    elif len(types) == 0:
        cls = "has-single-impl-trait" if n == 1 else "has-multi-impl-trait"
        note = ""
    else:
        # Trait impls AND its own types: the split decision this census exists
        # to surface.
        cls = "mixed"
        note = "own types %s with %d trait impl(s)" % (",".join(types), n)

    return cls, trait_impls, types, traits, raw.count("\n") + 1, note, multi_impl_traits


def target_of(cls, multi_impl_traits, own_types, trait_decls=0):
    """D-36 ②: where the unit lands after migration.

    D-36 counts **traits implemented more than once**, not impl blocks in a
    file. `symbols/Symbols.type.ct` has 17 impls across 16 traits -- 15 singly
    implemented -- so by the rule it splits almost nothing. Counting per file
    put it (and 14 others) in `split` wrongly; the planning line's 2026-12-17
    survey (174/175 traits singly implemented) caught it.

    What moves, per battle `lang73-multi-impl-meaning` ruling 2: the **trait
    declarations** go to `.trait.ct`; `impl T for X` and the type declarations
    stay in `.type.ct`. The compiler allows no `impl` in a `.trait.ct`
    (Parser.h.ct: "a .trait.ct unit may only declare traits") and only forbids
    free functions in `.type.ct`, so implementations cannot move at all.
    """
    if multi_impl_traits == 0:
        # Nothing to split out. Either the unit has no traits at all, or every
        # trait it implements is implemented exactly once -- D-36 keeps those
        # inline with the hosting type.
        return "type-only" if trait_decls else "type-only-impls"
    return "split-trait"


def segment_of(rel):
    """Migration segment from D-36: 1 = leaves, 2 = middle, 3 = upper."""
    top = rel.split(os.sep)[0]
    if top in ("lex", "diag", "ast", "symbols", "cli"):
        return 1
    if top in ("source", "pkg", "build", "tir", "lir"):
        return 2
    if top in ("program", "semantics", "emit", "grammar"):
        return 3
    return 0


def collect():
    rows = []
    for dirpath, _dirnames, filenames in os.walk(SRC):
        for fn in sorted(filenames):
            if not fn.endswith(".h.ct"):
                continue
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, SRC)
            cls, impls, types, traits, lines, note, multi = classify(path)
            rows.append({
                "target": target_of(cls, multi, len(types), len(traits)),
                "multi_impl_traits": multi,
                "path": rel.replace(os.sep, "/"),
                "class": cls,
                "segment": segment_of(rel),
                "trait_impls": len(impls),
                "own_types": len(types),
                "lines": lines,
                "note": note,
                "impl_detail": ";".join(impls),
            })
    rows.sort(key=lambda r: (r["segment"], r["class"], r["path"]))
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tsv", action="store_true", help="tab-separated output")
    ap.add_argument("--summary", action="store_true", help="counts only")
    ap.add_argument("--write-expected", action="store_true",
                    help="write the recorded table to tools/lang73-census.tsv")
    ap.add_argument("--check-expected", action="store_true",
                    help="fail if the census drifted from the recorded table")
    ap.add_argument("--segment", type=int, choices=(0, 1, 2, 3),
                    help="only units in this migration segment")
    ap.add_argument("--class-of", dest="filter_class",
                    choices=("pure-type", "has-single-impl-trait",
                             "has-multi-impl-trait", "mixed"),
                    help="only units in this class")
    ap.add_argument("--progress", action="store_true",
                    help="LANG-73 migration progress: units per suffix")
    ap.add_argument("--by-target", dest="by_target", action="store_true",
                    help="group by migration target (.type.ct only vs split)")
    ap.add_argument("--batch", action="store_true",
                    help="per-segment work order for the migration batches")
    args = ap.parse_args()

    rows = collect()
    if not rows:
        print("census: no .h.ct units found under %s" % SRC, file=sys.stderr)
        return 1

    tsv_lines = ["path\tclass\tsegment\ttrait_impls\town_types\tlines\timpl_detail"]
    for r in rows:
        tsv_lines.append("\t".join(str(r[k]) for k in
                                   ("path", "class", "segment", "trait_impls",
                                    "own_types", "lines", "impl_detail")))
    tsv = "\n".join(tsv_lines) + "\n"

    if args.write_expected:
        with open(EXPECTED, "w", encoding="utf-8") as f:
            f.write(tsv)
        print("census: wrote %d rows to %s" % (len(rows), EXPECTED))
        return 0

    if args.check_expected:
        if not os.path.exists(EXPECTED):
            print("census: %s missing (run --write-expected)" % EXPECTED,
                  file=sys.stderr)
            return 1
        old = open(EXPECTED, encoding="utf-8").read()
        if old == tsv:
            print("census: matches the recorded table (%d rows)" % len(rows))
            return 0
        old_lines = old.splitlines()
        new_lines = tsv.splitlines()
        import difflib
        diff = list(difflib.unified_diff(old_lines, new_lines,
                                         "recorded", "current", lineterm=""))
        print("census: DRIFT against %s" % EXPECTED, file=sys.stderr)
        for line in diff[:20]:
            print("  " + line, file=sys.stderr)
        print("  (%d line(s) differ)" % len(diff), file=sys.stderr)
        return 1

    if args.summary:
        by_class = {}
        by_segment = {}
        for r in rows:
            by_class[r["class"]] = by_class.get(r["class"], 0) + 1
            by_segment[r["segment"]] = by_segment.get(r["segment"], 0) + 1
        print("units: %d" % len(rows))
        print("\nby class:")
        for cls in ("pure-type", "has-single-impl-trait",
                    "has-multi-impl-trait", "mixed"):
            print("  %-22s %3d" % (cls, by_class.get(cls, 0)))
        print("\nby migration segment (D-36):")
        for seg, name in ((1, "leaves"), (2, "middle"), (3, "upper")):
            print("  segment %d (%-7s) %3d" % (seg, name, by_segment.get(seg, 0)))
        if by_segment.get(0):
            print("  unclassified        %3d" % by_segment[0])
        mixed = [r for r in rows if r["class"] == "mixed"]
        print("\nmixed units (need a split decision): %d" % len(mixed))
        for r in mixed[:10]:
            print("  %-46s %s" % (r["path"], r["note"]))
        if len(mixed) > 10:
            print("  ... and %d more" % (len(mixed) - 10))
        return 0

    if args.progress:
        # The census proper only classifies `.h.ct` (the units still to
        # migrate). This view answers the other question the migration needs:
        # how far along is it -- how many units already carry a new suffix.
        import glob as _glob
        counts = {}
        for suf in (".h.ct", ".type.ct", ".trait.ct", ".m.ct"):
            counts[suf] = len(_glob.glob(os.path.join(SRC, "**", "*" + suf),
                                         recursive=True))
        total = sum(counts.values())
        print("LANG-73 migration progress under %s:" % os.path.relpath(SRC, ROOT))
        for suf, n in counts.items():
            print("  %-11s %3d" % (suf, n))
        print("  %-11s %3d" % ("total", total))
        print()
        remaining = counts[".h.ct"]
        print("  still to migrate (.h.ct): %d" % remaining)
        if remaining == 0:
            print("  D-36 closeout target reached (128 归零)")
        return 0

    if args.by_target:
        splits = [r for r in rows if r["target"] == "split-trait"]
        renames = [r for r in rows if r["target"] == "type-only"]
        impl_only = [r for r in rows if r["target"] == "type-only-impls"]
        print("D-36 target split over %d unit(s):" % len(rows))
        print("  rename only (.type.ct)        %3d" % len(renames))
        print("  rename only, impls no decl    %3d  (several impls, none declared here)" % len(impl_only))
        print("  split (.type.ct+.trait)       %3d" % len(splits))
        print()
        print("units that must split a .trait.ct:")
        for r in sorted(splits, key=lambda x: -x["multi_impl_traits"]):
            print("  seg%d %-40s multi-impl trait(s)=%-2d impls=%-2d types=%-3d %d lines"
                  % (r["segment"], r["path"], r["multi_impl_traits"],
                     r["trait_impls"], r["own_types"], r["lines"]))
        return 0

    if args.batch:
        # The migration works one segment at a time; this prints the order plus
        # the two numbers that decide whether a unit is a small edit or a
        # project of its own.
        for seg, name in ((1, "leaves (02-16～20)"),
                          (2, "middle (02-23～27)"),
                          (3, "upper  (03-02～05)")):
            rows_seg = [r for r in rows if r["segment"] == seg]
            if not rows_seg:
                continue
            total_lines = sum(r["lines"] for r in rows_seg)
            mixed = [r for r in rows_seg if r["class"] == "mixed"]
            print("\n=== segment %d: %s — %d unit(s), %d line(s), %d mixed"
                  % (seg, name, len(rows_seg), total_lines, len(mixed)))
            for r in sorted(rows_seg, key=lambda x: -x["lines"]):
                share = (r["lines"] * 100.0 / total_lines) if total_lines else 0
                flag = "  <-- largest" if r["lines"] > total_lines * 0.3 else ""
                print("  %-44s %5d lines %5.1f%% %-20s impl=%-2d%s"
                      % (r["path"], r["lines"], share, r["class"],
                         r["trait_impls"], flag))
        return 0

    if args.segment is not None:
        rows = [r for r in rows if r["segment"] == args.segment]
    if args.filter_class:
        rows = [r for r in rows if r["class"] == args.filter_class]

    if args.tsv:
        out_lines = ["path\tclass\tsegment\ttrait_impls\town_types\tlines\timpl_detail"]
        for r in rows:
            out_lines.append("\t".join(str(r[k]) for k in
                                        ("path", "class", "segment", "trait_impls",
                                         "own_types", "lines", "impl_detail")))
        sys.stdout.write("\n".join(out_lines) + "\n")
        return 0

    print("%-48s %-22s %s %4s %4s" % ("path", "class", "seg", "impl", "type"))
    for r in rows:
        print("%-48s %-22s %3d %4d %4d" % (r["path"], r["class"], r["segment"],
                                           r["trait_impls"], r["own_types"]))
    print("\n%d unit(s)" % len(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main())
