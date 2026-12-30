#!/bin/sh
# SH-209 DG-09 stage II bundle (D-119): five Module slice singletons leave the
# file scope together.
#
# `build/Module.h.ct` kept nine (b) file-scope value definitions for the
# `Module` host slices plus the composition record `g_mslices`.  This bundle
# deletes the five `ModulePaths`/`ModuleScan`/`ModuleLayout`/`ModuleUnits`/
# `ModuleCc` slice singletons (`g_paths`, `g_scan`, `g_layout`, `g_modunits`,
# `g_cc`, register rows at lines 342-346) and holds the same process-lifetime
# instances in function-local `static` objects inside the existing
# `slices_init()` binder (`paths_session`, `scan_session`, `layout_session`,
# `modunits_session`, `cc_session`), wiring every slice to `g_mslices` and to
# its typed `struct Module *m` back-pointer.
#
# `static struct ModuleSlices g_mslices;` stays file-scope: it is the shared
# composition record every method reads (178 references at this commit), so
# localising it would need a new field/method or hundreds of call-site
# changes.  The other four slice stores (`g_options`, `g_build`, `g_load`,
# `g_finish`) and `g_module` stay file-scope for later slices.  `--class b`
# drops 74 -> 69 (five rows), `--register` diffs to 0, `ns_stateful_types`
# stays 15, `--class a` stays 0 and no new type/field/method/get()/`char *`/
# goto is introduced.
#
# The five hosts carry trait impls, so their trait-vptr initialisers move into
# the function-local statics through the emitter's existing `emit_vptr_stmts`
# path; the two-round seed re-sign, `check-seed` and the build behaviour
# fixtures gate that.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/moduleslices_state_check.py): no retired name in
#     code, g_mslices/g_options/g_build/g_load/g_finish/g_module stay
#     file-scope, exactly the five function-local statics in `slices_init()`
#     with all 10 wires kept, unit types/layouts/`use` clauses and trait impl
#     surfaces unchanged;
#   * the DG-09 gate: (a) 0, (b) 69 against the frozen 130 baseline, the
#     register lost only the five rows and diffs to 0;
#   * the compiler's own audit facts: the unit has exactly the six globals,
#     22 audit types, 101 functions and slices_init's five static locals;
#   * the behaviour: parser/semantics/emit/cfg fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_moduleslices_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209moduleslices.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/moduleslices: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/moduleslices_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/moduleslices_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the five Module slice singletons are slices_init() function-local statics ($(tail -n 1 "$work/check.out"))"
else
    bad "Module slice shape" "$(sed -n '1,12p' "$work/check.out")"
fi
for old in g_paths g_scan g_layout g_modunits g_cc; do
    if grep -q "static struct Module[A-Za-z]* $old;" selfhost/ct-ast/build/Module.h.ct; then
        bad "retired definition" "the file-scope $old definition is still in the unit"
    fi
done
if [ "$(grep -c 'static struct Module[A-Za-z]* [a-z]*_session;' selfhost/ct-ast/build/Module.h.ct)" -eq 5 ]; then
    ok "slices_init() holds its five function-local static sessions"
else
    bad "local sessions" "expected exactly 5 function-local static sessions in Module.h.ct"
fi
if grep -q 'static struct ModuleSlices g_mslices;' selfhost/ct-ast/build/Module.h.ct \
    && grep -q 'static struct ModuleOptions g_options;' selfhost/ct-ast/build/Module.h.ct \
    && grep -q 'static struct Module g_module;' selfhost/ct-ast/build/Module.h.ct; then
    ok "g_mslices/g_options/g_module stay file-scope for later slices"
else
    bad "kept file-scope data" "g_mslices, g_options or g_module left the file scope"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif awk -F '=' '/a_mutable_defs=/{split($2,a," "); print a[1]}' "$work/dg09a.out" | grep -qx 0; then
    ok "dg09 (a) scan: $(head -n 1 "$work/dg09a.out")"
else
    bad "dg09 (a) numbers" "$(head -2 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -n 1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=69*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
        *) bad "dg09 (b) numbers" "$first" ;;
    esac
else
    bad "dg09 (b) ratchet" "$(head -4 "$work/dg09b.out" | tr '\n' ' ')"
fi
if awk -F '\t' '$1=="b_mutable_defs"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 130 \
    && awk -F '\t' '$1=="ns_stateful_types"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 26; then
    ok "dg09 baseline still b=130 / types=26 (frozen snapshot, no raise)"
else
    bad "dg09 baseline" "the frozen b/types baseline moved"
fi
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/build/Module.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ')" = "g_build g_finish g_load g_module g_mslices g_options " ]; then
    ok "dg09 (b) register shape: Module.h.ct keeps only the six rows"
else
    bad "dg09 (b) register shape" "Module.h.ct register rows are not exactly the six kept rows"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -n 1 "$work/dg09r.out")
    case $first in
        *rows=69*scan=69*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_moduleslices: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# --- the compiler's own audit facts for the unit -----------------------------
if python3 tools/ct_audit_all.py --ct "$ct" --no-cache >"$work/facts.json" 2>"$work/facts.err"; then
    python3 - "$work/facts.json" >"$work/facts.out" 2>&1 <<'PY_END'
import json
import sys
d = json.load(open(sys.argv[1]))
units = {u["path"]: u for u in d["units"]}
u = units["selfhost/ct-ast/build/Module.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
want_g = ["g_build", "g_finish", "g_load", "g_module", "g_mslices",
          "g_options"]
assert gnames == want_g, "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
assert len(types) == 22, "unit type surface changed: %d" % len(types)
raw = u["functions"]
assert len(raw) == 101, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert fns["slices_init"]["kind"] == "method", "slices_init kind changed"
assert fns["slices_init"]["target"] == "struct build_Module", \
    "slices_init target changed: %s" % fns["slices_init"]["target"]
locs = [x for x in fns["slices_init"].get("locals", []) if x.get("static")]
want = ["paths_session", "scan_session", "layout_session",
        "modunits_session", "cc_session"]
assert sorted(x["name"] for x in locs) == sorted(want), \
    "slices_init function-local statics changed: %s" % locs
print("audit facts: Module.h.ct has exactly the six globals, 22 audit types, "
      "101 functions and slices_init holds the five static local sessions")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- behaviour fixtures -------------------------------------------------------
for probe in p84_syntax p86_tokens p86_adt_generic p86_docs p69_calls \
             p70_switch p68_exprtypes p70_cfg p88_emit; do
    if [ ! -f "test/ast/$probe.sh" ]; then
        bad "$probe" "fixture script is missing"
        continue
    fi
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (build/semantics behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_moduleslices: OK"
exit "$fail"
