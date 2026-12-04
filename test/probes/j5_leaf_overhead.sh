#!/bin/sh
# j5_leaf_overhead.sh - REF-1 J-5 ②: leaf-entry call overhead, before/after.
#
# The opacity change moves a leaf field read behind a free entry
# (`lex_next(l)` where a consumer used to call the vtable method
# `l->next()`), and the arena keeps `arena_get` as-is. This probe compiles the
# same 10,000,000-iteration harness against two trees:
#
#   baseline  5fe53c35c (W2 baseline)   -- vtable method / arena_get
#   head      the working tree          -- lex_next entry / arena_get
#
# and reports ns/op for each. The acceptance is a <= 3% increase on the lexer
# entry (J-5 §"调用开销探针"); the arena call is unchanged and must be within
# noise. Build with -O2 so the wrapper is judged under release codegen.
#
# Usage: sh test/probes/j5_leaf_overhead.sh [baseline-sha]
set -u
base_sha="${1:-5fe53c35c}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
cc=${CC:-cc}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/j5.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
seed=bootstrap/ct-ast
[ -d "$seed" ] || { echo "j5: the frozen seed is missing"; exit 1; }

emit() { # <tree-root> <out-dir>
    mkdir -p "$2" || return 1
    ( cd "$1" && CT_C_BOUNDARY=allow "$root/.temp/j5-seed" build --emit-c \
          -I selfhost/ct-ast selfhost/ct-ast/main.ct -o "$2" ) >"$2.log" 2>&1
}

have_seed=0
if [ -x "$root/.temp/j5-seed" ]; then
    have_seed=1
else
    sh "$root/selfhost/seed-ct.sh" build "$root/.temp/j5-seed" >"$tmp/seed.log" 2>&1 \
        && have_seed=1
fi
[ "$have_seed" -eq 1 ] || { echo "j5: the seed did not build"; exit 1; }

# baseline tree
mkdir -p "$tmp/base"
git archive "$base_sha" | tar -x -C "$tmp/base" 2>/dev/null || {
    echo "j5: cannot extract baseline $base_sha"; exit 1; }
mkdir -p "$tmp/baseout" "$tmp/headout"
emit "$tmp/base" "$tmp/baseout" || { echo "j5: baseline emit failed: $(tail -2 "$tmp/baseout.log")"; exit 1; }
emit "$root" "$tmp/headout" || { echo "j5: head emit failed: $(tail -2 "$tmp/headout.log")"; exit 1; }

# --- baseline probe: the vtable method and arena_get ----------------------
cat > "$tmp/baseprobe.c" <<'CT'
#include <stdio.h>
#include <time.h>
#include "Lexer.h"
#include "Arena.h"
#define N 10000000
static char buf[4 * N + 1];
static double ns(struct timespec a, struct timespec b)
{
    return (double)(b.tv_sec - a.tv_sec) * 1e9 + (double)(b.tv_nsec - a.tv_nsec);
}
int main(void)
{
    struct frontend_lex_Lexer *l = ct_frontend_lex_lexer_get();
    struct timespec t0, t1;
    int i;
    volatile int sink = 0;
    for (i = 0; i < N; i++) { buf[4*i] = 'w'; buf[4*i+1] = 'o'; buf[4*i+2] = 'r'; buf[4*i+3] = ' '; }
    buf[4*N] = 0;
    l->src = buf; l->srclen = 4 * N; l->pos = 0; l->line = 1; l->bol = 1;
    l->tokstart = 0; l->lstart = 0; l->tokline = 1; l->tok = 1;
    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (i = 0; i < N; i++) {
        l->__frontend_lex_lexops_vptr->next(l);
        sink++;
    }
    clock_gettime(CLOCK_MONOTONIC, &t1);
    printf("lex_next %.4f\n", ns(t0, t1) / (double)N);
    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (i = 0; i < N; i++) sink += ct_runtime_arena_arena_get() != 0;
    clock_gettime(CLOCK_MONOTONIC, &t1);
    printf("arena_get %.4f\n", ns(t0, t1) / (double)N);
    return sink == 123456 ? 1 : 0;
}
CT

# --- head probe: the free entries ----------------------------------------
cat > "$tmp/headprobe.c" <<'CT'
#include <stdio.h>
#include <time.h>
#include "Lexer.h"
#include "Arena.h"
#define N 10000000
static char buf[4 * N + 1];
static double ns(struct timespec a, struct timespec b)
{
    return (double)(b.tv_sec - a.tv_sec) * 1e9 + (double)(b.tv_nsec - a.tv_nsec);
}
int main(void)
{
    struct frontend_lex_Lexer *l = ct_frontend_lex_lexer_get();
    struct timespec t0, t1;
    int i;
    volatile int sink = 0;
    for (i = 0; i < N; i++) { buf[4*i] = 'w'; buf[4*i+1] = 'o'; buf[4*i+2] = 'r'; buf[4*i+3] = ' '; }
    buf[4*N] = 0;
    ct_frontend_lex_lex_init(l, buf, 4 * N);
    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (i = 0; i < N; i++) {
        ct_frontend_lex_lex_next(l);
        sink++;
    }
    clock_gettime(CLOCK_MONOTONIC, &t1);
    printf("lex_next %.4f\n", ns(t0, t1) / (double)N);
    clock_gettime(CLOCK_MONOTONIC, &t0);
    for (i = 0; i < N; i++) sink += ct_runtime_arena_arena_get() != 0;
    clock_gettime(CLOCK_MONOTONIC, &t1);
    printf("arena_get %.4f\n", ns(t0, t1) / (double)N);
    return sink == 123456 ? 1 : 0;
}
CT

build() { # <src> <out> <incdir>
    "$cc" -O2 -std=c99 -D_DEFAULT_SOURCE -I "$3" "$1" \
        "$3/Lexer.c" "$3/Arena.c" "$3/Intern.c" "$3/ct_runtime.c" \
        -o "$2" >"$2.log" 2>&1
}
build "$tmp/baseprobe.c" "$tmp/basepeg" "$tmp/baseout" \
    || { echo "j5: baseline probe did not build: $(tail -3 "$tmp/basepeg.log")"; exit 1; }
build "$tmp/headprobe.c" "$tmp/headpeg" "$tmp/headout" \
    || { echo "j5: head probe did not build: $(tail -3 "$tmp/headpeg.log")"; exit 1; }

# Five runs each; the reported ns/op is the minimum (least scheduler noise).
: > "$tmp/base.txt"; : > "$tmp/head.txt"
for _ in 1 2 3 4 5; do
    "$tmp/basepeg" >> "$tmp/base.txt" 2>&1 || { echo "j5: baseline probe failed"; exit 1; }
    "$tmp/headpeg" >> "$tmp/head.txt" 2>&1 || { echo "j5: head probe failed"; exit 1; }
done

b_lex=$(awk '$1=="lex_next"{if(m==""||$2<m)m=$2}END{print m}' "$tmp/base.txt")
h_lex=$(awk '$1=="lex_next"{if(m==""||$2<m)m=$2}END{print m}' "$tmp/head.txt")
b_ar=$(awk '$1=="arena_get"{if(m==""||$2<m)m=$2}END{print m}' "$tmp/base.txt")
h_ar=$(awk '$1=="arena_get"{if(m==""||$2<m)m=$2}END{print m}' "$tmp/head.txt")
printf 'j5: baseline %s, head %s (lex_next ns/op)\n' "$b_lex" "$h_lex"
printf 'j5: baseline %s, head %s (arena_get ns/op)\n' "$b_ar" "$h_ar"
if awk -v b="$b_lex" -v h="$h_lex" 'BEGIN { exit !(b > 0 && h <= b * 1.03) }'; then
    echo "j5: lex_next within 3%"
else
    echo "FAIL j5: lex_next overhead exceeds 3%" >&2
    exit 1
fi
