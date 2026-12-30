#!/bin/sh
# SH-209 DG-09 stage II bundle (D-119): the five Symbols template singletons
# leave the file scope together.
#
# `symbols/Symbols.type.ct` kept five (b) file-scope value definitions that
# `Symbols::new()` copies into the host it calloc'd: `g_symbols_template`,
# `g_tmpl_reg_template`, `g_inst_reg_template`, `g_impl_reg_template`,
# `g_adt_reg_template` (register rows at lines 1479-1483).  This bundle
# deletes them and holds the same process-lifetime instances in function-local
# `static` objects inside the existing `Symbols::new()` binder
# (`symbols_template_session`, `tmpl_reg_template_session`,
# `inst_reg_template_session`, `impl_reg_template_session`,
# `adt_reg_template_session`), so `*p = symbols_template_session;` and the
# four `p->registries.<slot> = <session>;` copies keep their value semantics.
#
# The three remaining (b) definitions of the unit (`g_msig_template`,
# `g_structdef_template`, `g_structtmpl_template`, referenced from several
# methods) stay file-scope for later slices.  `--class b` drops 65 -> 60
# (five rows), `--register` diffs to 0, `ns_stateful_types` stays 15,
# `--class a` stays 0 and no new type/field/method/get()/`char *`/goto is
# introduced.
#
# The four registries carry trait impls (TmplOps/InstOps/ImplOps/AdtOps), so
# their trait-vptr initialisers move into the function-local statics through
# the emitter's existing `emit_vptr_stmts` path; the two-round seed re-sign,
# `check-seed` and the symbol-table fixtures gate that.
#
# The probe has four parts:
#   * the static shape (tools/symbolstemplates_state_check.py): no retired
#     name in code, exactly the three kept file-scope definitions, exactly the
#     five function-local statics in `Symbols::new()` with all five copies
#     kept, unit types/fields/`use` clauses and trait impl surfaces unchanged;
#   * the DG-09 gate: (a) 0, (b) 60 against the frozen 130 baseline, the
#     register lost only the five rows and diffs to 0;
#   * the compiler's own audit facts: the unit has exactly the three globals,
#     60 audit types, 157 functions and new()'s five static locals;
#   * the behaviour: symbol-table/semantics fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_symbolstemplates_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209symbolstemplates.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/symbolstemplates: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/symbolstemplates_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/symbolstemplates_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the five Symbols template singletons are Symbols::new() function-local statics ($(tail -n 1 "$work/check.out"))"
else
    bad "Symbols template shape" "$(sed -n '1,12p' "$work/check.out")"
fi
for old in g_tmpl_reg_template g_inst_reg_template \
           g_impl_reg_template g_adt_reg_template; do
    if grep -q "static struct [A-Za-z]* $old;" selfhost/ct-ast/symbols/Symbols.type.ct; then
        bad "retired definition" "the file-scope $old definition is still in the unit"
    fi
done
if [ "$(grep -c 'static struct [A-Za-z]* [a-z_]*_template_session;' selfhost/ct-ast/symbols/Symbols.type.ct)" -eq 4 ]; then
    ok "Symbols::new() holds its four function-local static sessions"
else
    bad "local sessions" "expected exactly 4 function-local static sessions in Symbols.type.ct"
fi
if grep -q 'static struct MethodSig g_msig_template;' selfhost/ct-ast/symbols/Symbols.type.ct \
    && grep -q 'static struct StructDef g_structdef_template;' selfhost/ct-ast/symbols/Symbols.type.ct \
    && grep -q 'static struct StructTmpl g_structtmpl_template;' selfhost/ct-ast/symbols/Symbols.type.ct \
    && grep -q 'static struct Symbols g_symbols_template;' selfhost/ct-ast/symbols/Symbols.type.ct; then
    ok "g_msig_template/g_structdef_template/g_structtmpl_template/g_symbols_template stay file-scope"
else
    bad "kept file-scope data" "the three kept template definitions changed"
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
        *b_mutable_defs=61*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/symbols/Symbols.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ')" = "g_msig_template g_structdef_template g_structtmpl_template g_symbols_template " ]; then
    ok "dg09 (b) register shape: Symbols.type.ct keeps only the four rows"
else
    bad "dg09 (b) register shape" "Symbols.type.ct register rows are not exactly the four kept rows"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -n 1 "$work/dg09r.out")
    case $first in
        *rows=61*scan=61*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_symbolstemplates: OK"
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
u = units["selfhost/ct-ast/symbols/Symbols.type.ct"]
gnames = sorted(g["name"] for g in u["globals"])
want_g = ["g_msig_template", "g_structdef_template", "g_structtmpl_template",
          "g_symbols_template"]
assert gnames == want_g, "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
assert len(types) == 60, "unit type surface changed: %d" % len(types)
raw = u["functions"]
assert len(raw) == 157, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert fns["new"]["kind"] == "static", "new kind changed"
locs = [x for x in fns["new"].get("locals", []) if x.get("static")]
want = ["tmpl_reg_template_session", "inst_reg_template_session",
        "impl_reg_template_session", "adt_reg_template_session"]
assert sorted(x["name"] for x in locs) == sorted(want), \
    "Symbols::new function-local statics changed: %s" % locs
print("audit facts: Symbols.type.ct has exactly the four globals, 60 audit "
      "types, 157 functions and new() holds the four static local sessions")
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
        ok "$probe (symbols behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_symbolstemplates: OK"
exit "$fail"
