#!/usr/bin/env python3
"""ref3c_shells.py - REF-3c O7.0 companion shell registry (D-067 B2/B4).

O7.0 lands the *shape* of the companions the O7.1 and O7.5 unit commits will
fill, without moving a single function body:

  * B2: `ct_PsSem` + 9, `ct_PsOwnNs` 12, `ct_PsLeakNs` 9, `ct_PsProbeNs` 6,
    `ct_PsTyNs` 8, `ct_PsUtilNs` 4 (48 methods, 49 `ps_*` minus the
    `put_json_parse` `FILE *` callback);
  * B4: `ct_EmitBind` 7, `ct_EmitCfg` 12, `ct_EmitRun` 10, `ct_EntryText` 6,
    `ct_EntryMap` 10, `ct_EmitBoundaryCfg` 10, `ct_EmitBoundaryPlan` 9,
    `ct_EmitBoundaryRun` 9 (73 methods).

`tools/ref3c-companion-shells.tsv` is the registration; this tool checks it
against the tree (`--check`), prints the Ct skeleton a unit commit can land
(`--emit`, optionally `--unit`), or reports the table as JSON.

Why the source shell is not landed in O7.0: `module_check --types` decides
"empty shell" with `module_count`/`method_count`, which only reads `impl
Trait for T` and trait prototypes, not inherent `impl T` (D-067 B1-1 keeps
that function unchanged because other fixtures depend on it).  A new 0-field
companion with inherent static methods therefore reads as "0 fields, 0
methods: an empty shell" and turns `--types` red.  The shell must land in the
unit commit that also updates that fixture, or after `method_count` is
changed by a separate decision.

Exit: 0 pass, 1 a registry/tree mismatch, 2 usage / environment error.
"""

import argparse
import json
import os
import re
import sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import p85_inventory as inv  # noqa: E402

DEFAULT_TABLE = os.path.join(HERE, "ref3c-companion-shells.tsv")
CAP = 12
# D-067 B2 + B4: host -> (kind, method count, batch, unit).
EXPECTED = {
    "ct_PsSem": ("host", 9, "O7.1", "grammar/ParseSupport.h.ct"),
    "ct_PsOwnNs": ("host", 12, "O7.1", "grammar/ParseSupport.h.ct"),
    "ct_PsLeakNs": ("host", 9, "O7.1", "grammar/ParseSupport.h.ct"),
    "ct_PsProbeNs": ("host", 6, "O7.1", "grammar/ParseSupport.h.ct"),
    "ct_PsTyNs": ("host", 8, "O7.1", "grammar/ParseSupport.h.ct"),
    "ct_PsUtilNs": ("value", 4, "O7.1", "grammar/ParseSupport.h.ct"),
    "ct_EmitBind": ("host", 7, "O7.5", "emit/Emitter.h.ct"),
    "ct_EmitCfg": ("host", 12, "O7.5", "emit/Emitter.h.ct"),
    "ct_EmitRun": ("host", 10, "O7.5", "emit/Emitter.h.ct"),
    "ct_EntryText": ("host", 6, "O7.5", "emit/EntryWriter.h.ct"),
    "ct_EntryMap": ("host", 10, "O7.5", "emit/EntryWriter.h.ct"),
    "ct_EmitBoundaryCfg": ("host", 10, "O7.5", "build/EmitBoundary.type.ct"),
    "ct_EmitBoundaryPlan": ("host", 9, "O7.5", "build/EmitBoundary.type.ct"),
    "ct_EmitBoundaryRun": ("host", 9, "O7.5", "build/EmitBoundary.type.ct"),
}
REQUIRED_COLUMNS = ("batch", "host", "kind", "method", "free", "unit", "status")


def read_table(path):
    rows = []
    with open(path, "r", encoding="utf-8") as f:
        for lineno, line in enumerate(f, 1):
            text = line.rstrip("\n")
            if not text.strip() or text.lstrip().startswith("#"):
                continue
            parts = text.split("\t")
            if len(parts) != len(REQUIRED_COLUMNS):
                raise SystemExit(
                    "ref3c_shells: %s:%d: expected %d columns (%s)"
                    % (path, lineno, len(REQUIRED_COLUMNS),
                       "|".join(REQUIRED_COLUMNS)))
            rows.append(dict(zip(REQUIRED_COLUMNS, parts)))
    return rows


def free_functions(root):
    """name -> unit path for every free function in the tree."""
    out = {}
    for unit in inv.scan(root):
        for fn in unit["functions"]:
            if fn["kind"] == "free":
                out[fn["name"]] = unit["path"]
    return out


def signatures(root, unit_rel):
    """name -> (ret, params[list of decls], args[list of names])."""
    path = os.path.join(root, "selfhost", "ct-ast", unit_rel)
    with open(path, "r", encoding="utf-8") as f:
        src = f.read()
    code = inv.blank(src)
    pairs = inv.match_braces(code)
    out = {}
    for brace in sorted(pairs):
        header = inv.split_header(code, brace)
        if not header or "=" in header or not header.rstrip().endswith(")"):
            continue
        m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", header)
        if not m:
            continue
        name = m.group(1)
        lp = m.end() - 1
        depth = 0
        rp = None
        for i in range(lp, len(header)):
            if header[i] == "(":
                depth += 1
            elif header[i] == ")":
                depth -= 1
                if depth == 0:
                    rp = i
                    break
        if rp is None:
            continue
        ret = header[:m.start()].strip()
        ret = re.sub(r"^static\s+", "", ret)
        params = header[lp + 1:rp].strip()
        if params in ("", "void"):
            decls = []
        else:
            decls = []
            cur = ""
            d = 0
            for c in params:
                if c in "([{":
                    d += 1
                if c in ")]}":
                    d -= 1
                if c == "," and d == 0:
                    decls.append(cur.strip())
                    cur = ""
                else:
                    cur += c
            decls.append(cur.strip())
        args = []
        for decl in decls:
            body = re.sub(r"\[[^\]]*\]", "", decl)
            ids = re.findall(r"[A-Za-z_][A-Za-z0-9_]*", body)
            args.append(ids[-1] if ids else "")
        out[name] = (ret, decls, args)
    return out


def methods_by_owner(root):
    """(owner, method) -> unit path for every method in the tree."""
    out = {}
    for unit in inv.scan(root):
        rel = unit["path"]
        if rel.startswith("selfhost/ct-ast/"):
            rel = rel[len("selfhost/ct-ast/"):]
        for fn in unit["functions"]:
            if fn["kind"] == "method" and fn.get("owner"):
                out[(fn["owner"], fn["name"])] = rel
    return out


def check(root, table_path):
    rows = read_table(table_path)
    free = free_functions(root)
    methods = methods_by_owner(root)
    problems = []
    by_host = defaultdict(list)
    for row in rows:
        if row["status"] not in ("registered", "planned", "landed"):
            problems.append("%s/%s: bad status %r"
                            % (row["host"], row["method"], row["status"]))
        by_host[row["host"]].append(row)
    for host, want in sorted(EXPECTED.items()):
        got = by_host.get(host)
        if got is None:
            problems.append("%s: host missing from the registry" % host)
            continue
        if len(got) != want[1]:
            problems.append("%s: %d method(s), D-067 says %d"
                            % (host, len(got), want[1]))
        if len(got) > CAP:
            problems.append("%s: %d methods > cap %d" % (host, len(got), CAP))
        if got[0]["kind"] != want[0]:
            problems.append("%s: kind %r, D-067 says %r"
                            % (host, got[0]["kind"], want[0]))
        if got[0]["batch"] != want[2]:
            problems.append("%s: batch %r, D-067 says %r"
                            % (host, got[0]["batch"], want[2]))
        if got[0]["unit"] != want[3]:
            problems.append("%s: unit %r, D-067 says %r"
                            % (host, got[0]["unit"], want[3]))
        seen = set()
        for row in got:
            if row["method"] in seen:
                problems.append("%s: duplicate method %r"
                                % (host, row["method"]))
            seen.add(row["method"])
    for host in sorted(set(by_host) - set(EXPECTED)):
        problems.append("%s: host is not in the D-067 ruling" % host)
    sigs = {}
    for row in rows:
        unit = row["unit"]
        if unit not in sigs:
            try:
                sigs[unit] = signatures(root, unit)
            except OSError as exc:
                problems.append("%s: cannot read unit: %s" % (unit, exc))
                sigs[unit] = {}
        free_name = row["free"]
        if free_name not in free:
            # The unit commit moved the body to the companion method; the
            # registry is the plan, the tree is the fact.
            landed = methods.get((row["host"], row["method"]))
            if landed is not None:
                if landed != unit:
                    problems.append(
                        "%s/%s: landed in %s, registry says %s"
                        % (row["host"], row["method"], landed, unit))
                continue
            problems.append("%s/%s: free function %r is not in the tree"
                            % (row["host"], row["method"], free_name))
            continue
        if free[free_name] != "selfhost/ct-ast/" + unit:
            problems.append("%s/%s: free %r lives in %s, registry says %s"
                            % (row["host"], row["method"], free_name,
                               free[free_name], unit))
        if free_name not in sigs[unit]:
            problems.append("%s/%s: cannot read the signature of %r"
                            % (row["host"], row["method"], free_name))
    if problems:
        for p in problems:
            print("ref3c_shells: FAIL: %s" % p, file=sys.stderr)
        print("ref3c_shells: FAIL (%d problem(s))" % len(problems),
              file=sys.stderr)
        return 1
    b2 = sum(1 for r in rows if r["batch"] == "O7.1")
    b4 = sum(1 for r in rows if r["batch"] == "O7.5")
    landed = sum(1 for r in rows
                 if (r["host"], r["method"]) in methods)
    print("ref3c_shells: OK (%d host(s), %d method(s): O7.1 %d + O7.5 %d; "
          "%d landed in source)" % (len(by_host), len(rows), b2, b4, landed))
    return 0


def emit(root, table_path, unit_filter):
    rows = read_table(table_path)
    free = free_functions(root)
    by_unit = defaultdict(lambda: defaultdict(list))
    for row in rows:
        if unit_filter and row["unit"] != unit_filter:
            continue
        by_unit[row["unit"]][row["host"]].append(row)
    if not by_unit:
        print("ref3c_shells: no rows for unit %r" % unit_filter,
              file=sys.stderr)
        return 1
    existing = set()
    types_tsv = os.path.join(root, "selfhost", "types.tsv")
    with open(types_tsv, "r", encoding="utf-8") as f:
        for line in f:
            cols = line.rstrip("\n").split("\t")
            if len(cols) == 3 and not line.lstrip().startswith("#"):
                existing.add(cols[1])
    for unit in sorted(by_unit):
        sigs = {n: sig for n, sig in signatures(root, unit).items()
                if n in free}
        print("/* REF-3c O7.0 companion shells for %s (D-067 B2/B4).\n"
              " * Static-only, 0 fields; each method forwards to the current\n"
              " * free function.  Land in the O7.1/O7.5 unit commit together\n"
              " * with types.tsv + module.toml registration and the fixture\n"
              " * update; do not land before module_check --types can see\n"
              " * inherent impl methods. */\n" % unit)
        for host in sorted(by_unit[unit]):
            members = by_unit[unit][host]
            if host in existing and all(
                    row["free"] not in free for row in members):
                # Landed: the companion's own methods are the fact now.
                continue
            if host in existing:
                # `ct_PsSem` already has a declaration; the skeleton adds
                # methods only, so pasting it cannot duplicate the struct.
                print("impl %s {" % host)
            else:
                print("pub struct %s {\n}\n\nimpl %s {" % (host, host))
            for row in members:
                free_name = row["free"]
                if free_name not in sigs:
                    if host in existing:
                        # This row landed; the host's own method is the fact.
                        continue
                    print("    /* MISSING %s */" % free_name)
                    continue
                ret, decls, args = sigs[free_name]
                call = "%s(%s)" % (free_name, ", ".join(args))
                if ret == "void":
                    body = "        %s;" % call
                else:
                    body = "        return %s;" % call
                params = ", ".join(decls) if decls else "void"
                print("    pub static %s %s(%s)\n"
                      "    {\n%s\n    }"
                      % (ret, row["method"], params, body))
            print("}\n")
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=ROOT)
    ap.add_argument("--table", default=DEFAULT_TABLE)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--emit", action="store_true")
    ap.add_argument("--unit", default=None,
                    help="emit only this unit (e.g. grammar/ParseSupport.h.ct)")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)
    if not os.path.isdir(os.path.join(a.root, "selfhost", "ct-ast")):
        print("ref3c_shells: no selfhost/ct-ast under %s" % a.root,
              file=sys.stderr)
        return 2
    if a.emit:
        return emit(a.root, a.table, a.unit)
    if a.json:
        rows = read_table(a.table)
        by_host = Counter(r["host"] for r in rows)
        data = {
            "hosts": dict(sorted(by_host.items())),
            "methods": len(rows),
            "batches": dict(Counter(r["batch"] for r in rows)),
            "source_landing": "blocked: module_check --types empty-shell "
                              "method_count does not see inherent impls",
        }
        print(json.dumps(data, indent=2, sort_keys=True))
        return 0
    return check(a.root, a.table)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
