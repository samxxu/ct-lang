#!/usr/bin/env bash
# lang72_try_owning.sh - LANG-72: a `?` on an owning payload must not over-retain.
#
# The `?` error edge copied `qt.err` into `_ct_eN`, zeroed `qt`, and passed
# `_ct_eN` to `Result::err`, which retains once more. `_ct_eN`'s own reference
# was never released, so the payload survived the outer release.
#
# Usage: sh test/ast/lang72_try_owning.sh <ct-ast-binary>
# Exit: 0 pass, 1 fail.
set -u
CT=${1:?usage: lang72_try_owning.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/lang72.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL lang72: $1" >&2; fail=1; }

cat > "$work/try_leak.ct" <<'CT'
Result<long, String> inner(void) { return Result<long, String>::err("boom".to_string()); }
Result<long, String> g(void) { long v = inner()?; return Result<long, String>::ok(v); }
int main(void)
{
    Result<long, String> r = g();
    printf("g ok=%d refs=%d live=%d\n", r.ok, r.err.refs(), ct_str_live_count());
    r.release();
    printf("g after release live=%d\n", ct_str_live_count());
    return 0;
}
CT

if ! "$CT" build "$work/try_leak.ct" -o "$work/try_leak" >"$work/build.log" 2>&1; then
    bad "build failed: $(tail -3 "$work/build.log" | tr '\n' ' ')"
        exit "$fail"
fi
out=$("$work/try_leak" 2>&1)
printf '%s\n' "$out"
refs=$(printf '%s\n' "$out" | sed -n 's/.*refs=\([0-9]*\).*/\1/p' | head -1)
live=$(printf '%s\n' "$out" | sed -n 's/g after release live=\([0-9]*\).*/\1/p' | head -1)
[ "${refs:-x}" = "1" ] && ok "error payload held once (refs=1)" || bad "error payload retained ${refs:-?} times (want 1)"
[ "${live:-x}" = "0" ] && ok "nothing leaks after release (live=0)" || bad "leaked ${live:-?} String(s) after release (want 0)"
# A2: value-context `?` with a live use-Drop host; the error edge drops the host
# and only the returned result's payload remains. Field-host alias is covered by
# a separate probe (conservative suppression; no double free).
cat > "$work/try_host.ct" <<'CT'
struct Holder { String s; } use Drop
Result<long, String> inner(void) { return Result<long, String>::err("boom".to_string()); }
Result<long, String> g(void)
{
    Holder h = { "held".to_string() };
    long v = inner()?;
    return Result<long, String>::ok(v);
}
int main(void)
{
    Result<long, String> r = g();
    printf("host ok=%d refs=%d live=%d\n", r.ok, r.err.refs(), ct_str_live_count());
    r.release();
    printf("host after=%d\n", ct_str_live_count());
    return 0;
}
CT
cat > "$work/try_field.ct" <<'CT'
struct Holder { String s; Result<long, String> slot; } use Drop
Result<long, String> g(void)
{
    Holder h = { "held".to_string(), Result<long, String>::err("boom".to_string()) };
    long v = h.slot?;
    return Result<long, String>::ok(v);
}
int main(void)
{
    Result<long, String> r = g();
    printf("field ok=%d refs=%d live=%d\n", r.ok, r.err.refs(), ct_str_live_count());
    r.release();
    printf("field after=%d\n", ct_str_live_count());
    return 0;
}
CT
for tag in host field; do
    if ! "$CT" build "$work/try_$tag.ct" -o "$work/try_$tag" >"$work/try_$tag.build" 2>&1; then
        bad "$tag build failed: $(tail -3 "$work/try_$tag.build" | tr '\n' ' ')"
        continue
    fi
    out=$("$work/try_$tag" 2>&1)
    printf '%s\n' "$out"
    refs=$(printf '%s\n' "$out" | sed -n 's/.*refs=\([0-9]*\).*/\1/p' | head -1)
    after=$(printf '%s\n' "$out" | sed -n "s/.*$tag after=\([0-9]*\).*/\1/p" | head -1)
    [ "${refs:-x}" = "1" ] && ok "$tag: error payload held once (refs=1)" || bad "$tag retained ${refs:-?} times (want 1)"
    [ "${after:-x}" = "0" ] && ok "$tag: no leak after release" || bad "$tag leaked ${after:-?} String(s)"
done
# A4: a three-level propagation chain keeps exactly one reference per layer.
cat > "$work/try_deep.ct" <<'CT'
Result<long, String> l1(void) { return Result<long, String>::err("boom".to_string()); }
Result<long, String> l2(void) { long v = l1()?; return Result<long, String>::ok(v); }
Result<long, String> l3(void) { long v = l2()?; return Result<long, String>::ok(v); }
int main(void)
{
    Result<long, String> r = l3();
    printf("deep ok=%d refs=%d live=%d\n", r.ok, r.err.refs(), ct_str_live_count());
    r.release();
    printf("deep after=%d\n", ct_str_live_count());
    return 0;
}
CT
if ! "$CT" build "$work/try_deep.ct" -o "$work/try_deep" >"$work/try_deep.build" 2>&1; then
    bad "deep build failed: $(tail -3 "$work/try_deep.build" | tr '\n' ' ')"
else
    out=$("$work/try_deep" 2>&1)
    printf '%s\n' "$out"
    refs=$(printf '%s\n' "$out" | sed -n 's/.*refs=\([0-9]*\).*/\1/p' | head -1)
    after=$(printf '%s\n' "$out" | sed -n 's/deep after=\([0-9]*\).*/\1/p' | head -1)
    [ "${refs:-x}" = "1" ] && ok "deep: error payload held once (refs=1)" || bad "deep retained ${refs:-?} times (want 1)"
    [ "${after:-x}" = "0" ] && ok "deep: no leak after release" || bad "deep leaked ${after:-?} String(s)"
fi
# A5: the owning-payload error edge is clean under ASan/UBSan.
mkdir -p "$work/san"
if "$CT" build --emit-c "$work/try_leak.ct" -o "$work/san" >"$work/san.emit" 2>&1 \
   && cc -std=c99 -fsanitize=address,undefined -I "$work/san" "$work/san"/*.c -o "$work/try_san" >"$work/san.cc" 2>&1 \
   && ASAN_OPTIONS=detect_leaks=0 "$work/try_san" >"$work/san.out" 2>"$work/san.err" \
   && [ ! -s "$work/san.err" ]; then
    ok "A5: ASan/UBSan clean"
else
    bad "A5 sanitizer: $(head -2 "$work/san.err" "$work/san.cc" 2>/dev/null | tr '\n' ' ')"
fi
exit "$fail"
