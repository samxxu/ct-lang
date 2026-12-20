#!/bin/sh
#
# s2_probe.sh - REF-4 R4-1: read-only verification of the S2 premises for
# eliding duplicate `pub` declarations.
#
# Every fixture is built under $TMPDIR; the repository and its sources are
# never modified.  The probe asserts the five facts the elision rule depends on:
#
#   V1  a same-signature duplicate `pub` declaration is redundant source:
#       deleting it leaves the generated `.h` prototypes and the `.abi.h`
#       (prototypes, `LIB_ABI_HASH`, order) byte-identical
#   V2  a `pub` declaration whose definition is not `pub` IS the export
#       source: deleting it drops the prototype and the `--lib` export scan
#       refuses the unit
#   V3  a cross-unit `pub` declaration owns the header that publishes the
#       symbol: the real `TypeCheck.type.ct` facade is the only declaration seen
#       by units that import `TypeCheck` only
#   V4  an attribute on the declaration is carried into the generated C
#       prototype; deleting the declaration drops it (ABI header unchanged)
#   V5  documentation comments live only in the source; they are not emitted
#   V6  declaration order drives the generated `.h` order, not the `.abi.h`
#       order/hash
#
# Usage: sh test/ref4/s2_probe.sh <ct-ast>
# Exit:  0 every premise holds, 1 otherwise.
set -u

ctast=${1:?usage: s2_probe.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=${REF4_ROOT:-$(cd -- "$(dirname -- "$0")/../.." && pwd)}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/ref4s2.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

cc=${CC:-cc}
fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL s2: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

# build_lib <fixture-dir> <outdir>
build_lib() {
    mkdir -p "$2" || return 1
    ( cd "$1" && "$ctast" build --lib -I . app/lib.h.ct --outdir "$2" ) \
        >"$work/lib.log" 2>&1
}

# ---------------------------------------------------------------- V1 --------
v1=$work/v1
mkdir -p "$v1/app"
cat >"$v1/app/lib.h.ct" <<'EOF'
namespace app;

pub struct Facade {
    int unused;
}

pub int one(int x);
pub int two(int x);

pub int one(int x)
{
    return x + 1;
}

pub int two(int x)
{
    return x + 2;
}
EOF
if build_lib "$v1" "$v1/out"; then
    ok "V1 duplicate fixture builds"
    cp "$v1/out/lib.abi.h" "$v1/first.abi.h" || bad "V1 save .abi.h"
    cp "$v1/out/lib.h" "$v1/first.h" || bad "V1 save .h"
    sed -i.bak '/^pub int one(int x);$/d; /^pub int two(int x);$/d' "$v1/app/lib.h.ct"
    if build_lib "$v1" "$v1/out2"; then
        ok "V1 builds again without the declarations"
        cmp -s "$v1/first.abi.h" "$v1/out2/lib.abi.h" \
            && ok "V1 .abi.h byte-identical (hash + order)" \
            || bad "V1 .abi.h changed" "$(diff -u "$v1/first.abi.h" "$v1/out2/lib.abi.h" | head -n 6)"
        if [ "$(grep -c '^int ct_app_' "$v1/out2/lib.h")" -eq 2 ] \
           && cmp -s "$v1/first.h" "$v1/out2/lib.h"; then
            ok "V1 generated .h identical (2 prototypes, same order)"
        else
            bad "V1 generated .h changed"
        fi
    else
        bad "V1 second build" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
    fi
else
    bad "V1 duplicate fixture builds" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------- V2 --------
v2=$work/v2
mkdir -p "$v2/app"
cat >"$v2/app/lib.h.ct" <<'EOF'
namespace app;

pub struct Facade {
    int unused;
}

pub int one(int x);

int one(int x)
{
    return x + 1;
}
EOF
if build_lib "$v2" "$v2/out"; then
    ok "V2 declaration-only export fixture builds"
    grep -q 'ct_app_one' "$v2/out/lib.abi.h" \
        && ok "V2 .abi.h declares the symbol" \
        || bad "V2 .abi.h misses the symbol"
    sed -i.bak '/^pub int one(int x);$/d' "$v2/app/lib.h.ct"
    if build_lib "$v2" "$v2/out2"; then
        bad "V2 build must fail after deleting the only pub marker"
    else
        if grep -q "no exported functions" "$work/lib.log"; then
            ok "V2 deletion is refused: $(grep 'no exported functions' "$work/lib.log" | head -n 1)"
        else
            bad "V2 failure message" "$(tail -n 2 "$work/lib.log" | tr '\n' ' ')"
        fi
        [ -f "$v2/out2/lib.abi.h" ] && bad "V2 refusal left an .abi.h behind" \
            || ok "V2 refusal writes no .abi.h"
    fi
else
    bad "V2 declaration-only export fixture builds" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------- V3 --------
seed="$root/bootstrap/ct-ast"
# REF-3c O7.2 moved the 11 inference entry points onto the `ct_TypeInfer*`
# companions.  The narrow TypeCheck.type.ct facade they used to ride is gone
# (a declaration without a definition would dangle), so V3 now asserts the
# landed arrangement: TypeCheck.h publishes no inference symbol, TypeInfer.h
# publishes the companion methods, and the one consumer that calls them
# imports the TypeInfer unit.
if ! grep -q 'ct_semantics_tc_is_iface_type\b' "$seed/TypeCheck.h" 2>/dev/null; then
    ok "V3 TypeCheck.h does not publish the removed inference facade"
else
    bad "V3 TypeCheck.h still publishes the removed inference facade"
fi
if grep -q 'ct_semantics_TypeInferIface_tc_is_iface_type' "$seed/TypeInfer.h" 2>/dev/null \
   && ! grep -qE 'ct_semantics_tc_is_iface_type\b' "$seed/TypeInfer.h" 2>/dev/null; then
    ok "V3 TypeInfer.h publishes the companion method, not the bare free symbol"
else
    bad "V3 TypeInfer.h companion method shape changed"
fi
if grep -q 'import semantics::TypeCheck' "$root/selfhost/ct-ast/tir/TBuilder.type.ct" \
   && grep -q 'import semantics::TypeInfer' "$root/selfhost/ct-ast/tir/TBuilder.type.ct"; then
    ok "V3 TBuilder imports TypeCheck + TypeInfer (the companions are cross-unit)"
else
    bad "V3 TBuilder import set changed"
fi
if [ "$(grep -cE '^pub int  ?tc_(type_has_array_init|needs_init|init_item_text|rewrite_init_text|rewrite_init_names)\(' "$root/selfhost/ct-ast/semantics/TypeCheck.type.ct")" -eq 5 ]; then
    ok "V3 TypeCheck.type.ct keeps the 5 remaining rewrite facade declarations"
else
    bad "V3 TypeCheck.type.ct facade count changed"
fi

# ------------------------------------------------------------- V4 / V5 ------
v4=$work/v4
mkdir -p "$v4/app"
cat >"$v4/app/lib.h.ct" <<'EOF'
namespace app;

pub struct Facade {
    int unused;
}

/* doc-marker: the only documentation of work. */
pub int work(int x) __attribute__((unused));

pub int work(int x)
{
    return x + 1;
}
EOF
if build_lib "$v4" "$v4/out"; then
    ok "V4 attribute fixture builds"
    grep -q '__attribute__((unused))' "$v4/out/lib.c" \
        && ok "V4 declaration attribute is carried into the generated C prototype" \
        || bad "V4 attribute missing from the generated C"
    grep -q 'doc-marker' "$v4/out/lib.c" "$v4/out/lib.h" "$v4/out/lib.abi.h" 2>/dev/null \
        && bad "V5 documentation comment leaked into generated output" \
        || ok "V5 documentation comments are not emitted"
    cp "$v4/out/lib.abi.h" "$v4/first.abi.h"
    sed -i.bak '/^\/\* doc-marker/d; /^pub int work(int x) __attribute__/d' "$v4/app/lib.h.ct"
    if build_lib "$v4" "$v4/out2"; then
        grep -q '__attribute__((unused))' "$v4/out2/lib.c" \
            && bad "V4 attribute survived without its declaration" \
            || ok "V4 deleting the declaration drops the attribute"
        cmp -s "$v4/first.abi.h" "$v4/out2/lib.abi.h" \
            && ok "V4 .abi.h unchanged by the declaration-only attribute" \
            || bad "V4 .abi.h changed"
    else
        bad "V4 second build" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
    fi
else
    bad "V4 attribute fixture builds" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------- V6 --------
v6=$work/v6
mkdir -p "$v6/app"
cat >"$v6/app/lib.h.ct" <<'EOF'
namespace app;

pub struct Facade {
    int unused;
}

pub int two(int x);
pub int one(int x);

pub int one(int x)
{
    return x + 1;
}

pub int two(int x)
{
    return x + 2;
}
EOF
if build_lib "$v6" "$v6/out"; then
    ok "V6 order fixture builds"
    first=$(grep -n '^int ct_app_' "$v6/out/lib.h" | head -n 1 | sed 's/.*ct_app_\([a-z]*\).*/\1/')
    cp "$v6/out/lib.abi.h" "$v6/first.abi.h"
    sed -i.bak '/^pub int two(int x);$/d; /^pub int one(int x);$/d' "$v6/app/lib.h.ct"
    if build_lib "$v6" "$v6/out2"; then
        second=$(grep -n '^int ct_app_' "$v6/out2/lib.h" | head -n 1 | sed 's/.*ct_app_\([a-z]*\).*/\1/')
        if [ "$first" = two ] && [ "$second" = one ]; then
            ok "V6 .h order follows the declaration order (two,one) then the definition order (one,two)"
        else
            bad "V6 unexpected .h order" "before=$first after=$second"
        fi
        cmp -s "$v6/first.abi.h" "$v6/out2/lib.abi.h" \
            && ok "V6 .abi.h order/hash unaffected (it is sorted)" \
            || bad "V6 .abi.h changed"
    else
        bad "V6 second build" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
    fi
else
    bad "V6 order fixture builds" "$(tail -n 3 "$work/lib.log" | tr '\n' ' ')"
fi

# ------------------------------------------------------------- verdict ------
if [ "$fail" -eq 0 ]; then
    printf 's2_probe: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 's2_probe: FAIL (%d failed, %d passed)\n' "$fail" "$pass" >&2
exit 1
