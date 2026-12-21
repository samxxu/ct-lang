#!/usr/bin/env bash
# ALG-3 (D-083 §1: symbol/type lookup) scale benchmark.
#
# The three cards that touch this hotspot -- SH-171 member chains, SH-172
# pointer-star types, SH-173 declaration scan -- each asked for a "scale
# benchmark"; this is their single reproducible entry point.
#
# Usage: bash test/bench/alg3_lookup_scale.sh <ct-ast>
set -u
CT=${1:?usage: alg3_lookup_scale.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
work=$(mktemp -d "${TMPDIR:-/tmp}/alg3.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/o"
now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }

gen_member() {
    python3 - "$1" "$2" <<'PY'
import sys
n, path = int(sys.argv[1]), sys.argv[2]
out = ["struct N { struct N *p; int v; };", "int main(void)", "{",
       "    struct N a;", "    struct N *q = &a;"]
out.append("    return q" + "->p" * n + "->v;")
out.append("}")
open(path, "w").write("\n".join(out) + "\n")
PY
}
gen_stars() {
    python3 - "$1" "$2" <<'PY'
import sys
n, path = int(sys.argv[1]), sys.argv[2]
open(path, "w").write("int main(void)\n{\n    int " + "*" * n + "p = 0;\n    return 0;\n}\n")
PY
}
gen_decls() {
    python3 - "$1" "$2" <<'PY'
import sys
n, path = int(sys.argv[1]), sys.argv[2]
out = ["int main(void)", "{"]
for i in range(n):
    out.append("    int v%d = %d;" % (i, i))
out += ["    return 0;", "}"]
open(path, "w").write("\n".join(out) + "\n")
PY
}
run() {
    t0=$(now_ms)
    "$CT" "$2" -o "$work/o/x.c" >"$work/o/log" 2>&1
    rc=$?
    t1=$(now_ms)
    printf '%-14s %8s  %6d ms  rc=%d\n' "$1" "$(wc -c <"$2" | tr -d ' ')B" "$((t1 - t0))" "$rc"
}

echo "ALG-3 symbol/type lookup scale"
echo "case              input      wall      result"
gen_member 200  "$work/m200.ct";  run "member-200"  "$work/m200.ct"
gen_member 400  "$work/m400.ct";  run "member-400"  "$work/m400.ct"
gen_member 1200 "$work/m1200.ct"; run "member-1200" "$work/m1200.ct"
gen_stars 2000  "$work/s2k.ct";   run "stars-2000"  "$work/s2k.ct"
gen_stars 10000 "$work/s10k.ct";  run "stars-10000" "$work/s10k.ct"
gen_decls 5000  "$work/d5k.ct";   run "decls-5000"  "$work/d5k.ct"
gen_decls 20000 "$work/d20k.ct";  run "decls-20000" "$work/d20k.ct"
