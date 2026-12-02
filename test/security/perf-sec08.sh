#!/bin/sh
# test/security/perf-sec08.sh - SEC-08 performance guard.
#
# SEC-08 was the quadratic struct pass: `record_line_allows_cycle` rescanned the
# whole source for every declaration and `append_node` walked the top-level
# chain from its head. The fix keeps both linear, so this probe pins the shape
# (doubling the input must not quadruple the time) and the absolute budget.
#
# The three inputs are fixed: 12.5k / 25k / 50k unique one-field structs, one
# per line. Each size runs three times; the median is the judged value, never a
# single wall clock. Assertions:
#
#   * median `ct check` on 50k <= 5s;
#   * t25 / t12.5 <= 2.2x and t50 / t25 <= 2.2x;
#   * an unclosed `struct Tail {` appended at line 50002 is still reported
#     there (the parser did not stop early).
#
# TEST-29 tightened both ratios from 2.5x to 2.2x (linear is 2.0x plus 10%).
# The recorded v1.2.3 baseline over ten local rounds was t25/t12.5 1.85-1.91x
# and t50/t25 1.90-2.00x, so 2.2x leaves headroom without masking a regression.
#
# Usage: bash test/security/perf-sec08.sh [ct-ast-binary]
#        (no argument builds the frozen seed with selfhost/seed-ct.sh)
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1

CC=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ctsec08.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

ct=${1:-}
if [ -z "$ct" ]; then
    ct="$work/ct"
    if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
            sh "$root/selfhost/seed-ct.sh" build "$ct" >"$work/build.log" 2>&1; then
        echo "FAIL security/sec08: the frozen seed did not build" >&2
        sed 's/^/    /' "$work/build.log" >&2
        exit 2
    fi
fi
[ -x "$ct" ] || { echo "FAIL security/sec08: not executable: $ct" >&2; exit 2; }

for n in 12500 25000 50000; do
    awk -v n="$n" 'BEGIN { for (i = 1; i <= n; i++) printf "struct S%d { int x; }\n", i }' \
        >"$work/s$n.ct" || exit 2
done

# The tail case: 50k declarations, one blank line, then an unclosed struct, so
# the `{` sits on line 50002. A parser that stopped after the last declaration
# would exit 0 instead.
cat "$work/s50000.ct" >"$work/tail.ct"
printf '\nstruct Tail {\n' >>"$work/tail.ct"

if ! python3 - "$ct" "$work" <<'PY'
import statistics
import subprocess
import sys

ct, work = sys.argv[1], sys.argv[2]
sizes = (12500, 25000, 50000)
reps = 3
medians = {}

for n in sizes:
    samples = []
    for _ in range(reps):
        import time
        t0 = time.perf_counter()
        r = subprocess.run([ct, "check", "%s/s%d.ct" % (work, n)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        samples.append(time.perf_counter() - t0)
        if r.returncode != 0:
            print("FAIL security/sec08: ct check s%d.ct exited %d: %s"
                  % (n, r.returncode, r.stderr.decode("utf-8", "replace")[:200]),
                  file=sys.stderr)
            sys.exit(1)
    medians[n] = statistics.median(samples)
    print("sec08 check %5d: median %.3fs %s" % (n, medians[n],
          ["%.3f" % s for s in samples]))

bad = []
if medians[50000] > 5.0:
    bad.append("50k median %.3fs > 5s" % medians[50000])
r1 = medians[25000] / medians[12500]
r2 = medians[50000] / medians[25000]
print("sec08 ratios: t25/t12.5 = %.2fx, t50/t25 = %.2fx" % (r1, r2))
if r1 > 2.2:
    bad.append("t25/t12.5 %.2fx > 2.2x" % r1)
if r2 > 2.2:
    bad.append("t50/t25 %.2fx > 2.2x" % r2)

r = subprocess.run([ct, "check", "%s/tail.ct" % work],
                   stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
err = r.stderr.decode("utf-8", "replace")
if r.returncode == 0:
    bad.append("the unclosed struct at line 50002 was accepted")
elif ":50002:" not in err:
    bad.append("the diagnostic is not at line 50002: %s" % err.strip()[:200])
else:
    print("sec08 tail: %s" % err.strip().splitlines()[0])

if bad:
    for b in bad:
        print("FAIL security/sec08: %s" % b, file=sys.stderr)
    sys.exit(1)
PY
then
    exit 1
fi

echo "security/sec08: OK"
