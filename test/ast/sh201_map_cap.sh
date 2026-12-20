#!/usr/bin/env bash
# SH-201: Map growth must guard signed int and size_t multiplication.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
fail=0
for f in lib/core/Vec.h.ct lib/core/String.h.ct; do
    if grep -q '(size_t)(nc \* (int)sizeof' "$f"; then
        echo "FAIL sh201: $f still narrows before size_t multiply" >&2; fail=1
    fi
done
n1=$(grep -hc 'if (self->h->cap > 1073741823) return 0;' lib/core/Vec.h.ct lib/core/String.h.ct | paste -sd+ - | bc)
n2=$(grep -hc 'if ((size_t)nc > (size_t)-1 / sizeof(ne\[0\])) return 0;' lib/core/Vec.h.ct lib/core/String.h.ct | paste -sd+ - | bc)
n3=$(grep -hc 'if (m.h->cap > 1073741823) abort();' lib/core/Vec.h.ct | paste -sd+ - | bc)
if [ "$n1" -lt 6 ] || [ "$n2" -lt 6 ] || [ "$n3" -lt 2 ]; then
    echo "FAIL sh201: Map guards incomplete (self=$n1 size=$n2 from=$n3)" >&2; fail=1
fi
[ "$fail" -eq 0 ] && echo "ok   sh201 Map growth guards present"
exit "$fail"
