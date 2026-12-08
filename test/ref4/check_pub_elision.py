#!/usr/bin/env python3
"""REF-4 R4-4: per-unit `pub` declaration elision gate.

The gate is split by unit so every batch can be red then green on its own:

  * `pub_elision_units.tsv` lists the units whose batch landed.  A red batch
    appends its row first; the checker then demands the inventory reports no
    redundant `pub` declaration row for the unit except the ones the batch
    deliberately keeps (forward references, see below);
  * a redundant declaration is only deletable when the unit does not call the
    function before its definition.  The C-like resolver in ct needs the
    prototype for an earlier call, so those declarations are *load-bearing*
    even though the definition also carries `pub` (the R4-0 inventory has no
    call graph; this gate adds it, the same rule R4-3 used for `static`);
  * the generated seed is compared with the pinned pre-R4-4 baseline: every
    `.c` must be byte-identical once the `/* path:line */` markers and
    prototype order are set aside, every `.h` must keep the same
    non-prototype line sequence and the same prototype multiset (the
    prototype order may follow definition order), and every `.shim.h` must
    stay byte-identical;
  * the ABI surface derived from the sorted prototypes is hashed and
    compared with the baseline, so `.abi.h` order/hash invariance is checked
    even though the seed itself has no `.abi.h`;
  * doc comments on removed declarations must still exist in the source (the
    elider moves them above the definition).

Usage:
  python3 test/ref4/check_pub_elision.py            # check every done unit
  python3 test/ref4/check_pub_elision.py --unit X   # check one unit entry
  python3 test/ref4/check_pub_elision.py --plan X   # print X's batch row
  python3 test/ref4/check_pub_elision.py --apply X  # delete X's redundant
                                                    # declarations (doc comments
                                                    # move to the definition)

Exit: 0 all checks pass, 1 otherwise.
"""

import argparse
import hashlib
import os
import re
import subprocess
import sys
import tarfile
import tempfile

# The pre-R4-4 base (v1.4.0 closeout plus R4-2/R4-3 samples).
BASE = "c358ef22a"

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SEED = os.path.join(ROOT, "bootstrap", "ct-ast")
UNITS_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                          "pub_elision_units.tsv")

LINE_MARKER = re.compile(r"^/\* \S+\.ct:\d+ \*/$")
PROTO = re.compile(r"^[A-Za-z_][^;{}]*\([^;{}]*\)\s*;\s*$")


def load_inventory_module():
    path = os.path.join(ROOT, "tools", "ref4_pub_inventory.py")
    import importlib.util
    spec = importlib.util.spec_from_file_location("ref4_pub_inventory", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


inv = load_inventory_module()


# ---------------------------------------------------------------------------
# Per-batch ledger: <unit>\t<dup removed>\t<sigdiff removed>\t<decls removed>
#                    \t<removed names>\t<kept names>
# ---------------------------------------------------------------------------

def load_done():
    done = {}
    if not os.path.exists(UNITS_FILE):
        return done
    with open(UNITS_FILE, encoding="utf-8") as f:
        for line in f:
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            parts = line.rstrip("\n").split("\t")
            parts += [""] * (6 - len(parts))
            unit, dup, sig, decls, names, keep = parts[:6]
            done[unit] = {"dup": int(dup), "sig": int(sig),
                          "decls": int(decls),
                          "names": [n for n in names.split(",") if n],
                          "keep": [n for n in keep.split(",") if n]}
    return done


def inventory_rows():
    """Run the R4-0 classifier in-process and return its rows."""
    src = os.path.join(ROOT, "selfhost", "ct-ast")
    files = []
    for dirpath, _dirs, names in os.walk(src):
        for fn in names:
            if fn.endswith(".ct"):
                files.append(os.path.join(dirpath, fn))
    files.sort()
    per_file = {}
    all_defs = {}
    for path in files:
        rel = os.path.relpath(path, ROOT)
        decls, defs = inv.parse(path)
        per_file[rel] = decls
        for d in defs:
            all_defs.setdefault(d["name"], []).append((rel, d))
    rows = []
    for rel, decls in per_file.items():
        for d in decls:
            same = [(f, x) for f, x in all_defs.get(d["name"], []) if f == rel]
            other = [(f, x) for f, x in all_defs.get(d["name"], []) if f != rel]
            if same:
                x = same[0][1]
                same_sig = (x["ret"] == d["ret"] and x["params"] == d["params"])
                if x["pub"]:
                    cls = "dup_pub" if same_sig else "dup_pub_sigdiff"
                else:
                    cls = "pub_source" if same_sig else "pub_source_sigdiff"
            elif d["extern"]:
                cls = "extern"
            elif other:
                cls = "xunit_pub" if other[0][1]["pub"] else "xunit"
            else:
                cls = "no_def"
            rows.append(dict(file=rel, line=d["line"], name=d["name"], cls=cls,
                             doc=d["doc"]))
    return rows


# ---------------------------------------------------------------------------
# Planning: which declaration of a unit may go, which must stay
# ---------------------------------------------------------------------------

def chunk_spans(text):
    """Top-level `pub` function declaration chunks: (start, end, line, name)."""
    clean = inv.strip_comments_and_strings(text)
    spans = []
    for start, end, chunk in inv.top_level_chunks(clean):
        body = chunk.strip()
        if not body.endswith(";"):
            continue
        stem = body[:-1].rstrip().lstrip()
        if not re.match(r"pub\b", stem):
            continue
        name = inv.func_name(stem)
        if name is None or inv.is_fnptr_global(stem, name):
            continue
        lead = len(chunk) - len(chunk.lstrip())
        spans.append((start + lead, end, text.count("\n", 0, start + lead) + 1,
                      name))
    return spans


_ALL_SIGS = None


def all_signatures():
    """name -> [(unit, ret, params)] for every top-level declaration/definition."""
    global _ALL_SIGS
    if _ALL_SIGS is not None:
        return _ALL_SIGS
    sigs = {}
    src = os.path.join(ROOT, "selfhost", "ct-ast")
    for dirpath, _dirs, names in os.walk(src):
        for fn in sorted(names):
            if not fn.endswith(".ct"):
                continue
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, ROOT)
            decls, defs = inv.parse(path)
            for x in decls:
                sigs.setdefault(x["name"], []).append((rel, x["ret"], x["params"]))
            for x in defs:
                if x["pub"]:
                    sigs.setdefault(x["name"], []).append((rel, x["ret"], x["params"]))
    _ALL_SIGS = sigs
    return sigs


def cross_unit_conflict(unit, name, ret, params):
    """Another unit publishes `name` with a different signature.

    The resolver binds a call to the declaration table (imports included), not
    to a later definition; a local declaration that shadows a differently
    typed facade is therefore load-bearing even when the definition precedes
    the call (TypeInfer's `tc_*` entries are the live example).
    """
    return any(rel != unit and (r, pp) != (ret, params)
               for rel, r, pp in all_signatures().get(name, []))


def def_bodies(text):
    """name -> (start, end) byte span of the top-level definition body."""
    clean = inv.strip_comments_and_strings(text)
    chunks = inv.top_level_chunks(clean)
    out = {}
    for idx, (start, end, chunk) in enumerate(chunks):
        body = chunk.strip()
        if not body.endswith("{"):
            continue
        name = inv.func_name(body[:-1].rstrip())
        if not name:
            continue
        stop = chunks[idx + 1][0] if idx + 1 < len(chunks) else len(clean)
        out.setdefault(name, (start, stop))
    return out


def self_call(clean, name, span, def_line):
    """True when the definition body calls itself (needs a prior prototype)."""
    if span is None:
        return False
    start, end = span
    for m in re.compile(r"\b" + re.escape(name) + r"\s*\(").finditer(clean, start, end):
        if clean.count("\n", 0, m.start()) + 1 == def_line:
            continue
        return True
    return False


def early_call(clean, name, skip, def_line):
    """First call to `name` that is not a declaration and precedes `def_line`."""
    pat = re.compile(r"\b" + re.escape(name) + r"\s*\(")
    for m in pat.finditer(clean):
        if any(lo <= m.start() < hi for lo, hi in skip):
            continue
        line = clean.count("\n", 0, m.start()) + 1
        if line == def_line:
            continue
        ls = clean.rfind("\n", 0, m.start()) + 1
        if clean[ls:m.start()].lstrip().startswith("#"):
            continue
        return line
    return None


def plan_unit(unit):
    """Return the unit's declarations split into removed / kept."""
    path = os.path.join(ROOT, unit)
    text = open(path, encoding="utf-8", errors="surrogateescape").read()
    clean = inv.strip_comments_and_strings(text)
    _decls, defs = inv.parse(path)
    pub_def = {}
    for d in defs:
        if d["pub"]:
            pub_def.setdefault(d["name"], []).append(d)
    spans = chunk_spans(text)
    skip = [(s, e) for s, e, _l, _n in spans]
    targets = [sp for sp in spans if sp[3] in pub_def]
    if not targets:
        raise SystemExit("%s: no redundant pub declaration found" % unit)
    forced = {n for n in os.environ.get("REF4_FORCE_KEEP", "").split(",") if n}
    bodies = def_bodies(text)
    need = {}
    for start, end, line, name in targets:
        if name in need:
            continue
        def_line = min(d["line"] for d in pub_def[name])
        first = early_call(clean, name, skip, def_line)
        local = pub_def[name][0]
        need[name] = ((first is not None and first < def_line)
                      or self_call(clean, name, bodies.get(name), def_line)
                      or cross_unit_conflict(unit, name, local["ret"],
                                             local["params"])
                      or name in forced)
    kept = []
    for start, end, line, name in targets:
        if need.get(name):
            # Keep the earliest declaration of a load-bearing name; only the
            # later duplicates can go.
            first_line = min(sp[2] for sp in targets if sp[3] == name)
            if line == first_line:
                kept.append((start, end, line, name))
    kept_spans = {(s, e) for s, e, _l, _n in kept}
    removed = [sp for sp in targets if (sp[0], sp[1]) not in kept_spans]
    return text, targets, removed, kept, need


# ---------------------------------------------------------------------------
# Baseline and generated-seed comparison
# ---------------------------------------------------------------------------

def baseline_tree():
    """Extract the baseline seed and source into a temp directory."""
    proc = subprocess.run(
        ["git", "-C", ROOT, "archive", BASE, "bootstrap/ct-ast",
         "selfhost/ct-ast"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if proc.returncode != 0:
        sys.stderr.write(proc.stderr.decode("utf-8", "replace"))
        raise SystemExit("cannot read baseline %s" % BASE)
    tmp = tempfile.mkdtemp(prefix="ref4base.")
    with tarfile.open(fileobj=__import__("io").BytesIO(proc.stdout)) as tf:
        tf.extractall(tmp)
    return os.path.join(tmp, "bootstrap", "ct-ast"), os.path.join(tmp, "selfhost", "ct-ast")


def seed_files(directory):
    out = {}
    for name in sorted(os.listdir(directory)):
        if name.endswith(".c") or name.endswith(".h"):
            out[name] = os.path.join(directory, name)
    return out


def read(path):
    with open(path, "r", encoding="utf-8", errors="surrogateescape") as f:
        return f.read()


def strip_line_markers(text):
    keep = []
    for line in text.split("\n"):
        if LINE_MARKER.match(line):
            continue
        keep.append(line)
    return "\n".join(keep)


def split_proto(text):
    """(non-prototype line sequence, sorted prototype lines)."""
    plain = []
    protos = []
    for line in text.split("\n"):
        if PROTO.match(line) and not line.lstrip().startswith("typedef"):
            protos.append(line)
        else:
            plain.append(line)
    return plain, sorted(protos)


def abi_surface(directory):
    """Deterministic ABI digest: sorted prototypes of every generated header."""
    h = hashlib.sha256()
    for name in sorted(os.listdir(directory)):
        if not name.endswith(".h"):
            continue
        _plain, protos = split_proto(read(os.path.join(directory, name)))
        h.update(("%s\n" % name).encode())
        for line in protos:
            h.update((line + "\n").encode())
    return h.hexdigest()


def check_seed(verbose):
    base, _src = baseline_tree()
    got = seed_files(SEED)
    want = seed_files(base)
    fail = 0
    if set(got) != set(want):
        print("FAIL seed file set differs from %s" % BASE)
        print("  missing:", sorted(set(want) - set(got))[:8])
        print("  extra:  ", sorted(set(got) - set(want))[:8])
        fail += 1
    changed_h = []
    c_reordered = []
    for name in sorted(set(got) & set(want)):
        old = read(want[name])
        new = read(got[name])
        if name.endswith(".c"):
            old_c = strip_line_markers(old)
            new_c = strip_line_markers(new)
            if old_c != new_c:
                old_plain, old_protos = split_proto(old_c)
                new_plain, new_protos = split_proto(new_c)
                if old_plain != new_plain:
                    print("FAIL %s: generated C changed beyond line markers "
                          "and prototype order" % name)
                    fail += 1
                elif old_protos != new_protos:
                    print("FAIL %s: generated C prototype set changed" % name)
                    fail += 1
                else:
                    c_reordered.append(name)
            continue
        if name.endswith(".shim.h"):
            if old != new:
                print("FAIL %s: shim header changed" % name)
                fail += 1
            continue
        if old == new:
            continue
        changed_h.append(name[:-2])
        unit = name[:-2]
        old_plain, old_protos = split_proto(old)
        new_plain, new_protos = split_proto(new)
        if old_plain != new_plain:
            print("FAIL %s: non-prototype header lines changed" % name)
            fail += 1
        elif old_protos != new_protos:
            print("FAIL %s: prototype set changed" % name)
            fail += 1
    old_abi = abi_surface(base)
    new_abi = abi_surface(SEED)
    if old_abi != new_abi:
        print("FAIL ABI surface hash changed: %s -> %s" % (old_abi[:16], new_abi[:16]))
        fail += 1
    if verbose:
        print("ok   seed: %d .c/.h compared with %s" % (len(want), BASE))
        print("ok   seed: .c byte-identical modulo line markers and prototype "
              "order (%d prototype permutation(s)); .abi surface digest %s"
              % (len(c_reordered), new_abi[:16]))
        if changed_h:
            print("ok   seed: %d order-only header permutation(s): %s"
                  % (len(changed_h), ", ".join(changed_h)))
        else:
            print("ok   seed: every generated header byte-identical")
    return fail


def check_docs(verbose):
    """Every doc comment on a removed declaration still exists in the source."""
    _seed, base_src = baseline_tree()
    tsv = os.path.join(ROOT, "docs", "planning", "ref4-r0-pub-declarations.tsv")
    done = load_done()
    fail = 0
    checked = 0
    with open(tsv, encoding="utf-8") as f:
        header = f.readline().rstrip("\n").split("\t")
        idx = {name: i for i, name in enumerate(header)}
        rows = [line.rstrip("\n").split("\t") for line in f if line.strip()]
    for row in rows:
        if row[idx["cls"]] not in ("dup_pub", "dup_pub_sigdiff"):
            continue
        unit = row[idx["file"]]
        if unit not in done or row[idx["doc"]] != "yes":
            continue
        old_path = os.path.join(base_src, os.path.basename(os.path.dirname(unit)),
                                os.path.basename(unit))
        old_text = read(old_path)
        line = int(row[idx["line"]])
        off = sum(len(x) + 1 for x in old_text.split("\n")[:line - 1])
        doc = inv.leading_comments(old_text, off)
        if not doc:
            continue
        checked += 1
        norm = " ".join(doc.split())
        if norm not in " ".join(read(os.path.join(ROOT, unit)).split()):
            print("FAIL %s:%d: doc comment for %s was not moved/kept"
                  % (unit, line, row[idx["name"]]))
            fail += 1
    if verbose:
        print("ok   docs: %d declaration doc comment(s) still in the source"
              % checked)
    return fail


def unit_prototypes(unit):
    base = os.path.basename(unit)[:-5]  # X.h.ct -> X
    path = os.path.join(SEED, base + ".h")
    if not os.path.exists(path):
        return []
    _plain, protos = split_proto(read(path))
    return protos


def check_units(only, verbose):
    DONE = load_done()
    rows = inventory_rows()
    removed_dup = sum(e["dup"] for e in DONE.values())
    removed_sig = sum(e["sig"] for e in DONE.values())
    fail = 0
    dup = sum(1 for r in rows if r["cls"] == "dup_pub")
    sig = sum(1 for r in rows if r["cls"] == "dup_pub_sigdiff")
    if dup != 786 - removed_dup:
        print("FAIL dup_pub total: expected %d, got %d" % (786 - removed_dup, dup))
        fail += 1
    if sig != 3 - removed_sig:
        print("FAIL dup_pub_sigdiff total: expected %d, got %d"
              % (3 - removed_sig, sig))
        fail += 1
    for unit in sorted(DONE):
        if only and unit != only:
            continue
        entry = DONE[unit]
        left = [r for r in rows if r["file"] == unit
                and r["cls"] in ("dup_pub", "dup_pub_sigdiff")]
        left_names = sorted(r["name"] for r in left)
        if left_names != sorted(entry["keep"]):
            print("FAIL %s: remaining redundant pub declarations %s, expected "
                  "the kept forward references %s"
                  % (unit, left_names, sorted(entry["keep"])))
            fail += 1
            continue
        protos = unit_prototypes(unit)
        for name in entry["names"]:
            pat = re.compile(r"\b\w*_%s\s*\(" % re.escape(name))
            if protos and not any(pat.search(line) for line in protos):
                print("FAIL %s: %s lost its generated prototype" % (unit, name))
                fail += 1
        if verbose and not protos:
            print("ok   %s: %d declaration(s) gone, %d forward reference(s) "
                  "kept (unit outside the seed closure)"
                  % (unit, len(entry["names"]), len(entry["keep"])))
        elif verbose:
            print("ok   %s: %d declaration(s) gone, %d forward reference(s) "
                  "kept, %d prototype(s) still published"
                  % (unit, len(entry["names"]), len(entry["keep"]), len(protos)))
    if verbose and only is None:
        print("ok   inventory: dup_pub %d, dup_pub_sigdiff %d remain"
              % (dup, sig))
    return fail


# ---------------------------------------------------------------------------
# --apply: delete a unit's redundant declarations, moving their doc comments
# ---------------------------------------------------------------------------

def doc_span(lines, decl_idx):
    """Start line of the comment blocks directly above line index `decl_idx`.

    Adjacent blocks belong to the same doc comment (the inventory's
    `leading_comments` concatenates them); moving only the last one would
    leave the earlier text behind and split the documentation.
    """
    j = decl_idx - 1
    start = None
    while j >= 0:
        s = lines[j].strip()
        if not s:
            break
        if s.startswith("//"):
            while j > 0 and lines[j - 1].strip().startswith("//"):
                j -= 1
            start = j
            j -= 1
            continue
        if s.endswith("*/") or s.startswith("*") or s.startswith("/*"):
            while j >= 0 and "/*" not in lines[j]:
                j -= 1
            if j < 0:
                break
            start = j
            j -= 1
            continue
        break
    return start


def leading_doc_text(lines, decl_idx):
    start = doc_span(lines, decl_idx)
    if start is None:
        return ""
    return "".join(lines[start:decl_idx]).strip()


def apply_unit(unit):
    text, _targets, removed, kept, _need = plan_unit(unit)
    path = os.path.join(ROOT, unit)
    lines = text.splitlines(keepends=True)
    pub_def = {}
    _d, defs = inv.parse(path)
    for d in defs:
        if d["pub"]:
            pub_def.setdefault(d["name"], []).append(d)

    delete = set()
    inserts = {}
    for _start, end, line, name in removed:
        idx = line - 1
        dstart = doc_span(lines, idx)
        first = dstart if dstart is not None else idx
        last = text.count("\n", 0, end - 1)
        for k in range(first, last + 1):
            delete.add(k)
        doc = leading_doc_text(lines, idx)
        if not doc:
            continue
        defline = min(d["line"] for d in pub_def[name]) - 1
        ddoc_start = doc_span(lines, defline)
        at = ddoc_start if ddoc_start is not None else defline
        existing = leading_doc_text(lines, defline)
        if ddoc_start is not None:
            existing = "".join(lines[ddoc_start:defline]).strip()
        if doc in existing:
            continue
        inserts.setdefault(at, []).append(doc)

    out = []
    skipped = False
    for i, line in enumerate(lines):
        if i in inserts:
            for doc in inserts[i]:
                if out and out[-1].strip() and not out[-1].strip().startswith("/*") \
                        and not out[-1].strip().startswith("*"):
                    out.append("\n")
                out.extend(x if x.endswith("\n") else x + "\n"
                           for x in doc.split("\n"))
        if i in delete:
            skipped = True
            continue
        if skipped:
            skipped = False
            if out and not out[-1].strip() and not line.strip():
                continue
        out.append(line)
    new = "".join(out)

    write_tmp = path + ".ref4tmp"
    with open(write_tmp, "w", encoding="utf-8", errors="surrogateescape") as f:
        f.write(new)
    try:
        nd, nf = inv.parse(write_tmp)
    finally:
        os.unlink(write_tmp)
    kept_names = {k[3] for k in kept}
    for name in {r[3] for r in removed} - kept_names:
        if [d for d in nd if d["name"] == name]:
            raise SystemExit("%s: %s still declared after apply" % (unit, name))
        if not [d for d in nf if d["name"] == name and d["pub"]]:
            raise SystemExit("%s: %s lost its pub definition" % (unit, name))
    for name in kept_names:
        if not [d for d in nd if d["name"] == name]:
            raise SystemExit("%s: kept forward declaration for %s disappeared"
                             % (unit, name))
    with open(path, "w", encoding="utf-8", errors="surrogateescape") as f:
        f.write(new)
    print("apply %s: removed %d declaration(s), kept %d forward reference(s), "
          "moved %d doc comment(s)"
          % (unit, len(removed), len(kept),
             sum(len(v) for v in inserts.values())))


def plan_row(unit):
    _text, _targets, removed, kept, _need = plan_unit(unit)
    rows = inventory_rows()
    cls = {(r["file"], r["line"]): r["cls"] for r in rows}
    dup = sum(1 for _s, _e, line, _n in removed
              if cls[(unit, line)] == "dup_pub")
    sig = sum(1 for _s, _e, line, _n in removed
              if cls[(unit, line)] == "dup_pub_sigdiff")
    kept_names = []
    for _s, _e, _l, n in kept:
        if n not in kept_names:
            kept_names.append(n)
    names = []
    for _s, _e, _l, n in removed:
        if n not in names and n not in kept_names:
            names.append(n)
    return "\t".join([unit, str(dup), str(sig), str(len(removed)),
                      ",".join(names), ",".join(kept_names)])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--unit")
    ap.add_argument("--plan")
    ap.add_argument("--apply")
    ap.add_argument("-q", "--quiet", action="store_true")
    args = ap.parse_args()
    if args.plan:
        print(plan_row(args.plan))
        return 0
    if args.apply:
        apply_unit(args.apply)
        return 0
    fail = check_seed(not args.quiet)
    fail += check_docs(not args.quiet)
    fail += check_units(args.unit, not args.quiet)
    if fail:
        print("pub_elision: FAIL (%d)" % fail)
        return 1
    print("pub_elision: OK (%d unit(s) elided)" % len(load_done()))
    return 0


if __name__ == "__main__":
    sys.exit(main())
