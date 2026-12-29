#!/bin/sh
# SH-209 DG-09 stage II: the PkgShaNsRec host leaves the file scope.
#
# `pkg/PkgStore.type.ct` kept its `PkgShaNsRec` instance in the file-scope
# value definition `static struct PkgShaNsRec g_ct_PkgShaNsRec;` (D-117 (b),
# register row `selfhost/ct-ast/pkg/PkgStore.type.ct:449 g_ct_PkgShaNsRec`).
# The slice deletes that definition and holds the same process-lifetime
# instance in a function-local `static struct PkgShaNsRec
# pkg_sha_ns_rec_session;` inside the existing `PkgShaNsRec::get()` accessor,
# which returns its address.  `--class b` drops 105 -> 104 (104 -> 102 after
# the following PkgStoreNsRec slice) and the register diffs to 0.
# `ns_stateful_types` stays 15 (the type ends in `NsRec`, not
# `Ns`).  The following slice migrates the unit's other file-scope (b) value,
# `g_ct_PkgStoreNsRec`, so the unit ends with no mutable file-scope data; this
# probe pins that final state too (only the g_hexd/g_sha_k const tables).
#
# `PkgShaNsRec` carries `use ct_PkgShaNsRecOps;`, whose one instance method is
# `sha_collect_rec`.  `PkgShaNs::sha_collect` keeps its static wrapper and the
# `struct PkgShaNsRec *ns = PkgShaNsRec::get();` /
# `ns->sha_collect_rec(dir, rel, sp)` call surface.  `PkgShaNsRec::get()` keeps
# its name, `pub static` visibility and `struct PkgShaNsRec *` signature;
# `impl PkgShaNsRec` keeps the existing static inline `ror32` helper and
# `get()`, with no instance member added (no new get()/type/field/method,
# no `char *`/goto, no D-116 static method through an instance handle).  The
# emitter's `emit_vptr_stmts` path already initialises the function-local
# static of `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host` and the
# earlier stage II host slices; this slice relies on the same path, verified
# by the two-round seed re-sign, `check-seed` and the package manager
# behaviour fixtures.  `g_pkg` / `g_pat` are untouched.
#
# The probe has four parts:
#   * the static shape (tools/pkgsha_state_check.py): no g_ct_PkgShaNsRec, the
#     unit has no mutable file-scope data left,
#     PkgShaNsRec::get() returns its single function-local static, the 7 type
#     layouts, impl PkgShaNsRec (ror32 + get as statics, no instance member),
#     the ct_PkgShaNsRecOps trait declaration/impl and the wrapper call surface;
#   * the DG-09 gate: (a) 0, (b) 102 against the frozen 130 baseline, the
#     register has no PkgStore.type.ct rows left and still diffs to 0;
#   * the compiler's own audit facts: the unit's globals are only the two const
#     tables, the PkgShaNsRec methods stay ror32/get static, sha_collect_rec
#     stays an instance method and the type surface is unchanged;
#   * the behaviour: the SHA store walk / symlink digest, deep dependency,
#     long store path, rotate helper and sha cleanup probes stay green; the
#     full `test/pkg/run.sh` suite is run separately in the slice evidence.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_pkgsha_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209pkgsha.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/pkgsha: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/pkgsha_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/pkgsha_state_check.py --check >"$work/check.out" 2>&1; then
    ok "PkgShaNsRec has no g_ct_PkgShaNsRec file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "PkgShaNsRec shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'struct PkgShaNsRec *ns = PkgShaNsRec::get();' selfhost/ct-ast/pkg/PkgStore.type.ct \
    && grep -Fq 'return ns->sha_collect_rec(dir, rel, sp);' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    ok "the PkgShaNsRec::get() call surface in the unit is unchanged"
else
    bad "call surface" "PkgStore.type.ct lost the PkgShaNsRec::get() wrapper bind/call"
fi
if grep -q 'static struct PkgShaNsRec g_ct_PkgShaNsRec' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    bad "retired definition" "the file-scope g_ct_PkgShaNsRec definition is still in the unit"
else
    ok "the file-scope g_ct_PkgShaNsRec definition is gone"
fi
if grep -q 'static struct PkgShaNsRec pkg_sha_ns_rec_session;' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    ok "PkgShaNsRec::get() holds its function-local static pkg_sha_ns_rec_session"
else
    bad "g_ct_PkgShaNsRec holder" "PkgShaNsRec::get() lost its function-local static"
fi
if grep -q 'static struct PkgStoreNsRec g_ct_PkgStoreNsRec;' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    bad "unit file-scope data" "g_ct_PkgStoreNsRec is still a file-scope value"
elif grep -q 'static struct PkgStoreNsRec pkg_store_ns_rec_session;' selfhost/ct-ast/pkg/PkgStore.type.ct; then
    ok "the following slice's g_ct_PkgStoreNsRec is function-local (unit has no mutable file-scope data)"
else
    bad "unit file-scope data" "PkgStoreNsRec has neither its retired global nor its function-local static"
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
if awk -F '\t' '$1=="selfhost/ct-ast/pkg/PkgStore.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_ct_PkgShaNsRec'; then
    bad "dg09 (b) register shape" "the retired g_ct_PkgShaNsRec row is still registered"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_pkgsha: OK"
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
assert "g_ct_PkgShaNsRec" not in gnames, "g_ct_PkgShaNsRec is still a global"
assert "g_ct_PkgStoreNsRec" not in gnames, "g_ct_PkgStoreNsRec is still a global"
fns = {f["name"]: f for f in u["functions"]}
assert "sha_collect_rec" in fns and fns["sha_collect_rec"]["kind"] == "method", \
    "sha_collect_rec is no longer an instance method: %s" % fns.get("sha_collect_rec")
assert "sha_collect" in fns and fns["sha_collect"]["kind"] == "static", \
    "PkgShaNs::sha_collect is no longer static: %s" % fns.get("sha_collect")
assert "ror32" in fns and fns["ror32"]["kind"] == "static", \
    "ror32 is no longer static: %s" % fns.get("ror32")
tys = {t["name"]: t for t in u["types"]}
want_types = ["pkg_PkgStoreNs", "pkg_PkgShaNs", "pkg_PkgStore", "pkg_Sha256",
              "pkg_ShaPaths", "pkg_PkgShaNsRec", "pkg_PkgStoreNsRec",
              "pkg_ct_PkgShaNsRecOps", "pkg_ct_PkgStoreNsRecOps"]
assert sorted(tys) == sorted(want_types), "unit type surface changed: %s" % sorted(tys)
sha = tys["pkg_PkgShaNsRec"]
assert sha["kind"] == "struct", "PkgShaNsRec is no longer a struct"
assert [f["name"] for f in sha["fields"]] == [], \
    "PkgShaNsRec gained fields: %s" % sha["fields"]
assert sorted((m["name"], m["kind"]) for m in sha["methods"]) == \
    [("get", "static"), ("ror32", "static")], \
    "PkgShaNsRec methods changed: %s" % sha["methods"]
ops = tys["pkg_ct_PkgShaNsRecOps"]
assert ops["kind"] == "trait", "ct_PkgShaNsRecOps is no longer a trait"
assert [m["name"] for m in ops["methods"]] == ["sha_collect_rec"], \
    "ct_PkgShaNsRecOps methods changed: %s" % ops["methods"]
assert tys["pkg_PkgStoreNsRec"]["kind"] == "struct", \
    "PkgStoreNsRec is no longer a struct"
print("audit facts: PkgStore.type.ct globals are only the g_hexd and g_sha_k "
      "const tables; PkgShaNsRec keeps 0 fields and ror32/get as static "
      "methods, sha_collect_rec stays the ct_PkgShaNsRecOps instance method, "
      "and the unit's type surface is unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- package-manager behaviour: SHA store walk, long paths, rotate, pkg suite -
if CT_AST="$ct" bash test/pkg/pkg31_sha_collect_store.sh >"$work/pkg31sha.out" 2>"$work/pkg31sha.err"; then
    ok "pkg31_sha_collect_store (sha_collect store digest walks lstat, rejects links and keeps the exclusion scope)"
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
if bash test/ast/p192_ct_ror.sh "$ct" >"$work/p192.out" 2>"$work/p192.err"; then
    ok "p192_ct_ror (the private static inline PkgShaNsRec::ror32 helper semantics)"
else
    bad "p192_ct_ror" "$(cat "$work/p192.out" "$work/p192.err" | tail -8)"
fi
if sh test/ast/p209_free_ladder_sha.sh >"$work/freeladder.out" 2>"$work/freeladder.err"; then
    ok "p209_free_ladder_sha (sha_collect_rec's full/r cleanup uses the canonical release helper)"
else
    bad "p209_free_ladder_sha" "$(cat "$work/freeladder.out" "$work/freeladder.err" | tail -8)"
fi
[ "$fail" -eq 0 ] && echo "p209_pkgsha: OK"
exit "$fail"
