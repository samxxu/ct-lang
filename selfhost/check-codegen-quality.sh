#!/usr/bin/env bash
#
# check-codegen-quality.sh - TEST-30: generated-C quality gates G1-G4.
#
# The corpus is the 15 representative single-file samples named in
# docs/reviews/2026-12-02-generated-c-quality-review.md, emitted with
# `ct --emit-c` (one .c per sample).  Every gate below reads that output; the
# script never edits product code and never touches the network.
#
#   G1-T1  `-std=c11 -Wall -Wextra -Wpedantic`: zero warnings, hard.  A warning
#          here fails immediately; there is no baseline for T1.
#   G1-T2  T1 plus -Wshadow -Wconversion -Wsign-conversion -Wcast-qual
#          -Wwrite-strings -Wstrict-prototypes -Wunreachable-code.  Counts are
#          recorded per (corpus, compiler, category) in test/codegen-baseline.tsv
#          and may only go down.
#   G2     `nm -g --defined-only` global `T` symbols for the greeter executable;
#          recorded in the baseline and reported (soft in v1.2.4, hard later).
#   G3     the same input emitted twice into different directories, with output
#          paths normalised, must be byte-identical.  Same-machine only; the
#          cross-OS record (test/codegen-cross-os.tsv) is a release note, never
#          a gate.
#   G4     structural counts: duplicate #include, duplicate prototypes,
#          __ct_sret/__ct_ret, column-0 bare blocks, `$` identifiers, and lines
#          longer than 120 columns (soft).  Recorded; soft in v1.2.4.
#
# Three samples also have a committed snapshot under test/goldens/codegen/; a
# change there is meant to be read by a human before it is accepted.  Regenerate
# with `--update-goldens` after reviewing the diff.
#
# Usage: bash selfhost/check-codegen-quality.sh [--soft] [--baseline]
#                                                 [--update-goldens] [ct-ast]
#   --soft            report every failure but exit 0 (check-all integration)
#   --baseline        print the current baseline rows and exit 0
#   --update-goldens  rewrite the three snapshots from the current emitter
#   (no flag)         hard run: G1-T1, G1-T2 and G3 fail the script
#
# The baseline is keyed by compiler *family* (clang vs gcc); the recorded
# version is provenance, not part of the key, so a runner whose clang patch
# level differs from the machine that recorded the baseline still compares.
# Counts are never compared across compilers. A run on a compiler with no rows
# reports that and (in a hard run) fails rather than pretending they are zero.
set -u

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1

soft=0
baseline_mode=0
update_goldens=0
ct=""
for arg in "$@"; do
    case "$arg" in
        --soft) soft=1 ;;
        --baseline) baseline_mode=1 ;;
        --update-goldens) update_goldens=1 ;;
        -*) echo "check-codegen-quality: unknown option: $arg" >&2; exit 2 ;;
        *) ct="$arg" ;;
    esac
done

CC="${CC:-cc}"
baseline="$root/test/codegen-baseline.tsv"
goldens="$root/test/goldens/codegen"

work="$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ctcodegen.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if [ -z "$ct" ]; then
    ct="$work/ct"
    if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
            sh "$root/selfhost/seed-ct.sh" build "$ct" >"$work/build.log" 2>&1; then
        echo "check-codegen-quality: FAIL (the frozen seed did not build)" >&2
        sed 's/^/    /' "$work/build.log" >&2
        exit 2
    fi
fi
[ -x "$ct" ] || { echo "check-codegen-quality: FAIL (not executable: $ct)" >&2; exit 2; }

# The 15 corpora: slug|repo-relative source.  Every slug must be unique because
# it names the emitted file, the baseline row and (for three of them) a golden.
corpora="
greeter|examples/01_greeter/greeter.ct
market|examples/02_market/market.ct
receivers|examples/03_receivers/receivers.ct
generic_min|examples/16_generic_min/generic_min.ct
generic_bound|examples/21_generic_bound/generic_bound.ct
generic_stack|examples/23_generic_stack/generic_stack.ct
wordcount|examples/25_wordcount/wordcount.ct
generic_trait|examples/39_generic_trait/generic_trait.ct
defer|examples/42_defer/prog.ct
atomic|examples/44_atomic_counter/prog.ct
error_return|examples/45_error_return_contract/prog.ct
slice|examples/51_slice/prog.ct
match_adt|examples/53_match_adt/prog.ct
functor|examples/66_functor/prog.ct
trait_default|examples/73_trait_default/trait_default.ct
"
golden_slugs="greeter match_adt functor"

emit_dir="$work/emit"
mkdir -p "$emit_dir" || exit 1
export CT_CORE_DIR="$root/lib/core"

# ---------------------------------------------------------------- compiler id
cc_line="$("$CC" --version 2>/dev/null | head -n 1)"
case "$cc_line" in
    *"Apple clang version "*)
        compiler_id=clang
        compiler_ver="${cc_line#*Apple clang version }"; compiler_ver="${compiler_ver%% *}" ;;
    *"clang version "*)
        compiler_id=clang
        compiler_ver="${cc_line#*clang version }"; compiler_ver="${compiler_ver%% *}" ;;
    *"Free Software Foundation"*|*"gcc ("*|*"gcc version "*)
        compiler_id=gcc
        compiler_ver="$("$CC" -dumpversion 2>/dev/null || echo unknown)" ;;
    *)
        compiler_id=unknown
        compiler_ver=unknown ;;
esac
date_stamp="$(date +%F)"
commit="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"

echo "check-codegen-quality: compiler $compiler_id $compiler_ver, corpus 15"

fail=0
softfail=0
pass=0

soft_note() {
    softfail=$((softfail + 1))
    printf 'SOFT-FAIL %s\n' "$1"
    if [ "$soft" -eq 0 ]; then
        fail=$((fail + 1))
    fi
}

# --------------------------------------------------------------------- emit
echo
echo "== emit 15 single-file corpora =="
missing=0
for spec in $corpora; do
    slug="${spec%%|*}"
    src="${spec#*|}"
    out="$emit_dir/$slug.c"
    if ! "$ct" --c-boundary=allow --emit-c "$src" -o "$out" >"$work/$slug.emit.log" 2>&1; then
        echo "FAIL emit $slug: $(tail -n 1 "$work/$slug.emit.log")"
        missing=1
    elif [ ! -s "$out" ]; then
        echo "FAIL emit $slug: no generated C"
        missing=1
    else
        pass=$((pass + 1))
    fi
done
if [ "$missing" -ne 0 ]; then
    # Without the corpus there is nothing to judge; never report a partial run
    # as green.
    [ "$soft" -eq 0 ] && fail=1
    echo "check-codegen-quality: FAIL (corpus did not emit)"
    [ "$soft" -eq 1 ] && exit 0
    exit 1
fi

# --------------------------------------------------------------- G1 warning
T1FLAGS="-std=c11 -Wall -Wextra -Wpedantic"
T2EXTRA="-Wshadow -Wconversion -Wsign-conversion -Wcast-qual -Wwrite-strings -Wstrict-prototypes -Wunreachable-code"

# t2_rows <slug> <warnfile>: print "category<TAB>count" lines.
t2_rows() {
    awk '
        /warning:/ {
            if (match($0, /\[-W[A-Za-z0-9_-]+\]/)) {
                s = substr($0, RSTART + 1, RLENGTH - 2)
                sub(/^-W/, "", s)
                print s
            } else {
                print "other"
            }
        }
    ' "$2" | sort | uniq -c | awk '{ count=$1; $1=""; sub(/^ /, ""); print $0 "\t" count }'
}

# baseline_lookup <gate> <corpus> <category>: print the recorded count or empty.
baseline_lookup() {
    [ -f "$baseline" ] || { echo ""; return; }
    awk -F'\t' -v g="$1" -v c="$2" -v cat="$3" -v comp="$compiler_id" '
        $1 == g && $2 == c && $3 == comp && $7 == cat { print $8; found = 1 }
        END { if (!found) print "" }
    ' "$baseline"
}

has_compiler_baseline=0
if [ -f "$baseline" ] && awk -F'\t' -v comp="$compiler_id" \
        '$3 == comp { found = 1 } END { exit !found }' "$baseline"; then
    has_compiler_baseline=1
fi

echo
echo "== G1-T1: $T1FLAGS must be zero =="
t1_bad=0
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit_dir/$slug.c"
    if ! "$CC" $T1FLAGS -c "$f" -o "$work/t1.o" 2>"$work/$slug.t1"; then
        echo "FAIL G1-T1 $slug: generated C does not compile"
        sed 's/^/    /' "$work/$slug.t1" | head -n 8
        t1_bad=1
        continue
    fi
    n=$(grep -c 'warning:' "$work/$slug.t1" || true)
    if [ "$n" -ne 0 ]; then
        echo "FAIL G1-T1 $slug: $n warning(s)"
        sed 's/^/    /' "$work/$slug.t1" | head -n 8
        t1_bad=1
    fi
done
if [ "$t1_bad" -eq 0 ]; then
    echo "PASS G1-T1 (0 warnings on 15 corpora)"
else
    soft_note "G1-T1"
fi

echo
echo "== G1-T2: extension set ratchet =="
missing_baseline=0
if [ "$has_compiler_baseline" -eq 0 ]; then
    echo "NO-BASELINE compiler $compiler_id $compiler_ver (add rows to test/codegen-baseline.tsv)"
    missing_baseline=1
fi
t2_bad=0
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit_dir/$slug.c"
    if ! "$CC" $T1FLAGS $T2EXTRA -c "$f" -o "$work/t2.o" 2>"$work/$slug.t2"; then
        echo "FAIL G1-T2 $slug: generated C does not compile"
        t2_bad=1
        continue
    fi
    rows="$(t2_rows "$slug" "$work/$slug.t2")"
    if [ -z "$rows" ]; then
        continue
    fi
    while IFS="$(printf '\t')" read -r category count; do
        [ -n "$category" ] || continue
        want="$(baseline_lookup G1-T2 "$slug" "$category")"
        if [ -z "$want" ]; then
            echo "FAIL G1-T2 $slug/$category: $count warning(s), no baseline row"
            t2_bad=1
        elif [ "$count" -gt "$want" ]; then
            echo "FAIL G1-T2 $slug/$category: $count > baseline $want"
            t2_bad=1
        fi
    done <<EOF
$rows
EOF
    # A baseline row above the current count is a ratchet opportunity, not a
    # failure; report it so the next fix can lower the baseline.
    awk -F'\t' -v g="G1-T2" -v c="$slug" -v comp="$compiler_id" \
        '$1 == g && $2 == c && $3 == comp { print $7 "\t" $8 }' "$baseline" 2>/dev/null |
    while IFS="$(printf '\t')" read -r category count; do
        [ -n "$category" ] || continue
        now="$(awk -v cat="$category" -F'\t' '$1 == cat { print $2 }' <<EOF
$rows
EOF
)"
        now="${now:-0}"
        if [ "$now" -lt "$count" ]; then
            echo "NOTE G1-T2 $slug/$category: $now < baseline $count (lower the baseline)"
        fi
    done
done
if [ "$t2_bad" -eq 0 ] && [ "$missing_baseline" -eq 0 ]; then
    echo "PASS G1-T2 (every count <= baseline)"
elif [ "$t2_bad" -eq 0 ] && [ "$missing_baseline" -ne 0 ] && [ "$soft" -eq 1 ]; then
    echo "SOFT-FAIL G1-T2 (no baseline for this compiler; soft run)"
    softfail=$((softfail + 1))
else
    soft_note "G1-T2"
fi

# ---------------------------------------------------------------------- G2
echo
echo "== G2: global T symbols (greeter executable) =="
g2_bad=0
if ! "$CC" -std=c11 "$emit_dir/greeter.c" -o "$work/g2app" >"$work/g2.link.log" 2>&1; then
    echo "FAIL G2: the greeter executable did not link"
    sed 's/^/    /' "$work/g2.link.log" | head -n 8
    g2_bad=1
else
    g2_count="$(nm -g --defined-only "$work/g2app" | awk '$2 == "T" { print $3 }' | wc -l | tr -d ' ')"
    g2_want="$(baseline_lookup G2 greeter T)"
    if [ -z "$g2_want" ]; then
        echo "REPORT G2 greeter/T: $g2_count global T (no baseline row)"
    elif [ "$g2_count" -gt "$g2_want" ]; then
        echo "SOFT-FAIL G2 greeter/T: $g2_count > baseline $g2_want"
        g2_bad=1
    else
        echo "PASS G2 greeter/T: $g2_count <= baseline $g2_want"
    fi
fi
if [ "$g2_bad" -ne 0 ]; then
    softfail=$((softfail + 1))
fi

# ---------------------------------------------------------------------- G3
echo
echo "== G3: same-machine determinism =="
g3_bad=0
a="$work/g3a"; b="$work/g3b"
mkdir -p "$a" "$b"
if ! "$ct" --c-boundary=allow --emit-c examples/01_greeter/greeter.ct -o "$a/out.c" >"$work/g3a.log" 2>&1 ||
   ! "$ct" --c-boundary=allow --emit-c examples/01_greeter/greeter.ct -o "$b/out.c" >"$work/g3b.log" 2>&1; then
    echo "FAIL G3: an emission failed"
    g3_bad=1
else
    sed -e "s|$a|<OUT>|g" -e "s|$b|<OUT>|g" -e "s|$root|<ROOT>|g" \
        -e "s|$CT_CORE_DIR|<CORE>|g" "$a/out.c" >"$work/g3a.norm"
    sed -e "s|$a|<OUT>|g" -e "s|$b|<OUT>|g" -e "s|$root|<ROOT>|g" \
        -e "s|$CT_CORE_DIR|<CORE>|g" "$b/out.c" >"$work/g3b.norm"
    if cmp -s "$work/g3a.norm" "$work/g3b.norm"; then
        echo "PASS G3 (two directories, byte-identical after path normalisation)"
    else
        echo "FAIL G3: the two emissions differ"
        diff -u "$work/g3a.norm" "$work/g3b.norm" | head -n 12 | sed 's/^/    /'
        g3_bad=1
    fi
fi
if [ "$g3_bad" -ne 0 ]; then
    soft_note "G3"
fi

# ---------------------------------------------------------------------- G4
echo
echo "== G4: structural counts (soft) =="
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit_dir/$slug.c"
    inc_total=$(grep -c '^#include' "$f" || true)
    inc_uniq=$(grep '^#include' "$f" | sort -u | wc -l | tr -d ' ')
    dup_inc=$((inc_total - inc_uniq))
    proto_total=$(grep -cE '^[A-Za-z_][^=;]*\);[[:space:]]*$' "$f" || true)
    proto_uniq=$(grep -E '^[A-Za-z_][^=;]*\);[[:space:]]*$' "$f" | sort -u | wc -l | tr -d ' ')
    dup_proto=$((proto_total - proto_uniq))
    sret=$(grep -o '__ct_sret\|__ct_ret' "$f" | wc -l | tr -d ' ')
    col0=$(grep -c '^{' "$f" || true)
    dollar=$(grep -o '\$' "$f" | wc -l | tr -d ' ')
    wide=$(awk 'length > 120 { n++ } END { print n + 0 }' "$f")
    for pair in "duplicate-include:$dup_inc" "duplicate-prototype:$dup_proto" \
                "ct-sret:$sret" "col0-block:$col0" "dollar-ident:$dollar" \
                "linewidth120:$wide"; do
        category="${pair%%:*}"
        count="${pair##*:}"
        want="$(baseline_lookup G4 "$slug" "$category")"
        if [ -n "$want" ] && [ "$count" -gt "$want" ]; then
            echo "SOFT-FAIL G4 $slug/$category: $count > baseline $want"
            softfail=$((softfail + 1))
        fi
    done
done
echo "G4: counts recorded (soft in v1.2.4)"

# ------------------------------------------------------------------ goldens
echo
echo "== goldens: test/goldens/codegen =="
mkdir -p "$goldens" || exit 1
for slug in $golden_slugs; do
    got="$emit_dir/$slug.c"
    want="$goldens/$slug.c"
    sed -E 's/v[0-9]+\.[0-9]+\.[0-9]+/vX/g' "$got" >"$work/$slug.golden"
    if [ "$update_goldens" -eq 1 ]; then
        cp "$work/$slug.golden" "$want"
        echo "UPDATED $slug"
        continue
    fi

    if [ ! -f "$want" ]; then
        echo "FAIL golden $slug: missing $want (run --update-goldens after review)"
        soft_note "golden $slug"
        continue
    fi
    sed -E 's/v[0-9]+\.[0-9]+\.[0-9]+/vX/g' "$want" >"$work/$slug.want"
    if cmp -s "$work/$slug.want" "$work/$slug.golden"; then
        echo "PASS golden $slug"
    else
        echo "FAIL golden $slug: generated C differs from $want"
        diff -u "$work/$slug.want" "$work/$slug.golden" | head -n 12 | sed 's/^/    /'
        soft_note "golden $slug"
    fi
done

if [ "$update_goldens" -eq 1 ]; then
    echo "check-codegen-quality: goldens updated (review the diff before committing)"
    exit 0
fi

# --------------------------------------------------------------- baseline
if [ "$baseline_mode" -eq 1 ]; then
    echo
    echo "== baseline rows =="
    # G1-T2 rows
    for spec in $corpora; do
        slug="${spec%%|*}"
        rows="$(t2_rows "$slug" "$work/$slug.t2" 2>/dev/null)"
        if [ -n "$rows" ]; then
            while IFS="$(printf '\t')" read -r category count; do
                [ -n "$category" ] || continue
                printf 'G1-T2\t%s\t%s\t%s\tc11\tt2\t%s\t%s\t%s\t%s\n' \
                    "$slug" "$compiler_id" "$compiler_ver" "$category" "$count" "$commit" "$date_stamp"
            done <<EOF
$rows
EOF
        fi
    done
    # G2 row
    if [ -x "$work/g2app" ]; then
        g2_count="$(nm -g --defined-only "$work/g2app" | awk '$2 == "T" { print $3 }' | wc -l | tr -d ' ')"
        printf 'G2\tgreeter\t%s\t%s\tc11\tnm-g\tT\t%s\t%s\t%s\n' \
            "$compiler_id" "$compiler_ver" "$g2_count" "$commit" "$date_stamp"
    fi
    # G4 rows
    for spec in $corpora; do
        slug="${spec%%|*}"
        f="$emit_dir/$slug.c"
        inc_total=$(grep -c '^#include' "$f" || true)
        inc_uniq=$(grep '^#include' "$f" | sort -u | wc -l | tr -d ' ')
        proto_total=$(grep -cE '^[A-Za-z_][^=;]*\);[[:space:]]*$' "$f" || true)
        proto_uniq=$(grep -E '^[A-Za-z_][^=;]*\);[[:space:]]*$' "$f" | sort -u | wc -l | tr -d ' ')
        sret=$(grep -o '__ct_sret\|__ct_ret' "$f" | wc -l | tr -d ' ')
        col0=$(grep -c '^{' "$f" || true)
        dollar=$(grep -o '\$' "$f" | wc -l | tr -d ' ')
        wide=$(awk 'length > 120 { n++ } END { print n + 0 }' "$f")
        printf 'G4\t%s\t%s\t%s\tc11\tstruct\tduplicate-include\t%s\t%s\t%s\n' \
            "$slug" "$compiler_id" "$compiler_ver" "$((inc_total - inc_uniq))" "$commit" "$date_stamp"
        printf 'G4\t%s\t%s\t%s\tc11\tstruct\tduplicate-prototype\t%s\t%s\t%s\n' \
            "$slug" "$compiler_id" "$compiler_ver" "$((proto_total - proto_uniq))" "$commit" "$date_stamp"
        printf 'G4\t%s\t%s\t%s\tc11\tstruct\tct-sret\t%s\t%s\t%s\n' \
            "$slug" "$compiler_id" "$compiler_ver" "$sret" "$commit" "$date_stamp"
        printf 'G4\t%s\t%s\t%s\tc11\tstruct\tcol0-block\t%s\t%s\t%s\n' \
            "$slug" "$compiler_id" "$compiler_ver" "$col0" "$commit" "$date_stamp"
        printf 'G4\t%s\t%s\t%s\tc11\tstruct\tdollar-ident\t%s\t%s\t%s\n' \
            "$slug" "$compiler_id" "$compiler_ver" "$dollar" "$commit" "$date_stamp"
        printf 'G4\t%s\t%s\t%s\tc11\tstruct\tlinewidth120\t%s\t%s\t%s\n' \
            "$slug" "$compiler_id" "$compiler_ver" "$wide" "$commit" "$date_stamp"
    done
    exit 0
fi

# ------------------------------------------------------------------- SH-131
# Portability and symbol hygiene are a separate contract over the same 15
# corpora (CQ-2/CQ-5/CQ-6): c99-pedantic, no GNU statement expression, no
# sret scaffolding, no column-0 block, only `main` + `ct_*` global text
# symbols, `-g` local symbols, and the two emit shapes running identically.
echo
echo "== SH-131: portability and symbol hygiene =="
if [ -f test/ast/sh131_portability.sh ]; then
    if sh test/ast/sh131_portability.sh "$ct" >"$work/sh131.log" 2>&1; then
        tail -n 1 "$work/sh131.log"
    else
        sed 's/^/    /' "$work/sh131.log" | grep -E 'FAIL|sh131-portability' | head -n 20
        soft_note "SH-131 portability"
    fi
else
    echo "FAIL SH-131: test/ast/sh131_portability.sh is missing"
    soft_note "SH-131 portability"
fi

# ------------------------------------------------------------------ verdict
echo
if [ "$fail" -eq 0 ] && [ "$softfail" -eq 0 ]; then
    printf 'check-codegen-quality: OK (%d corpus, %s %s)\n' 15 "$compiler_id" "$compiler_ver"
    exit 0
fi
if [ "$fail" -eq 0 ]; then
    printf 'check-codegen-quality: SOFT-FAIL (%d soft finding(s); soft mode does not block)\n' "$softfail"
    if [ "$soft" -eq 1 ]; then
        exit 0
    fi
    exit 1
fi
printf 'check-codegen-quality: FAIL (%d hard failure(s))\n' "$fail"
if [ "$soft" -eq 1 ]; then
    exit 0
fi
exit 1
