#!/bin/sh
# TEST-25: offline line-coverage report for ct-ast (gcov, report only).
#
# Materialises the frozen seed (bootstrap/ct-ast, the shipped compiler's C),
# instruments that tree with `--coverage`, runs the compiler over its
# behavioural corpus (compile mode where it can, build mode for the multi-unit
# fixtures), and turns the gcov
# counters into one line-coverage summary plus a per-file table.
#
# Why gcov: it ships with GCC, needs no third-party tool and no network. The
# generated C carries `#line` anchors back to the `.ct` sources, so the report
# names the sources that were actually not executed.
#
# Report only: there is no threshold and a low percentage never fails the run.
# A build or instrumentation failure does fail (the report must not be silently
# missing). Where gcov or `--coverage` is unavailable the script SKIPs locally;
# with CI set it fails instead, so a coverage job cannot go green while blind.
#
# Usage:  bash test/coverage/run.sh
#         CC=gcc GCOV=gcov bash test/coverage/run.sh
#         COVERAGE_OUT=.temp/coverage bash test/coverage/run.sh
#
# Output: $COVERAGE_OUT/summary.txt   (totals + per-file lines)
#         $COVERAGE_OUT/summary.tsv   (source, executed, executable, percent)
#         $COVERAGE_OUT/gcov/         (raw gcov intermediate files)
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
CC=${CC:-cc}
GCOV=${GCOV:-gcov}
out=${COVERAGE_OUT:-$root/.temp/coverage}
work=$(mktemp -d "${CT_SHORT_TMP:-/tmp}/ctcov.XXXXXX") || exit 1
cflags="-Wall -Wextra -std=c99 -D_DEFAULT_SOURCE"

rm -rf "$work"
mkdir -p "$work" "$out/gcov" || exit 1
trap 'rm -rf "$work"' EXIT INT TERM

skip_or_fail() {
    echo "coverage: SKIP ($1)" >&2
    if [ -n "${CI:-}" ]; then
        echo "coverage: gcov/--coverage is required in CI; failing instead of using a blind report" >&2
        exit 1
    fi
    echo "coverage: local run skipped; reproduce with: CC=gcc bash test/coverage/run.sh" >&2
    exit 0
}

command -v "$GCOV" >/dev/null 2>&1 || skip_or_fail "$GCOV is not installed"
# Probe the whole instrument-and-link path once; a compiler may accept
# --coverage but lack its runtime library (a common minimal-image case).
printf 'int main(void) { return 0; }\n' >"$work/probe.c"
if ! $CC $cflags --coverage "$work/probe.c" -o "$work/probe" >"$work/probe.log" 2>&1; then
    skip_or_fail "$CC cannot link with --coverage (see $work/probe.log)"
fi

echo "== materialise the frozen seed and the instrumentation =="
# v1-PH-0 S2b: instrument the shipped compiler's C (the seed), not an L2-built
# tree. The seed carries the same `#line` anchors back to the `.ct` sources,
# so gcov still attributes counters to the sources under test.
if ! sh "$root/selfhost/seed-ct.sh" astsrc "$work/astsrc" >"$work/ast.out" 2>&1; then
    echo "coverage: could not materialise bootstrap/ct-ast:" >&2
    sed 's/^/  /' "$work/ast.out" >&2; exit 1
fi

# Instrument all units in one directory so every gcno/gcda pair lands in
# $work. The replay below runs the binary from the repo root, where the
# relative `#line` anchors resolve.
if ! ( cd "$work" && $CC $cflags --coverage -I "$work/astsrc" "$work"/astsrc/*.c -o ct-ast ) \
        >"$work/instrument.log" 2>&1; then
    echo "coverage: the instrumented ct-ast did not build:" >&2
    sed 's/^/  /' "$work/instrument.log" >&2
    exit 1
fi

echo "== exercise the compiler corpus =="
fixtures=0
compile_fail=0
run_fixture() {
    f=$1
    d=$(dirname "$f")
    fixtures=$((fixtures + 1))
    if [ -d "$d/ct-dialects" ]; then
        return 0
    fi
    if [ -n "$(find "$d" -maxdepth 2 \( -name '*.m.ct' -o -name '*.h.ct' \) -print -quit 2>/dev/null)" ]; then
        rm -rf "$work/prod"
        mkdir -p "$work/prod"
        if ! "$work/ct-ast" build --emit-c "$f" -o "$work/prod" \
                >"$work/fx.out" 2>"$work/fx.err"; then
            compile_fail=$((compile_fail + 1))
        fi
    else
        if ! "$work/ct-ast" "$f" -o "$work/fx.c" >"$work/fx.out" 2>"$work/fx.err"; then
            compile_fail=$((compile_fail + 1))
        fi
    fi
    return 0
}

for f in test/ast/*/prog.ct test/cases/*.ct examples/*/*.ct; do
    [ -f "$f" ] || continue
    run_fixture "$f"
done
# Negative fixtures are expected to fail; they still exercise the diagnostics.
for f in $(find test/ast/errors -name '*.ct' | sort); do
    run_fixture "$f"
done
# The src-layout demos only exist in build mode.
for f in examples/*/src/main.ct; do
    [ -f "$f" ] || continue
    run_fixture "$f"
done

# A few driver surfaces the corpus does not reach: the model JSON, the typed
# checker and the built-in layer's version banner.
"$work/ct-ast" test/ast/01_hello/prog.ct --emit-model - >"$work/model.json" 2>/dev/null
"$work/ct-ast" check test/ast/01_hello/prog.ct --types >/dev/null 2>&1
"$work/ct-ast" --version >/dev/null 2>&1

echo "  fixtures: $fixtures run ($compile_fail rejected, expected for negatives)"

echo "== collect gcov =="
# `gcov -i` writes the intermediate format without opening the source files.
# That matters here: the generated C carries `#line` anchors to `.ct` paths
# relative to the repo root, which do not exist next to the gcno, so the text
# `.gcov` form would emit only a `Source:` header per file. GCC >= 9 names the
# intermediate output `*.gcov.json.gz`; it lists one entry per executable line.
if ! ( cd "$work" && "$GCOV" -i ct-ast-*.gcno >"$work/gcov.log" 2>&1 ); then
    echo "coverage: gcov failed:" >&2; sed 's/^/  /' "$work/gcov.log" >&2; exit 1
fi
n_gcov=$(ls "$work"/*.gcov.json.gz "$work"/*.gcov.json 2>/dev/null | wc -l | tr -d ' ')
if [ "$n_gcov" = 0 ]; then
    echo "coverage: gcov produced no intermediate JSON files" >&2
    exit 1
fi

rm -f "$out/summary.txt" "$out/summary.tsv"
python3 - "$work" "$out/summary.tsv" <<'PY'
import glob, gzip, json, os, sys

work, out = sys.argv[1], sys.argv[2]
prefix = work.rstrip("/") + "/"
rows = {}
for path in sorted(glob.glob(os.path.join(work, "*.gcov.json.gz"))) + \
            sorted(glob.glob(os.path.join(work, "*.gcov.json"))):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as fh:
        data = json.load(fh)
    for entry in data.get("files", []):
        name = entry.get("file")
        if not name:
            continue
        if name.startswith(prefix):
            name = name[len(prefix):]
        lines = entry.get("lines", [])
        total = len(lines)
        if not total:
            continue
        execd = sum(1 for line in lines if line.get("count", 0) > 0)
        had_e, had_t = rows.get(name, (0, 0))
        rows[name] = (had_e + execd, had_t + total)
with open(out, "w", encoding="utf-8") as fh:
    for name, (execd, total) in rows.items():
        fh.write("%s\t%d\t%d\t%.2f\n" % (name, execd, total, 100.0 * execd / total))
PY
# drop empty rows (a unit that emitted no executable lines)
awk -F'\t' '$3 + 0 > 0' "$out/summary.tsv" >"$out/summary.tsv.tmp" && mv "$out/summary.tsv.tmp" "$out/summary.tsv"

cp "$work"/*.gcov "$out/gcov/" 2>/dev/null || true
total=$(awk -F'\t' '{ s += $3 } END { print s + 0 }' "$out/summary.tsv")
executed=$(awk -F'\t' '{ s += $2 } END { print s + 0 }' "$out/summary.tsv")
files=$(wc -l <"$out/summary.tsv" | tr -d ' ')
if [ "$total" -eq 0 ]; then
    echo "coverage: no executable lines were found" >&2
    exit 1
fi
pct=$(awk -v e="$executed" -v t="$total" 'BEGIN { printf "%.2f", 100 * e / t }')

{
    echo "ct-ast line coverage (gcov, report only)"
    echo "generated: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    echo "cc: $CC"
    echo "sources: $files"
    echo "executable lines: $total"
    echo "executed lines: $executed"
    echo "line coverage: ${pct}%"
    echo "fixtures: $fixtures run ($compile_fail rejected)"
    echo
    echo "per-source (executed/executable, percent):"
    sort -t'	' -k2,2nr "$out/summary.tsv" | while IFS='	' read -r src e t p; do
        printf '  %6.2f%%  %5d/%-5d  %s\n' "$p" "$e" "$t" "$src"
    done
} >"$out/summary.txt"

cat "$out/summary.txt"
echo
echo "coverage: report written to $out/summary.txt (report only; no threshold)"
exit 0
