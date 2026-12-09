#!/bin/sh
#
# v1-PH-5 S1: `Type::name(...)` static calls.
#
# Sections (the card's C1/C2/C3/C7):
#   C1  non-generic `Type::name`, from the declaring unit and cross unit
#   C2  generic `Type<Args>::name` (zero regression)
#   C3  `ns::Type::name`
#   C7  a 3-segment trait call splits by the map's host kind: a namespace
#       host takes the receiver-free recipe (`probe::Q::g`), a type host keeps
#       form 5 (`a::ALen::len`); a wrong actual on the namespace host is the
#       method's own type mismatch, not a receiver-form arity mismatch.
#
# Usage: sh test/ast/static_colon.sh <ct-ast>
set -u
ctast=${1:?usage: static_colon.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
fix="$root/test/ast/330_static_colon"
p25="$root/test/modules/p25_static_argtype"
work=$(mktemp -d "${TMPDIR:-/tmp}/staticcolon.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0

ok() { echo "ok   static_colon/$1"; }
bad() { echo "FAIL static_colon/$1: $2" >&2; fail=1; }

# build_run <name> <source> <expected stdout>
build_run()
{
    name=$1
    src=$2
    exp=$3
    if "$ctast" build "$src" -o "$work/$name" >"$work/$name.log" 2>"$work/$name.err" \
       && "$work/$name" >"$work/$name.stdout" 2>&1; then
        if cmp -s "$work/$name.stdout" "$exp"; then
            ok "$name"
            return 0
        fi
        bad "$name" "stdout differs from $(basename "$exp")"
    else
        bad "$name" "$(head -4 "$work/$name.err")"
    fi
    return 1
}

# --- C1: non-generic `Type::name`, same unit and cross unit -----------------
build_run C1 "$fix/prog.ct" "$fix/prog.expected.out"

# --- C2: the generic form is unchanged -------------------------------------
build_run C2 "$fix/generic.ct" "$fix/generic.expected.out"

# --- C3: `ns::Type::name` ---------------------------------------------------
build_run C3 "$fix/qualified.ct" "$fix/qualified.expected.out"

# --- C7: 3-segment host split by the map's host kind ------------------------
# namespace host: the recipe is receiver-free and lands in `ct_probe_g`.
rm -rf "$work/c7ns"
mkdir -p "$work/c7ns"
if "$ctast" build --emit-c -I "$p25" "$fix/ns_host.ct" -o "$work/c7ns" \
        >"$work/c7ns.log" 2>"$work/c7ns.err" \
   && grep -qF 'ct_probe_g(' "$work/c7ns"/*.c; then
    ok "C7_ns_host"
else
    bad "C7_ns_host" "$(head -4 "$work/c7ns.err")"
fi
# the same call with an int actual: the method's parameter is compared, so the
# diagnostic is a type mismatch and never the old receiver-form arity error.
rm -rf "$work/c7nsb"
mkdir -p "$work/c7nsb"
if ! "$ctast" build --emit-c -I "$p25" "$fix/ns_host_bad.ct" -o "$work/c7nsb" \
        >"$work/c7nsb.log" 2>"$work/c7nsb.err" \
   && grep -qF "error: type mismatch: 'g' argument 1: expected 'char *', got 'int'" "$work/c7nsb.err" \
   && ! grep -qF "arity mismatch" "$work/c7nsb.err"; then
    ok "C7_ns_host_type"
else
    bad "C7_ns_host_type" "$(head -4 "$work/c7nsb.err")"
fi
# type host: `a::ALen::len(s)` keeps the receiver-explicit form 5.
build_run C7_form5 "$root/test/modules/p20_qual_arity/ok.ct" \
    "$root/test/modules/p20_qual_arity/expected.out"

[ "$fail" -eq 0 ] || exit 1
echo "OK static_colon (C1/C2/C3/C7)"
