#!/bin/sh
# SH-155: OOM injection for the core owning constructors.
#
# The generated C is compiled with malloc/realloc renamed, then linked with a
# wrapper that returns NULL only after oom_arm().  Each case must:
#   - normal path: exit 0 and print oom:returned:<case>
#   - armed path:   die by SIGABRT (134) and report oom:live=0
#
# Usage: sh test/memory/sh155_oom/run.sh <ct-ast>
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
ctast="${1:-}"
cc=${CC:-cc}

[ -n "$ctast" ] || { echo "FAIL sh155oom: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL sh155oom: not executable: $ctast" >&2; exit 1; }

work=${SH155_WORK:-$root/.temp/sh155-oom}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if ! ( cd "$root" && "$ctast" build --emit-c --c-boundary=allow \
        -I "$here" "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL sh155oom: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
echo "ok   ct emitted the fixture C"

for src in "$work/c"/*.c; do
    base=$(basename "$src" .c)
    if ! "$cc" -std=c99 -I "$work/c" -I "$here" \
            -Dmalloc=ct_oom_malloc -Drealloc=ct_oom_realloc \
            -c "$src" -o "$work/$base.o" 2>"$work/$base.cc"; then
        echo "FAIL sh155oom: compile failed for $base" >&2
        head -8 "$work/$base.cc" | sed 's/^/  /' >&2
        exit 1
    fi
done
if ! "$cc" -std=c99 -I "$here" -c "$here/oomwrap.c" \
        -o "$work/oomwrap.o" 2>"$work/oomwrap.cc"; then
    echo "FAIL sh155oom: wrapper compile failed" >&2
    head -8 "$work/oomwrap.cc" | sed 's/^/  /' >&2
    exit 1
fi
if ! "$cc" "$work"/*.o -o "$work/oom.bin" 2>"$work/link.cc"; then
    echo "FAIL sh155oom: link failed" >&2
    head -8 "$work/link.cc" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   OOM-injection binary linked"

for c in 0 1 2 3 4 5 6; do
    if ! OOM_CASE=$c "$work/oom.bin" >"$work/normal.$c.out" 2>"$work/normal.$c.err"; then
        echo "FAIL sh155oom: normal path failed for case $c" >&2
        head -8 "$work/normal.$c.err" | sed 's/^/  /' >&2
        exit 1
    fi
    if ! grep -q "^oom:returned:$c" "$work/normal.$c.out"; then
        echo "FAIL sh155oom: case $c did not reach the normal path" >&2
        sed 's/^/  /' "$work/normal.$c.out" >&2
        exit 1
    fi

    OOM_CASE=$c OOM_ARM=1 "$work/oom.bin" >"$work/arm.$c.out" 2>"$work/arm.$c.err"
    rc=$?
    if [ "$rc" -ne 134 ]; then
        echo "FAIL sh155oom: case $c did not abort under OOM (rc=$rc)" >&2
        sed 's/^/  /' "$work/arm.$c.out" "$work/arm.$c.err" >&2
        exit 1
    fi
    if grep -q '^oom:returned:' "$work/arm.$c.out"; then
        echo "FAIL sh155oom: case $c returned from an OOM path" >&2
        exit 1
    fi
    if ! grep -q '^oom:live=0$' "$work/arm.$c.err"; then
        echo "FAIL sh155oom: case $c leaked a live String on OOM" >&2
        sed 's/^/  /' "$work/arm.$c.err" >&2
        exit 1
    fi
done
echo "ok   all 7 core constructors abort with live String count 0"

echo "sh155oom: OK"
exit 0
