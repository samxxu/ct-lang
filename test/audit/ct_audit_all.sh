#!/bin/sh
# S1a: --emit-model-all produces one draft audit document for the loaded units.
#
# A small root (NodeRef.type.ct) keeps the test fast; the full 131-unit run is the
# S1 acceptance run itself.  The document must be JSON, claim the draft schema,
# list the missing D-070 sections, and include only selfhost/ct-ast units; a
# missing input must fail without leaving a half-written document.
#
# Usage: sh test/audit/ct_audit_all.sh <ct-ast>
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
ct="${1:-}"
[ -x "$ct" ] || { echo "usage: ct_audit_all.sh <ct-ast>" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/ctauditall.XXXXXX") || exit 1
probe=""
trap 'rm -rf "$work"; if [ -n "${probe:-}" ]; then rm -f "$probe"; fi' EXIT HUP INT TERM
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL ct_audit_all: $1" >&2; }

mkdir -p "$work/o"
if CT_CORE_DIR="$root/lib/core" TMPDIR="$work" "$ct" build --emit-c \
    --emit-model-all "$work/a.json" -o "$work/o" -I selfhost/ct-ast \
    --ns-root selfhost/ct-ast selfhost/ct-ast/ast/NodeRef.type.ct \
    >"$work/build.log" 2>&1; then
    if python3 - "$work/a.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["schema"] == "ct-audit/v1", d.get("schema")
assert d["schema_version"] == 0, d.get("schema_version")
assert d["draft"] is True
assert d["features"] == {}, d.get("features")
missing = set(d["coverage"]["missing"])
assert {"features"} <= missing, missing
assert "nodes" not in missing, "nodes is implemented now"
assert "globals" not in missing, missing
assert "calls" not in missing, missing
assert "locals" not in missing, missing
assert "imports" not in missing, missing
units = {u["path"]: u for u in d["units"]}
assert "selfhost/ct-ast/ast/NodeRef.type.ct" in units, list(units)
assert all(p.startswith("selfhost/ct-ast/") for p in units), list(units)
u = units["selfhost/ct-ast/ast/NodeRef.type.ct"]
assert u["kind"] == "hct" and u["namespace"] == "ast"
assert "selfhost/ct-ast/ast/Arena.type.ct" in u["imports"], u["imports"]
arena = next(x for x in d["units"] if x["path"].endswith("ast/Arena.type.ct"))
assert any(t["name"].endswith("Arena") for t in arena["types"]), arena["types"]
# D-117 stage II moved the singleton state into function-local statics; the
# tiny NodeRef closure must not carry file-scope mutable globals any more.
assert all(not x["globals"] for x in d["units"]), [x["path"] for x in d["units"] if x["globals"]]
t = next(x for x in u["types"] if x["name"].endswith("NodeRef"))
assert [f["name"] for f in t["fields"]] == ["arena", "index"], t["fields"]
assert all(f["visibility"] in ("pub", "private") for f in t["fields"])
assert all(f["loc"]["file"] == "selfhost/ct-ast/ast/NodeRef.type.ct" for f in t["fields"])
adts = [t for u in d["units"] for t in u["types"] if t["kind"] == "adt"]
assert adts, "no ADT types"
assert any(len(a["variants"]) > 10 for a in adts), [len(a["variants"]) for a in adts]
PY
    then ok "draft envelope, coverage, units, field visibility"; else bad "draft audit shape"; fi
else
    bad "the all-model build failed: $(tail -3 "$work/build.log")"
fi

rm -f "$work/bad.json"
if CT_CORE_DIR="$root/lib/core" TMPDIR="$work" "$ct" build --emit-c \
    --emit-model-all "$work/bad.json" -o "$work/o" -I selfhost/ct-ast \
    --ns-root selfhost/ct-ast selfhost/ct-ast/does-not-exist.ct \
    >"$work/bad.log" 2>&1; then
    bad "a missing input was accepted"
elif [ -e "$work/bad.json" ]; then
    bad "a failed run left a half-written document"
else
    ok "a missing input: rc=1, no document"
fi

# The full-tree wrapper: discovers every source unit, passes the unimported
# roots plus main.ct, and prints one document covering all 131 units.
if CT_AST="$ct" TMPDIR="$work" CT_AUDIT_CACHE_DIR="$work/audit-cache" "$root/tools/ct_audit_all.py" --json >"$work/all.json" 2>"$work/all.err"; then
    if python3 - "$work/all.json" "$root" <<'PY'
import glob, json, os, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
root = sys.argv[2]
assert d["schema"] == "ct-audit/v1", d.get("schema")
assert d["schema_version"] == 1, d.get("schema_version")
assert d["draft"] is False, d.get("draft")
src = {os.path.relpath(p, root) for p in glob.glob(os.path.join(root, "selfhost/ct-ast/**/*.ct"), recursive=True)
       if not p.endswith(".m.ct")}
got = {u["path"] for u in d["units"]}
assert got == src, (sorted(src - got)[:5], sorted(got - src)[:5])
for u in d["units"]:
    for p in u["imports"]:
        assert p in got, (u["path"], p)
allg = [g for u in d["units"] for g in u["globals"]]
assert any(g["name"] == "g_pkg" for g in allg), "g_pkg global missing"
calls = [c for u in d["units"] for c in u["calls"]]
assert calls, "no calls"
assert all(c.get("caller") for c in calls), calls[:2]
locs = [l for u in d["units"] for l in u["locals"]]
assert locs, "no locals"
assert all(l.get("name") for l in locs), locs[:2]
adts = [t for u in d["units"] for t in u["types"] if t["kind"] == "adt"]
assert adts, "no ADT types"
assert any(a.get("variants") for a in adts), "ADT without variants"
# `nodes` is per-unit: the tiny NodeRef root may have none, so the shape is the
# assertion here; kind coverage is proven on the full tree in a later section.
assert all("nodes" in u and isinstance(u["nodes"], list) for u in d["units"])
nodes = [n for u in d["units"] for n in u["nodes"]]
allowed = {"if", "switch", "match", "for", "while", "call", "field",
           "subscript", "cast", "return", "goto", "assignment"}
assert all(n.get("kind") in allowed for n in nodes), sorted({n["kind"] for n in nodes})
assert all(n.get("file") and isinstance(n.get("line"), int) for n in nodes), nodes[:1]
assert all(isinstance(n.get("children"), list) for n in nodes), nodes[:1]
ids = {n["id"] for n in nodes}
by_id = {n["id"]: n for n in nodes}
assert all(c in ids for u in d["units"] for n in u["nodes"] for c in n["children"])
assert all(n.get("parent") is None or n["parent"] in ids
           for u in d["units"] for n in u["nodes"])
assert all(by_id[c]["parent"] == n["id"]
           for u in d["units"] for n in u["nodes"] for c in n["children"])
assert any(n.get("parent") for n in nodes)
assert all("type" in n and (n["type"] is None or isinstance(n["type"], str))
           for u in d["units"] for n in u["nodes"])
assert all(isinstance(n.get("fields"), dict)
           for u in d["units"] for n in u["nodes"])
assert all(isinstance(n.get("type"), str) and n.get("fields", {}).get("name")
           for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "field")
assert all(isinstance(n.get("span"), dict)
           for u in d["units"] for n in u["nodes"]
           if n.get("kind") in ("return", "goto"))
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") in ("return", "goto")) > 10000
assert all(isinstance(n.get("span"), dict)
           for u in d["units"] for n in u["nodes"]
           if n.get("kind") in ("if", "while", "for", "switch", "match"))
assert all(isinstance(n.get("span"), dict)
           for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "field")
# Re-pinned 2027-01-02 after LANG-77 / M4 / SH-209 (the whole-tree node counts
# moved again); the shape, not the number, is the point: every selected node
# carries a span and the tree is not empty.
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "assignment" and n.get("span")) > 17000
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "call" and n.get("span")) == 8332
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "subscript" and n.get("span")) == 8306
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "cast" and n.get("span")) > 3000
assert all(isinstance(n.get("span"), dict)
           for u in d["units"] for n in u["nodes"]), "every selected node needs a span"
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") == "call"
           and n.get("fields", {}).get("callee")) > 8000
assert sum(1 for u in d["units"] for n in u["nodes"]
           if n.get("kind") in ("if", "while", "for", "switch", "match")
           and n.get("span")) >= 19000
methods = [f for u in d["units"] for f in u["functions"] if f.get("kind") == "method"]
assert methods, "no method functions"
assert any(m.get("target") and m.get("name") for m in methods), methods[:2]
traits = [t for u in d["units"] for t in u["types"] if t["kind"] == "trait"]
assert traits, "no trait types"
assert any(t.get("methods") for t in traits), "no trait methods"
assert all(isinstance(m.get("pub"), bool)
           for t in traits for m in t.get("methods", []))
assert any(m.get("kind") == "method"
           for u in d["units"] for t in u["types"]
           for m in t.get("methods", []))
# D-46 route C: features are filled by the audit layer, traceable to a rule name
# and a fact selector; manual rows are inferred:false and carry no guess.
feats = d["features"]
rule_rows = [l.rstrip("\n").split("\t") for l in open(
    os.path.join(root, "tools/audit_feature_rules.tsv"), encoding="utf-8")][1:]
rule_fids = {r[0] for r in rule_rows if r and not r[0].startswith("#")}
assert set(feats) == rule_fids, sorted(set(feats) ^ rule_fids)
assert len(feats) == len(rule_fids), len(feats)
for r in rule_rows:
    if not r or r[0].startswith("#"):
        continue
    assert feats[r[0]]["rule"] == r[2], (r[0], feats[r[0]], r[2])
    assert feats[r[0]]["inferred"] == (r[3] == "true"), (r[0], feats[r[0]])
assert d["coverage"]["missing"] == [], d["coverage"]["missing"]
assert all(isinstance(v["count"], int) and isinstance(v["units"], int)
           for v in feats.values()), feats
assert all(v.get("rule") and isinstance(v.get("inferred"), bool)
           for v in feats.values()), feats
fact = [v for v in feats.values() if v["inferred"]]
manual = [v for v in feats.values() if not v["inferred"]]
assert len(fact) >= 10 and manual, (len(fact), len(manual))
switch = sum(1 for u in d["units"] for n in u["nodes"] if n["kind"] == "switch")
static = sum(1 for u in d["units"] for l in u["locals"] if l.get("static"))
pubm = sum(1 for u in d["units"] for f in u["functions"]
           if f.get("kind") in ("method", "static") and f.get("visibility") == "pub")
goto = sum(1 for u in d["units"] for n in u["nodes"] if n["kind"] == "goto")
assert feats["F-35"]["count"] == switch, (feats["F-35"], switch)
assert feats["F-38"]["count"] == static, (feats["F-38"], static)
assert feats["F-18"]["count"] == pubm, (feats["F-18"], pubm)
assert feats["F-36"]["count"] == goto, (feats["F-36"], goto)
assert all(v["count"] == 0 and v["units"] == 0 for v in manual)
# S1b: per-function calls/locals group the unit-level facts exactly.
gcall = sum(len(f.get("calls", [])) for u in d["units"] for f in u["functions"])
ucall = sum(len(u["calls"]) for u in d["units"])
assert gcall == ucall, (gcall, ucall)
glocal = sum(len(f.get("locals", [])) for u in d["units"] for f in u["functions"])
ulocal = sum(len(u["locals"]) for u in d["units"])
assert glocal == ulocal, (glocal, ulocal)
assert any(f.get("calls") for u in d["units"] for f in u["functions"])
assert any(f.get("locals") for u in d["units"] for f in u["functions"])
assert all(f.get("cname") for u in d["units"] for f in u["functions"])
assert all(f.get("kind") in ("free", "method", "static", "entry")
           for u in d["units"] for f in u["functions"])
assert any(f.get("kind") == "static"
           for u in d["units"] for f in u["functions"])
assert any(f.get("kind") == "entry"
           for u in d["units"] for f in u["functions"])
assert all(isinstance(f.get("has_goto"), bool)
           for u in d["units"] for f in u["functions"])
assert any(f.get("has_goto") for u in d["units"] for f in u["functions"])
assert all(isinstance(f.get("return_type"), str)
           for u in d["units"] for f in u["functions"])
assert all(isinstance(f.get("returns"), list)
           for u in d["units"] for f in u["functions"])
ret_nodes = sum(1 for u in d["units"] for n in u["nodes"] if n["kind"] == "return")
ret_grouped = sum(len(f["returns"]) for u in d["units"] for f in u["functions"])
assert ret_nodes == ret_grouped, (ret_nodes, ret_grouped)
assert all(isinstance(f.get("annotations"), list)
           for u in d["units"] for f in u["functions"])
assert any(f.get("annotations") for u in d["units"] for f in u["functions"])
assert all(f.get("qualified") for u in d["units"] for f in u["functions"])
assert any("::" in f["qualified"] for u in d["units"] for f in u["functions"])
assert all("body_span" in f for u in d["units"] for f in u["functions"])
spans = [f["body_span"] for u in d["units"] for f in u["functions"]]
assert all(sp is None or all(isinstance(sp.get(k), int)
           for k in ("start_line", "start_col", "end_line", "end_col"))
           for sp in spans)
assert sum(1 for sp in spans if sp) > 3000
assert all(t.get("qualified") for u in d["units"] for t in u["types"])
assert any("::" in t["qualified"] for u in d["units"] for t in u["types"])
assert all(isinstance(t.get("span"), dict)
           for u in d["units"] for t in u["types"])
assert all(isinstance(g.get("span"), dict)
           for u in d["units"] for g in u["globals"])
assert all(isinstance(p.get("span"), dict)
           for u in d["units"] for f in u["functions"]
           for p in f.get("params", []))
assert all(p.get("name")
           for u in d["units"] for f in u["functions"]
           for p in f.get("params", []))
assert all(isinstance(l.get("own"), bool)
           for u in d["units"] for l in u.get("locals", []))
assert all(isinstance(l.get("own"), bool)
           for u in d["units"] for f in u["functions"]
           for l in f.get("locals", []))
assert all(isinstance(c.get("span"), dict)
           for u in d["units"] for c in u.get("calls", []))
assert all(isinstance(c.get("args"), list)
           for u in d["units"] for c in u.get("calls", []))
assert all(isinstance(c.get("span"), dict)
           for u in d["units"] for f in u["functions"]
           for c in f.get("calls", []))
assert all(isinstance(c.get("args"), list)
           for u in d["units"] for f in u["functions"]
           for c in f.get("calls", []))
assert any(c.get("args") for u in d["units"] for c in u.get("calls", []))
assert all(isinstance(f.get("span"), dict)
           for u in d["units"] for t in u["types"] for f in t.get("fields", []))
assert allg, "no globals"
assert all(g.get("name") and "type" in g and g.get("visibility") in ("pub", "private")
           for g in allg), allg[:2]
PY
    then ok "wrapper: all source units in one document"; else bad "wrapper coverage"; fi
else
    bad "the wrapper failed: $(tail -3 "$work/all.err")"
fi

# A warm raw-facts cache must not change the interpreted document.
if CT_AST="$ct" TMPDIR="$work" CT_AUDIT_CACHE_DIR="$work/audit-cache" "$root/tools/ct_audit_all.py" --json >"$work/all-cache.json" 2>"$work/all-cache.err"; then
    if cmp -s "$work/all.json" "$work/all-cache.json"; then ok "audit cache: warm output is identical"; else bad "audit cache changed the document"; fi
else
    bad "the cached wrapper run failed: $(tail -3 "$work/all-cache.err")"
fi

mkdir -p "$work/empty"
if CT_AST="$ct" TMPDIR="$work" "$root/tools/ct_audit_all.py" --root "$work/empty" --json \
    >"$work/empty.json" 2>"$work/empty.err"; then
    bad "an empty source root was accepted"
elif [ -s "$work/empty.json" ]; then
    bad "an empty source root produced bytes on stdout"
else
    ok "an empty source root: rc=1, empty stdout"
fi

# S1b acceptance needs a negative that can fail: a fact document missing the
# new fields must be rejected by the layer checks (not silently accepted).
if python3 - "$root" <<'PY'
import os, sys
root = sys.argv[1]
sys.path.insert(0, os.path.join(root, "tools"))
import audit_annotations, audit_body_span, audit_call_spans, audit_decl_spans, audit_type_names
bad = {"units": [{
    "path": "x.ct", "namespace": "",
    "functions": [{"name": "f", "line": 1}],
    "types": [{"name": "T"}],
    "globals": [{"name": "g", "line": 1}],
    "calls": [{"callee": "f", "line": 1}],
    "nodes": [],
}]}
assert audit_annotations.check(bad)
assert audit_body_span.check(bad)
assert audit_call_spans.check(bad)
assert audit_decl_spans.check(bad)
assert audit_type_names.check(bad)
PY
then
    ok "negative: an incomplete S1b fact document is rejected"
else
    bad "negative: an incomplete S1b fact document was accepted"
fi

# D-46 route C gates (a)/(b): the rule table is coherent with the register /
# coverage / capability map, and every inferred rule has a fixture anchor that
# actually carries the syntax/construct it counts.
if python3 "$root/tools/audit_feature_rules.py" --check >"$work/rules.log" 2>&1; then
    ok "feature rule table: $(cat "$work/rules.log")"
else
    bad "feature rule table coherence: $(tail -2 "$work/rules.log")"
fi

if python3 - "$root" <<'PY'
import os, re, sys
root = sys.argv[1]
rows = [l.rstrip("\n").split("\t") for l in open(
    os.path.join(root, "tools/audit_feature_rules.tsv"), encoding="utf-8")][1:]
inferred = [r for r in rows if r[3] == "true"]
assert len(inferred) >= 10, len(inferred)
classes = {r[4] for r in inferred}
assert {"syntax", "semantic"} <= classes, classes
hits = 0
for r in inferred:
    fid, anchor, signal = r[0], r[6], r[7]
    path = os.path.join(root, anchor)
    assert os.path.exists(path), (fid, anchor)
    files = []
    if os.path.isdir(path):
        for dp, _dn, fn in os.walk(path):
            files += [os.path.join(dp, f) for f in fn
                      if f.endswith((".ct", ".h.ct", ".sh"))]
    else:
        files = [path]
    rx = re.compile(signal)
    if any(rx.search(open(f, encoding="utf-8", errors="ignore").read())
           for f in files):
        hits += 1
    else:
        raise AssertionError("anchor carries no %r signal: %s (%s)"
                             % (signal, fid, anchor))
assert hits == len(inferred), (hits, len(inferred))
PY
then
    ok "feature anchors: >=10 inferred F-IDs reconcile with their fixture anchors"
else
    bad "feature anchors do not reconcile with the coverage fixtures"
fi

# D-070 section 3 on the full tree: the selected kinds actually appear.
mkdir -p "$work/o2"
cat > "$work/kinds.py" <<'KPY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
kinds = {n["kind"] for u in d["units"] for n in u["nodes"]}
# SH-195 D4 (switch -> match) left the tree with zero `switch` statements, so
# the D-070 kind set is carried by `match` (the audit model still allows both).
need = {"if", "match", "for", "call", "return", "assignment"}
missing = need - kinds
assert not missing, sorted(missing)
KPY
if CT_CORE_DIR="$root/lib/core" TMPDIR="$work" "$ct" build --emit-c \
    --emit-model-all "$work/b.json" -o "$work/o2" -I selfhost/ct-ast \
    --ns-root selfhost/ct-ast selfhost/ct-ast/main.ct >"$work/build2.log" 2>&1 \
   && python3 "$work/kinds.py" "$work/b.json"; then
    ok "the full tree emits the D-070 node kinds"
else
    bad "the full-tree node kinds are incomplete ($(tail -2 "$work/build2.log"))"
fi

# D-070 types includes trait/ADT generic instances (tmpl >= 0 rows), not only
# the templates. The model writer must export the instantiated rows too.
probe="$root/selfhost/ct-ast/__audit_generic_probe.ct"
for spec in "test/ast/308_adt_generic_option/prog.ct:Opt_int" \
            "test/cases/36_generic_trait.ct:Iter_int"; do
    src=${spec%%:*}
    want=${spec##*:}
    cp "$root/$src" "$probe"
    rm -rf "$work/gout"
    mkdir -p "$work/gout"
    if CT_CORE_DIR="$root/lib/core" TMPDIR="$work" "$ct" build --emit-c \
        --emit-model-all "$work/gen.json" -o "$work/gout" -I selfhost/ct-ast \
        --ns-root selfhost/ct-ast "selfhost/ct-ast/__audit_generic_probe.ct" \
        >"$work/gen.log" 2>&1; then
        if python3 - "$work/gen.json" "$want" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
want = sys.argv[2]
names = [t.get("name") for u in d["units"] for t in u["types"]]
assert want in names, (want, names)
PY
        then
            ok "generic instance type exported: $want"
        else
            bad "generic instance type missing: $want ($(tail -2 "$work/gen.log"))"
        fi
    else
        bad "generic instance probe failed: $src ($(tail -2 "$work/gen.log"))"
    fi
    rm -f "$probe"
done
probe=""

echo "ct_audit_all: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
