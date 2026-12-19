#!/usr/bin/env python3
"""D-46 route C: audit-layer F-ID feature rules (compiler = facts, tools = judgement).

The compiler's `ct-audit/v1` document supplies facts only: units, types,
functions, calls, globals, locals and the selected AST `nodes[]`.  `features`
is NOT produced by the compiler (D-070 section 5 forbids judgement there).
This module loads `tools/audit_feature_rules.tsv` and counts feature usage on
top of those facts.

Rule kinds:
  * a named `R_*` rule reads compiler facts only (traceable to the rule name +
    the `fact` column in the table);
  * `manual` means the feature is not reliably derivable from the current facts
    (semantic or AST-fact gap).  Such entries are emitted with `inferred:false`
    and count/units 0, never a guessed count (SH-223 gate (b)).

Usage:
  python3 tools/audit_feature_rules.py --check
"""
import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RULES = os.path.join(ROOT, "tools", "audit_feature_rules.tsv")


def load_rules(path=RULES):
    rules = []
    with open(path, encoding="utf-8") as fh:
        header = fh.readline().rstrip("\n").split("\t")
        for line in fh:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            cells = line.split("\t")
            if len(cells) != len(header):
                raise ValueError("rule row has %d columns, expected %d: %r"
                                 % (len(cells), len(header), line))
            row = dict(zip(header, cells))
            row["inferred"] = row["inferred"] == "true"
            rules.append(row)
    return rules


# --- fact readers -----------------------------------------------------------
def _type_texts(unit):
    """Every type spelling the fact layer exposes, without judging syntax."""
    for t in unit.get("types", []):
        if t.get("name"):
            yield t["name"]
        for f in t.get("fields", []):
            if f.get("type"):
                yield f["type"]
    for f in unit.get("functions", []):
        rt = f.get("return_type") or f.get("returns")
        if isinstance(rt, str) and rt:
            yield rt
        for p in f.get("params", []):
            if p.get("type"):
                yield p["type"]
    for g in unit.get("globals", []):
        if g.get("type"):
            yield g["type"]
    for l in unit.get("locals", []):
        if l.get("type"):
            yield l["type"]


def _methods(unit):
    return [f for f in unit.get("functions", [])
            if f.get("kind") in ("method", "static")]


def _count_type_regex(unit, pattern):
    rx = re.compile(pattern)
    return sum(len(rx.findall(t)) for t in _type_texts(unit))


def R_TRAIT_IMPL(unit):
    return (sum(1 for t in unit.get("types", []) if t.get("kind") == "trait")
            + len(_methods(unit)))


def R_STRING_STR(unit):
    return _count_type_regex(unit, r"\b(?:struct\s+)?(?:String|Str)\b")


def R_MODULES(unit):
    pub_f = sum(1 for f in unit.get("functions", []) if f.get("visibility") == "pub")
    pub_t = sum(1 for t in unit.get("types", []) if t.get("visibility") == "pub")
    return len(unit.get("imports", [])) + pub_f + pub_t


def R_VEC_MAP(unit):
    return _count_type_regex(unit, r"\b(?:struct\s+)?(?:Vec|Map)_[A-Za-z0-9_]+")


def R_OPTION_RESULT(unit):
    return _count_type_regex(unit, r"\b(?:struct\s+)?(?:Option|Result)_[A-Za-z0-9_]+")


def R_ADT_MATCH(unit):
    return (sum(1 for t in unit.get("types", []) if t.get("kind") == "adt")
            + sum(1 for n in unit.get("nodes", []) if n.get("kind") == "match"))


def R_METHOD_PUB(unit):
    return sum(1 for f in _methods(unit) if f.get("visibility") == "pub")


def R_SWITCH(unit):
    return sum(1 for n in unit.get("nodes", []) if n.get("kind") == "switch")


def R_GOTO(unit):
    return sum(1 for n in unit.get("nodes", []) if n.get("kind") == "goto")


def R_UNION(unit):
    return sum(1 for t in unit.get("types", []) if t.get("kind") == "union")


def R_STATIC_LOCAL(unit):
    return sum(1 for l in unit.get("locals", []) if l.get("static"))


def R_FNPTR(unit):
    return _count_type_regex(unit, r"\(\*")


def R_FIELD_VIS(unit):
    return sum(1 for t in unit.get("types", [])
               for f in t.get("fields", []) if f.get("visibility"))


RULES_BY_NAME = {
    "R_TRAIT_IMPL": R_TRAIT_IMPL,
    "R_STRING_STR": R_STRING_STR,
    "R_MODULES": R_MODULES,
    "R_VEC_MAP": R_VEC_MAP,
    "R_OPTION_RESULT": R_OPTION_RESULT,
    "R_ADT_MATCH": R_ADT_MATCH,
    "R_METHOD_PUB": R_METHOD_PUB,
    "R_SWITCH": R_SWITCH,
    "R_GOTO": R_GOTO,
    "R_UNION": R_UNION,
    "R_STATIC_LOCAL": R_STATIC_LOCAL,
    "R_FNPTR": R_FNPTR,
    "R_FIELD_VIS": R_FIELD_VIS,
}


def compute(data, rules):
    totals = {}
    units_hit = {}
    for row in rules:
        fid = row["fid"]
        if row["rule"] == "manual":
            totals[fid] = 0
            units_hit[fid] = 0
            continue
        fn = RULES_BY_NAME.get(row["rule"])
        if fn is None:
            raise ValueError("unknown rule %r for %s" % (row["rule"], fid))
        n = 0
        u = 0
        for unit in data.get("units", []):
            c = fn(unit)
            if c > 0:
                n += c
                u += 1
        totals[fid] = n
        units_hit[fid] = u
    return totals, units_hit


def apply(data, rules=None):
    """Fill `features`, clear `coverage.missing` for features, keep facts intact."""
    if rules is None:
        rules = load_rules()
    totals, units_hit = compute(data, rules)
    out = {}
    for row in rules:
        fid = row["fid"]
        inferred = bool(row["inferred"])
        out[fid] = {
            "count": totals[fid],
            "units": units_hit[fid],
            "rule": row["rule"],
            "fact": row["fact"] if row["fact"] != "-" else None,
            "inferred": inferred,
        }
    data["features"] = out
    cov = data.setdefault("coverage", {})
    if isinstance(cov.get("missing"), list):
        cov["missing"] = [m for m in cov["missing"] if m != "features"]
    cov["note"] = ("S1a/S1b draft: units; types=struct/union/enum/trait(+trait "
                   "methods); functions=free+impl methods; nodes=selected "
                   "structural nodes (line-only span); features=audit-layer rule "
                   "matches per tools/audit_feature_rules.tsv (D-46 route C; "
                   "rule with inferred:false is manual, not a guess); compiler "
                   "supplies facts only (D-070 section 5)")
    return data


# --- table coherence --------------------------------------------------------
def _register_fids():
    path = os.path.join(ROOT, "docs/planning/ct-feature-audit-register.md")
    out = set()
    for line in open(path, encoding="utf-8"):
        m = re.match(r"\|\s*(F-\d+)\s*\|", line)
        if m:
            out.add(m.group(1))
    return out


def _coverage_fids():
    path = os.path.join(ROOT, "test/planning/feature-audit-coverage.tsv")
    out = set()
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or line.startswith("fid\t"):
            continue
        p = line.rstrip("\n").split("\t")
        if p and re.fullmatch(r"F-\d+", p[0]):
            out.add(p[0])
    return out


def _capabilities():
    path = os.path.join(ROOT, "docs/planning/capability-fid-map.tsv")
    out = {}
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or line.startswith("capability\t"):
            continue
        p = line.rstrip("\n").split("\t")
        if len(p) >= 2 and re.fullmatch(r"F-\d+", p[1]):
            out[p[1]] = p[0]
    return out


def validate(rules=None):
    if rules is None:
        rules = load_rules()
    errors = []
    by_fid = {r["fid"]: r for r in rules}
    if len(by_fid) != len(rules):
        errors.append("duplicate F-ID in rule table")
    reg = _register_fids()
    cov = _coverage_fids()
    if set(by_fid) != reg:
        errors.append("rule table F-IDs != register F-IDs (%s)"
                      % sorted(set(by_fid) ^ reg))
    if set(by_fid) != cov:
        errors.append("rule table F-IDs != coverage F-IDs (%s)"
                      % sorted(set(by_fid) ^ cov))
    caps = _capabilities()
    for fid, capability in caps.items():
        row = by_fid.get(fid)
        if row is None:
            errors.append("capability %s -> %s has no rule row" % (capability, fid))
        elif row.get("capability") != capability:
            errors.append("capability mismatch for %s: table %r, map %r"
                          % (fid, row.get("capability"), capability))
    for row in rules:
        if row["inferred"]:
            if row["rule"] == "manual":
                errors.append("%s: inferred row uses manual rule" % row["fid"])
            elif row["rule"] not in RULES_BY_NAME:
                errors.append("%s: unknown rule %s" % (row["fid"], row["rule"]))
            if row["fact"] == "-":
                errors.append("%s: inferred row has no fact selector" % row["fid"])
        else:
            if row["rule"] != "manual":
                errors.append("%s: non-inferred row must be manual" % row["fid"])
    return errors


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="validate the rule table")
    args = ap.parse_args()
    rules = load_rules()
    if args.check:
        errors = validate(rules)
        if errors:
            for e in errors:
                sys.stderr.write("FAIL audit-feature-rules: %s\n" % e)
            return 1
        print("audit-feature-rules: OK (%d F-IDs, %d inferred facts, %d manual)"
              % (len(rules), sum(1 for r in rules if r["inferred"]),
                 sum(1 for r in rules if not r["inferred"])))
        return 0
    ap.print_help()
    return 0


if __name__ == "__main__":
    sys.exit(main())
