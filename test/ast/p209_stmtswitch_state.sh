#!/bin/sh
# SH-209 DG-09 stage II: the StmtSwitchHost host leaves the file scope.
#
# `grammar/StmtSwitch.type.ct` kept its `StmtSwitchHost` instance in the
# file-scope value definition
# `static struct StmtSwitchHost g_stmt_switch;` (D-117 (b), register row
# `selfhost/ct-ast/grammar/StmtSwitch.type.ct:155 g_stmt_switch`).  The slice
# deletes that definition (and its R3-3 comment) and holds the same
# process-lifetime instance in a function-local `static struct StmtSwitchHost`
# inside the existing `StmtSwitchNs::host()` accessor.  `--class b` drops
# 114 -> 113 and the register diffs to 0.  `ns_stateful_types` drops 17 -> 16:
# `StmtSwitchNs` is still a zero-field namespace with no file-scope data left
# to reach.
#
# `StmtSwitchNs::host()` already is the host accessor (Stmt.h.ct:4405 binds
# `g_stmt.slices.switch_ = StmtSwitchNs::host();`); its name, signature and
# visibility are unchanged, and host() stays the ONLY member of the namespace
# (no new get()/method is added).  `StmtSwitchHost` has ONE trait impl
# (`impl StmtSwitch for StmtSwitchHost`, 8 instance methods), so the generated C
# carries the `__grammar_stmtswitch_vptr` trait-vptr static initialiser: the
# function-local static is initialised through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host`, and the one/two/three-vptr stage II host slices, verified by
# the two-round seed re-sign and `check-seed`.  No new type, field, method,
# `char *` or goto is added; no static method through an instance handle
# (D-116); the 8 trait-impl instance methods, the `impl Stmt` surface of the
# same unit (2 methods + the static `ensure_label_rows` helper) and the
# `StmtSwitchHost` three-declarator layout (e, switch_depth, case_hi, defined
# in StmtCore.type.ct:260) are untouched.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/stmtswitch_state_check.py): no g_stmt_switch, no
#     file-scope data left in the unit, exactly one `StmtSwitchNs::host()`
#     returning its single function-local static, the namespace's one static
#     member, the 8 trait-impl instance methods, the 3 `impl Stmt` members and
#     the StmtCore-declared 3-field layout;
#   * the DG-09 gate: (a) 0, (b) 113 against the frozen 130 baseline, the
#     register lost only the g_stmt_switch row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global,
#     host() is a static member, the StmtSwitch trait members stay instance
#     methods, StmtSwitchNs has no fields and StmtSwitchHost has 3 declarators;
#   * the behaviour: switch/case ranges/labels/goto fixtures and the
#     duplicate-case diagnostic stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_stmtswitch_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209stmtswitch.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/stmtswitch: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/stmtswitch_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/stmtswitch_state_check.py --check >"$work/check.out" 2>&1; then
    ok "StmtSwitchHost has no g_stmt_switch file-scope value and host() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "StmtSwitch shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_stmt.slices.switch_ = StmtSwitchNs::host();' selfhost/ct-ast/grammar/Stmt.h.ct; then
    ok "the cross-unit StmtSwitchNs::host() caller is unchanged"
else
    bad "cross-unit caller" "Stmt.h.ct no longer binds g_stmt.slices.switch_ through StmtSwitchNs::host()"
fi
if grep -q 'static struct StmtSwitchHost g_stmt_switch' selfhost/ct-ast/grammar/StmtSwitch.type.ct; then
    bad "retired definition" "the file-scope g_stmt_switch definition is still in the unit"
else
    ok "the file-scope g_stmt_switch definition is gone"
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
    first=$(head -1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=113*baseline=130*ns_stateful_types=16*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/StmtSwitch.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_stmt_switch'; then
    bad "dg09 (b) register shape" "the retired g_stmt_switch row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/StmtSwitch.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "StmtSwitch.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: StmtSwitch.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=113*scan=113*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_stmtswitch: OK"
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
unit = [u for u in d["units"]
        if u["path"] == "selfhost/ct-ast/grammar/StmtSwitch.type.ct"]
assert len(unit) == 1, "StmtSwitch.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals appeared: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "host" in fns, "StmtSwitchNs::host() is gone"
assert fns["host"]["kind"] == "static", fns["host"]
want = ["parse_switch_body", "parse_case_value", "parse_label", "label_ahead",
        "label_find", "parse_named_label", "parse_goto", "map_fold_num"]
missing = [n for n in want if n not in fns]
assert not missing, "StmtSwitchHost methods missing: %s" % missing
static = [n for n in want if fns[n]["kind"] == "static"]
assert not static, "a StmtSwitch trait member became static: %s" % static
stmt_surface = ["ensure_label_capacity", "ensure_goto_capacity",
                "ensure_label_rows"]
for name in stmt_surface:
    assert name in fns, "impl Stmt::%s() is gone" % name
assert fns["ensure_label_rows"]["kind"] == "static", fns["ensure_label_rows"]
for name in stmt_surface[:2]:
    assert fns[name]["kind"] == "method", fns[name]
tys = {t["name"]: t for t in u["types"]}
ns = [n for n in tys if n.endswith("StmtSwitchNs")]
assert len(tys) == 1 and len(ns) == 1, "unit types changed: %s" % sorted(tys)
assert len(tys[ns[0]]["fields"]) == 0, \
    "StmtSwitchNs gained fields: %s" % tys[ns[0]]["fields"]
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/StmtCore.type.ct"]
assert len(core) == 1, "StmtCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("StmtSwitchHost")]
assert len(defs) == 1, "expected one StmtSwitchHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 3, \
    "StmtSwitchHost field count changed: %s" % defs[0]["fields"]
print("audit facts: StmtSwitch.type.ct has no file-scope global, host() is a "
      "static member, the 8 StmtSwitch trait methods stay instance methods, "
      "the impl Stmt 2 methods + 1 static helper stay, one zero-field "
      "StmtSwitchNs remains and StmtSwitchHost keeps its 3 declarators")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- switch/label/goto behaviour: fixture outputs and the case diagnostic ----
for fixture in 28_switch 32_goto 41_case_range 100_loop_contextual_label \
               77_closure_goto p40_return_case; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "switch/label/goto fixture $fixture runs to its pinned output"
    else
        bad "switch/label/goto fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
for probe in p70_switch p70_cfg p38_probe p84_match; do
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (duplicate-case diagnostic / switch control flow / stmt probe / match arms)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_stmtswitch: OK"
exit "$fail"
