#!/usr/bin/env bash
# SH-191: the seed must compile warning-free under GCC 12 (ISO C99 + -Wall
# -Wextra). Run in a controlled container (AGENTS 8.3: local toolchain check).
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
if ! command -v podman >/dev/null 2>&1; then
    echo "skip sh191: podman unavailable (GCC 12 check needs a container)"
    exit 0
fi
out=$(podman run --rm -v "$root:/src:ro" -w /src gcc:12 sh -c '
n=0
for f in $(ls bootstrap/ct-ast/*.c); do
  c=$(gcc -std=c99 -D_DEFAULT_SOURCE -O2 -Wall -Wextra -I bootstrap/ct-ast -I lib/core -c "$f" -o /tmp/o.o 2>&1 | grep -c "warning:")
  if [ "$c" -gt 0 ]; then
    n=$((n+c))
    echo "WARN $f $c"
  fi
done
echo "TOTAL $n"
' 2>&1 | grep -v 'WARNING: image platform')
printf '%s\n' "$out" | grep '^WARN' | head -n 8
total=$(printf '%s\n' "$out" | sed -n 's/^TOTAL //p')
if [ -z "$total" ]; then
    echo "FAIL sh191: the GCC 12 scan produced no total" >&2
    exit 1
fi
if [ "$total" -eq 0 ]; then
    echo "ok   the seed compiles warning-free under GCC 12"
    exit 0
fi
echo "FAIL sh191: $total warning(s) under GCC 12" >&2
exit 1
