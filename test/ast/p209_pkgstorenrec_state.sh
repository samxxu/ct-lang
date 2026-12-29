#!/bin/sh
# SH-209 DG-09 stage II: the PkgStoreNsRec host leaves the file scope.
#
# `pkg/PkgStore.type.ct` kept its `PkgStoreNsRec` instance in the file-scope
# value definition `static struct PkgStoreNsRec g_ct_PkgStoreNsRec;` (D-117
# (b), register row `selfhost/ct-ast/pkg/PkgStore.type.ct:610
# g_ct_PkgStoreNsRec`).  The slice deletes that definition and holds the same
# process-lifetime instance in a function-local `static struct PkgStoreNsRec
# pkg_store_ns_rec_session;` inside the existing `PkgStoreNsRec::get()`
# accessor, which returns its address.  `--class b` drops 103 -> 102 and the
# register diffs to 0.  `ns_stateful_types` stays 15 (the type ends in `NsRec`,
# not `Ns`).  After this slice the unit has no mutable file-scope data left:
# only the two const tables `g_hexd` / `g_sha_k` remain.
#
# `PkgStoreNsRec` carries `use ct_PkgStoreNsRecOps;`, whose one instance method
# is `pkgo_copy_tree_rec`.  `PkgStoreNs::pkgo_copy_tree` keeps its static
# wrapper and the `struct PkgStoreNsRec *ns = PkgStoreNsRec::get();` /
# `ns->pkgo_copy_tree_rec(self_, src, dst)` call surface.
# `PkgStoreNsRec::get()` keeps its name, `pub static` visibility and
# `struct PkgStoreNsRec *` signature; `impl PkgStoreNsRec` keeps the existing
# static helper `pkgo_copy_tree_done` and `get()`, with no instance member
# added (no new get()/type/field/method, no `char *`/goto, no D-116 static
# method through an instance handle).  The emitter's `emit_vptr_stmts` path
# already initialises the function-local static of `EmitBoundary.c`'s `entry`,
# `StmtMatch.c`'s `match_host` and the earlier stage II host slices; this
# slice relies on the same path, verified by the two-round seed re-sign,
# `check-seed` and the package manager behaviour fixtures.  The previous
# `PkgShaNsRec` migration stays function-scope; `g_pkg` / `g_pat` are
# untouched.
#
# The probe has four parts:
#   * the static shape (tools/pkgstorenrec_state_check.py): no
#     g_ct_PkgStoreNsRec, no mutable file-scope data, PkgStoreNsRec::get()
#     returns its single function-local static, the 7 type layouts,
#     impl PkgStoreNsRec (get + pkgo_copy_tree_done as statics, no instance
#     member), the ct_PkgStoreNsRecOps trait declaration/impl, the wrapper call
#     surface and the inherited PkgShaNsRec function-local slot;
#   * the DG-09 gate: (a) 0, (b) 102 against the frozen 130 baseline, the
#     register lost the last PkgStore.type.ct row and still diffs to 0;
#   * the compiler's own audit facts: the unit's globals are the two const
#     tables only, PkgStoreNsRec's trait body is one instance method, get and
#     pkgo_copy_tree_done stay static, and the type surface is unchanged;
#   * the behaviour: the package copy-tree walk / deep dependency / long store
#     path / install / index-refresh probes stay green; the full
#     `test/pkg/run.sh` suite is run separately in the slice evidence.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_pkgstorenrec_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209pkgstorenrec.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/pkgstorenrec: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/pkgstorenrec_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/pkgstorenrec_state_check.py --check >"$work/check.out" 2>&1; then
    ok "PkgStoreNsRec has no g_ct_PkgStoreNsRec file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "PkgStoreNsRec shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'struct PkgStoreNsRec *ns = PkgStoreNsRec::get();' selfhost/ct-ast/pkg/PkgStore.type.ct \
    && grep -Fq 'return ns->pkgo_copy_tree_rec(self_, src, dst);' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    ok "the PkgStoreNsRec::get() call surface in the unit is unchanged"
else
    bad "call surface" "PkgStore.type.ct lost the PkgStoreNsRec::get() wrapper bind/call"
fi
if grep -q 'static struct PkgStoreNsRec g_ct_PkgStoreNsRec' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    bad "retired definition" "the file-scope g_ct_PkgStoreNsRec definition is still in the unit"
else
    ok "the file-scope g_ct_PkgStoreNsRec definition is gone"
fi
if grep -q 'static struct PkgStoreNsRec pkg_store_ns_rec_session;' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    ok "PkgStoreNsRec::get() holds its function-local static pkg_store_ns_rec_session"
else
    bad "g_ct_PkgStoreNsRec holder" "PkgStoreNsRec::get() lost its function-local static"
fi
if grep -q 'static struct PkgShaNsRec g_ct_PkgShaNsRec' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    bad "previous slice regressed" "g_ct_PkgShaNsRec reappeared in the unit"
elif grep -q 'static struct PkgShaNsRec pkg_sha_ns_rec_session;' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    ok "the previous slice's PkgShaNsRec function-local holding slot is untouched"
else
    bad "previous slice" "PkgShaNsRec lost its function-local holding slot"
fi
if grep -Fq 'pub struct Pkg g_pkg;' selfhost/ct-ast/pkg/PkgText.h.ct \
    && grep -Fq 'static struct PatCtx g_pat;' selfhost/ct-ast/grammar/StmtMatch.type.ct; then
    ok "g_pkg and g_pat are untouched"
else
    bad "g_pkg/g_pat" "g_pkg or g_pat definition moved"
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
        *b_mutable_defs=100*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/pkg/PkgStore.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_ct_PkgStoreNsRec'; then
    bad "dg09 (b) register shape" "the retired g_ct_PkgStoreNsRec row is still registered"
elif [ "$(awk -F '\t' '$1=="selfhost/ct-ast/pkg/PkgStore.type.ct"' tools/gates/dg09-b-register.tsv | wc -l | tr -d ' ')" != 0 ]; then
    bad "dg09 (b) register shape" "PkgStore.type.ct still has (b) rows in the register"
else
    ok "dg09 (b) register shape: PkgStore.type.ct has no (b) rows left"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=100*scan=100*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_pkgstorenrec: OK"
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
u = units["selfhost/ct-ast/pkg/PkgStore.type.ct"]
gnames = [g["name"] for g in u["globals"]]
assert gnames == ["g_hexd", "g_sha_k"], \
    "file-scope globals changed: %s" % gnames
assert "g_ct_PkgStoreNsRec" not in gnames, \
    "g_ct_PkgStoreNsRec is still a global"
assert "g_ct_PkgShaNsRec" not in gnames, \
    "g_ct_PkgShaNsRec is still a global"
fns = {f["name"]: f for f in u["functions"]}
assert "pkgo_copy_tree_rec" in fns and \
    fns["pkgo_copy_tree_rec"]["kind"] == "method", \
    "pkgo_copy_tree_rec is no longer an instance method: %s" % fns.get("pkgo_copy_tree_rec")
assert "pkgo_copy_tree" in fns and fns["pkgo_copy_tree"]["kind"] == "static", \
    "PkgStoreNs::pkgo_copy_tree is no longer static: %s" % fns.get("pkgo_copy_tree")
assert "pkgo_copy_tree_done" in fns and \
    fns["pkgo_copy_tree_done"]["kind"] == "static", \
    "pkgo_copy_tree_done is no longer static: %s" % fns.get("pkgo_copy_tree_done")
assert "get" in fns and fns["get"]["kind"] == "static", \
    "PkgStoreNsRec::get is no longer static: %s" % fns.get("get")
tys = {t["name"]: t for t in u["types"]}
want_types = ["pkg_PkgStoreNs", "pkg_PkgShaNs", "pkg_PkgStore", "pkg_Sha256",
              "pkg_ShaPaths", "pkg_PkgShaNsRec", "pkg_PkgStoreNsRec",
              "pkg_ct_PkgShaNsRecOps", "pkg_ct_PkgStoreNsRecOps"]
assert sorted(tys) == sorted(want_types), "unit type surface changed: %s" % sorted(tys)
rec = tys["pkg_PkgStoreNsRec"]
assert rec["kind"] == "struct", "PkgStoreNsRec is no longer a struct"
assert [f["name"] for f in rec["fields"]] == [], \
    "PkgStoreNsRec gained fields: %s" % rec["fields"]
assert sorted((m["name"], m["kind"]) for m in rec["methods"]) == \
    [("get", "static"), ("pkgo_copy_tree_done", "static")], \
    "PkgStoreNsRec methods changed: %s" % rec["methods"]
ops = tys["pkg_ct_PkgStoreNsRecOps"]
assert ops["kind"] == "trait", "ct_PkgStoreNsRecOps is no longer a trait"
assert [m["name"] for m in ops["methods"]] == ["pkgo_copy_tree_rec"], \
    "ct_PkgStoreNsRecOps methods changed: %s" % ops["methods"]
assert tys["pkg_PkgShaNsRec"]["kind"] == "struct", \
    "PkgShaNsRec is no longer a struct"
print("audit facts: PkgStore.type.ct globals are only the g_hexd and g_sha_k "
      "const tables; PkgStoreNsRec keeps 0 fields and the get/"
      "pkgo_copy_tree_done statics, pkgo_copy_tree_rec stays the "
      "ct_PkgStoreNsRecOps instance method, and the unit's type surface is "
      "unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- package-manager behaviour: copy-tree walk, deep paths, install, index ---
if CT_AST="$ct" bash test/pkg/pkg31_sha_collect_store.sh >"$work/pkg31sha.out" 2>"$work/pkg31sha.err"; then
    ok "pkg31_sha_collect_store (store digest walks lstat, rejects links and keeps the exclusion scope)"
else
    bad "pkg31_sha_collect_store" "$(cat "$work/pkg31sha.out" "$work/pkg31sha.err" | tail -8)"
fi
if CT_AST="$ct" bash test/pkg/pkg31_deep_path.sh >"$work/pkg31deep.out" 2>"$work/pkg31deep.err"; then
    ok "pkg31_deep_path (get/verify/index walk a >512-byte package directory through sha_collect and copy_tree)"
else
    bad "pkg31_deep_path" "$(cat "$work/pkg31deep.out" "$work/pkg31deep.err" | tail -8)"
fi
if CT_AST="$ct" bash test/pkg/pkg32_long_dep.sh >"$work/pkg32.out" 2>"$work/pkg32.err"; then
    ok "pkg32_long_dep (a >512-byte dep spec copies the deep package through pkgo_copy_tree)"
else
    bad "pkg32_long_dep" "$(cat "$work/pkg32.out" "$work/pkg32.err" | tail -8)"
fi
if CT_AST="$ct" bash test/pkg/pkg33_long_store.sh >"$work/pkg33.out" 2>"$work/pkg33.err"; then
    ok "pkg33_long_store (a >512-byte store/lock/index path through pkg_store/pkgo_copy_tree)"
else
    bad "pkg33_long_store" "$(cat "$work/pkg33.out" "$work/pkg33.err" | tail -8)"
fi
if CT_AST="$ct" bash test/pkg/pkg17_thirdparty.sh >"$work/pkg17.out" 2>"$work/pkg17.err"; then
    ok "pkg17_thirdparty (third-party fetch/install tree copy)"
else
    bad "pkg17_thirdparty" "$(cat "$work/pkg17.out" "$work/pkg17.err" | tail -8)"
fi
if CT_AST="$ct" bash test/pkg/pkg18_index_refresh.sh >"$work/pkg18.out" 2>"$work/pkg18.err"; then
    ok "pkg18_index_refresh (index refresh over the shared store tree)"
else
    bad "pkg18_index_refresh" "$(cat "$work/pkg18.out" "$work/pkg18.err" | tail -8)"
fi
[ "$fail" -eq 0 ] && echo "p209_pkgstorenrec: OK"
exit "$fail"
