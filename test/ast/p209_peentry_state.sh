#!/bin/sh
# SH-209 DG-09 stage II bundle (D-119): the five PeEntry hook tables leave
# the file scope together.
#
# `semantics/ParseEntry.h.ct` kept six (b) file-scope value definitions in
# one file, same `PeEntry::bind()` companion domain: `g_own`, `g_leak`,
# `g_probe`, `g_ty`, `g_extra` and `g_sem` (register rows at lines 342-347).
# This bundle deletes the five hook tables and holds the same process-lifetime
# instances in function-local `static` objects inside the existing
# `PeEntry::bind()` binder (`own_session`, `leak_session`, `probe_session`,
# `ty_session`, `extra_session`), wiring every callback field and every
# `g_sem.<slot>` pointer to the local session address.  `static struct PsSem
# g_sem;` stays file-scope for a later slice.  `--class b` drops 79 -> 74
# (five rows), `--register` diffs to 0, `ns_stateful_types` stays 15, `--class
# a` stays 0 and no new type/field/method/get()/`char *`/goto is introduced.
#
# The five host types are plain callback tables (no trait impl), so no vptr
# initialiser moves; the two-round seed re-sign, `check-seed`, the DG-09
# ratchet and the parser/semantics behaviour fixtures gate the rest.
# `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/peentry_state_check.py): no retired name in
#     code, exactly g_sem stays file-scope, exactly the five function-local
#     statics in PeEntry::bind with all 52 callback wires and the five g_sem
#     pointer wires kept, unit types/layouts/imports and impl surface
#     unchanged;
#   * the DG-09 gate: (a) 0, (b) 74 against the frozen 130 baseline, the
#     register lost only the five rows and diffs to 0;
#   * the compiler's own audit facts: the unit has exactly the g_sem global,
#     2 audit types, 48 functions (1 static, PeEntry::bind) and bind's five
#     static local sessions;
#   * the behaviour: syntax, tokens, generic ADTs, docs, calls, switch,
#     expression types and CFG fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_peentry_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209peentry.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/peentry: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/peentry_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/peentry_state_check.py --check >"$work/check.out" 2>&1; then
    ok "the five PeEntry hook tables are PeEntry::bind() function-local statics ($(tail -n 1 "$work/check.out"))"
else
    bad "PeEntry hook shape" "$(sed -n '1,12p' "$work/check.out")"
fi
for old in g_own g_leak g_probe g_ty g_extra; do
    if grep -q "static struct Ps[A-Za-z]* $old;" selfhost/ct-ast/semantics/ParseEntry.h.ct; then
        bad "retired definition" "the file-scope $old definition is still in the unit"
    fi
done
if ! grep -q 'static struct PsOwnHooks g_own;' selfhost/ct-ast/semantics/ParseEntry.h.ct \
    && ! grep -q 'static struct PsLeakHooks g_leak;' selfhost/ct-ast/semantics/ParseEntry.h.ct \
    && ! grep -q 'static struct PsMemProbe g_probe;' selfhost/ct-ast/semantics/ParseEntry.h.ct \
    && ! grep -q 'static struct PsTyHooks g_ty;' selfhost/ct-ast/semantics/ParseEntry.h.ct \
    && ! grep -q 'static struct PsTyExtra g_extra;' selfhost/ct-ast/semantics/ParseEntry.h.ct; then
    ok "all five file-scope definitions are gone"
else
    bad "retired definitions" "one of the five file-scope definitions is still present"
fi
if [ "$(grep -c 'static struct Ps[A-Za-z]* [a-z]*_session;' selfhost/ct-ast/semantics/ParseEntry.h.ct)" -eq 5 ]; then
    ok "PeEntry::bind() holds its five function-local static sessions"
else
    bad "local sessions" "expected exactly 5 function-local static sessions in ParseEntry.h.ct"
fi
if grep -q 'static struct PsSem g_sem;' selfhost/ct-ast/semantics/ParseEntry.h.ct; then
    ok "g_sem stays file-scope for a later slice"
else
    bad "kept file-scope data" "g_sem left the file scope"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif awk -F '=' '/a_mutable_defs=/{split($2,a," "); print a[1]}' "$work/dg09a.out" | grep -qx 0; then
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out")"
else
    bad "dg09 (a) numbers" "$(head -2 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -n 1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=74*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/semantics/ParseEntry.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ')" = "g_sem " ]; then
    ok "dg09 (b) register shape: ParseEntry.h.ct keeps only the g_sem row"
else
    bad "dg09 (b) register shape" "ParseEntry.h.ct register rows are not exactly g_sem"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -n 1 "$work/dg09r.out")
    case $first in
        *rows=74*scan=74*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_peentry: OK"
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
u = units["selfhost/ct-ast/semantics/ParseEntry.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
assert gnames == ["g_sem"], "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
assert len(types) == 2, "unit type surface changed: %s" % types
raw = u["functions"]
assert len(raw) == 48, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert fns["bind"]["kind"] == "static", "bind kind changed"
assert fns["bind"]["target"] == "struct semantics_PeEntry", \
    "bind target changed: %s" % fns["bind"]["target"]
locs = [x for x in fns["bind"].get("locals", []) if x.get("static")]
want = ["own_session", "leak_session", "probe_session", "ty_session",
        "extra_session"]
assert sorted(x["name"] for x in locs) == sorted(want), \
    "PeEntry::bind function-local statics changed: %s" % locs
statics = [f["name"] for f in raw if f["kind"] == "static"]
assert statics == ["bind"], "static method set changed: %s" % statics
free = [f["name"] for f in raw if f["kind"] == "free"]
assert len(free) == 47, "free adapter count changed: %d" % len(free)
print("audit facts: ParseEntry.h.ct has exactly the g_sem global, 2 audit "
      "types, 48 functions (1 static PeEntry::bind, 47 free adapters) and "
      "bind holds the five static local sessions")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- parser/semantics behaviour ----------------------------------------------
for probe in p84_syntax p86_tokens p86_adt_generic p86_docs p69_calls \
             p70_switch p68_exprtypes p70_cfg; do
    if [ ! -f "test/ast/$probe.sh" ]; then
        bad "$probe" "fixture script is missing"
        continue
    fi
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (parser/semantics behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_peentry: OK"
exit "$fail"
