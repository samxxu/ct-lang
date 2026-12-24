#!/bin/sh
# SH-229 regression: `--emit-model-all -` must write the selected AST nodes
# into the model document (stdout), not into whatever FILE* the emitter used
# last.
#
# SH-229 root cause (the GCC/Clang intermittent crash of SOURCE-AUDIT S5):
# EmitHeaderNs::emit_nodes_for_unit wrote through `em->env.out`, which still
# points at the last header / unit FILE* — that stream is fclose()d before
# write_model runs. Whether this crashed, corrupted the heap or silently
# dropped every nodes[] entry depended on whether the model file's fopen()
# happened to reuse the freed FILE block. With `--emit-model-all -` the model
# stream is the static stdout, the freed block is never reused, so the bug is
# deterministic here: nodes[] is empty (or the compiler segfaults).
#
# Usage: sh test/audit/sh229_model_nodes.sh <ct-ast>
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
ct="${1:-}"
[ -x "$ct" ] || { echo "usage: sh229_model_nodes.sh <ct-ast>" >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/sh229nodes.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL sh229_model_nodes: $1" >&2; }

cd "$root" || exit 1
mkdir -p "$work/o"
if CT_CORE_DIR="$root/lib/core" TMPDIR="$work" "$ct" build --emit-c \
    -o "$work/o" --emit-model-all - -I selfhost/ct-ast --ns-root selfhost/ct-ast \
    selfhost/ct-ast/ast/NodeRef.type.ct >"$work/model.json" 2>"$work/build.log"; then
    if python3 - "$work/model.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["schema"] == "ct-audit/v1", d.get("schema")
unit = next(u for u in d["units"] if u["path"] == "selfhost/ct-ast/ast/NodeRef.type.ct")
nodes = unit.get("nodes")
assert isinstance(nodes, list) and nodes, "nodes[] is empty"
assert all(isinstance(n.get("kind"), str) and isinstance(n.get("line"), int) for n in nodes), nodes[:2]
PY
    then ok "nodes[] written to the model stream"; else bad "the model's nodes[] are missing (SH-229)"; fi
else
    bad "the compiler failed (rc=$?): $(tail -3 "$work/build.log")"
fi

echo "sh229_model_nodes: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
