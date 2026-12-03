#!/usr/bin/env bash
# LANG-45 S1 (b): a flat positional aggregate whose items are expressions,
# including a method call, becomes structured field writes.
#
# Claims (LANG-45 §2.1 / §4 / §5 J1-J9):
#   1. J1/J2 -- an `Option<String>`, `Result<String,int>`, user `Holder` and a
#      scalar-method `Scalar` brace declaration builds and runs, with the field
#      values the source asks for;
#   2. J3 -- the source matrix: a named receiver (`s`), a literal receiver
#      (`"x"`), a fresh `concat`, an `unwrap` retained once, and a `Pair`
#      mixing a place and a fresh value. The emitted C shows the declaration as
#      `{ 0 }` first, a place field as exactly one `ct_String_retain`, a fresh
#      field with none, and no second retain around `unwrap`;
#   3. J4 -- the live count returns to its baseline after the block, and does
#      not grow across four rounds;
#   4. J5 -- a fully initialised value releases once before `return` /
#      `break` / `continue`, and `clear()` + `release()` do not double free;
#   5. J6 -- every §2.2 form (nested / array / designated / compound temporary,
#      file scope / static / `new`, `?` / conditional / container field, a
#      receiver that is itself a call) still fails in the CT front end with
#      `E-TYPE-002` and a rewrite hint; no clang `no member` / `member
#      reference` line reaches stderr;
#   6. J7 -- method-free legacy brace lists (positional scalar, designated,
#      nested, `{0}`) keep their old behaviour;
#   7. J8 -- every positive fixture emits the same tree under `--ir=off` and
#      `--ir=on`, has no source-level dot call left, and zero-initialises the
#      target first;
#   8. J9 -- the J1/J3/J5 programs also run clean under ASan/UBSan.
#
# Usage: bash test/ast/lang45_agginit_call.sh <ct-ast>
set -u
CT=${1:?usage: lang45_agginit_call.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang45.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang45: %s%s\n' "$1" "${2:+: $2}" >&2; }

# emit <tag> <srcdir> <mode>: emit the C tree under $work/<tag>.d.
emit() {
    local tag=$1 dir=$2 mode=$3
    rm -rf "$work/$tag.d"
    mkdir -p "$work/$tag.d"
    ( cd "$root" && "$CT" build "$mode" --emit-c --no-line "$dir/prog.ct" \
        -o "$work/$tag.d" ) >"$work/$tag.emit" 2>&1
}

# make_bin <tag> <dir>: compile the emitted tree.
make_bin() {
    local tag=$1 dir=$2
    "$cc" -std=c99 -I "$dir" "$dir"/*.c -o "$work/$tag.bin" >"$work/$tag.cc" 2>&1
}

# build_run <tag> <dir>: emit, compile, run, compare with prog.exp.
build_run() {
    local tag=$1 dir=$2
    if ! emit "$tag" "$dir" --ir=off; then
        bad "$tag emit" "$(head -2 "$work/$tag.emit" | tr '\n' ' ')"
        return 1
    fi
    if ! make_bin "$tag" "$work/$tag.d"; then
        bad "$tag cc" "$(head -3 "$work/$tag.cc" | tr '\n' ' ')"
        return 1
    fi
    if ! "$work/$tag.bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "$tag run" "$(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
    if ! cmp -s "$dir/prog.exp" "$work/$tag.out"; then
        bad "$tag output" "$(diff "$dir/prog.exp" "$work/$tag.out" | head -8 | tr '\n' ' ')"
        return 1
    fi
    if grep -Eq '^[^/]*\.(to_string|concat|next|unwrap)\(' "$work/$tag.d/prog.c"; then
        bad "$tag C shape" "a source-level dot call survived into C"
        return 1
    fi
    if ! grep -q '= { 0 };' "$work/$tag.d/prog.c"; then
        bad "$tag C shape" "the target is not zero-initialised first"
        return 1
    fi
    ok "$tag"
    return 0
}

# ---------------------------------------------------------------------------
# J1/J2: the four positive families.
# ---------------------------------------------------------------------------
mkdir -p "$work/option"
cat >"$work/option/prog.ct" <<'CT'
struct Holder { int tag; String value; }
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        String s = "hello";
        Option<String> o = {1, s.to_string()};
        printf("inner %d %d %d\n", ct_str_live_count(), o.is_some(), o.value.len());
    }
    printf("after %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/option/prog.exp" <<'OUT'
base 0
inner 1 1 5
after 0
OUT

mkdir -p "$work/result"
cat >"$work/result/prog.ct" <<'CT'
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        String s = "hello";
        Result<String, int> r = {1, s.concat("!".as_str()), 0};
        printf("inner %d %d %d %d\n", ct_str_live_count(), r.is_ok(),
               r.value.len(), r.err);
    }
    printf("after %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/result/prog.exp" <<'OUT'
base 0
inner 1 1 6 0
after 0
OUT

mkdir -p "$work/holder"
cat >"$work/holder/prog.ct" <<'CT'
struct Holder { int tag; String value; }
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        String s = "hello";
        Holder h = {1, s.to_string()};
        printf("inner %d %d %d\n", ct_str_live_count(), h.tag, h.value.len());
        h.value.release();
        printf("manual %d\n", ct_str_live_count());
    }
    printf("after %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/holder/prog.exp" <<'OUT'
base 0
inner 1 1 5
manual 0
after 0
OUT

mkdir -p "$work/scalar"
cat >"$work/scalar/prog.ct" <<'CT'
struct Scalar { int x; }
struct Counter { int v; }
impl Counter {
    int next() {
        self->v = self->v + 1;
        return self->v;
    }
}
int main(void)
{
    Counter c;
    c.v = 4;
    Scalar x = {c.next()};
    printf("scalar %d\n", x.x);
    return x.x == 5 ? 0 : 1;
}
CT
cat >"$work/scalar/prog.exp" <<'OUT'
scalar 5
OUT

build_run option "$work/option"
build_run result "$work/result"
build_run holder "$work/holder"
build_run scalar "$work/scalar"

# ---------------------------------------------------------------------------
# J3: the source matrix and its C shape.
# ---------------------------------------------------------------------------
mkdir -p "$work/literal"
cat >"$work/literal/prog.ct" <<'CT'
int main(void)
{
    Option<String> o = {1, "x".to_string()};
    printf("lit %d %d\n", o.is_some(), o.value.len());
    return o.value.len() == 1 ? 0 : 1;
}
CT
cat >"$work/literal/prog.exp" <<'OUT'
lit 1 1
OUT

mkdir -p "$work/pair"
cat >"$work/pair/prog.ct" <<'CT'
struct Pair { String left; String right; }
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        String s = "hello";
        Pair p = {s, s.to_string()};
        printf("pair %d %d\n", p.left.len(), p.right.len());
        p.left.release();
        p.right.release();
        printf("manual %d\n", ct_str_live_count());
    }
    printf("after %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/pair/prog.exp" <<'OUT'
base 0
pair 5 5
manual 0
after 0
OUT

mkdir -p "$work/unwrap"
cat >"$work/unwrap/prog.ct" <<'CT'
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        Option<String> src = Option<String>::none();
        src.value = "x".to_string();
        src.has = 1;
        Option<String> o = {1, src.unwrap()};
        printf("inner %d %d\n", ct_str_live_count(), o.value.len());
        o.clear();
        printf("clear %d\n", ct_str_live_count());
        o.release();
        printf("release %d\n", ct_str_live_count());
    }
    printf("after %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/unwrap/prog.exp" <<'OUT'
base 0
inner 1 1
clear 1
release 1
after 0
OUT

mkdir -p "$work/multi"
cat >"$work/multi/prog.ct" <<'CT'
int main(void)
{
    String s = "ab";
    Option<String> a = {1, s.to_string()}, b = {1, s.concat("!".as_str())};
    printf("multi %d %d %d %d\n", a.is_some(), a.value.len(),
           b.is_some(), b.value.len());
    return a.value.len() == 2 && b.value.len() == 3 ? 0 : 1;
}
CT
cat >"$work/multi/prog.exp" <<'OUT'
multi 1 2 1 3
OUT

build_run literal "$work/literal"
build_run pair "$work/pair"
build_run unwrap "$work/unwrap"
build_run multi "$work/multi"

# A place field keeps exactly one retain, a fresh field none, and `unwrap` is
# not wrapped a second time.
if [ -f "$work/pair.d/prog.c" ]; then
    if [ "$(grep -c 'p\.left = ct_String_retain(&(s));' "$work/pair.d/prog.c")" -eq 1 ] \
        && grep -q 'p\.right = ct_String_to_string(&s);' "$work/pair.d/prog.c" \
        && ! grep -q 'ct_String_retain(&(ct_String_to_string' "$work/pair.d/prog.c"; then
        ok "J3 place retains once, fresh moves"
    else
        bad "J3 pair shape" "a place/fresh field lost its retain/move rule"
    fi
fi
if [ -f "$work/unwrap.d/prog.c" ]; then
    if [ "$(grep -c 'o\.value = ct_Option_String_unwrap(&src);' "$work/unwrap.d/prog.c")" -eq 1 ] \
        && ! grep -Eq 'ct_String_retain\(&\(ct_Option_String_unwrap' "$work/unwrap.d/prog.c"; then
        ok "J3 unwrap retains only inside its own body"
    else
        bad "J3 unwrap shape" "a second retain wraps the unwrap result"
    fi
fi

# ---------------------------------------------------------------------------
# J4: the live count is flat across rounds.
# ---------------------------------------------------------------------------
mkdir -p "$work/live"
cat >"$work/live/prog.ct" <<'CT'
int main(void)
{
    int i;
    int sum = 0;
    printf("base %d\n", ct_str_live_count());
    for (i = 0; i < 4; i++) {
        String s = "hello";
        Option<String> o = {1, s.to_string()};
        sum = sum + o.value.len();
        printf("round %d live %d\n", i, ct_str_live_count());
    }
    printf("sum %d after %d\n", sum, ct_str_live_count());
    return 0;
}
CT
cat >"$work/live/prog.exp" <<'OUT'
base 0
round 0 live 1
round 1 live 1
round 2 live 1
round 3 live 1
sum 20 after 0
OUT
build_run live "$work/live"

# ---------------------------------------------------------------------------
# J5: early exits release once, clear()/release() do not double free.
# ---------------------------------------------------------------------------
mkdir -p "$work/early"
cat >"$work/early/prog.ct" <<'CT'
int early(int flag)
{
    String s = "x";
    Option<String> o = {1, s.to_string()};
    if (flag) {
        return o.value.len();
    }
    return 0;
}

int loop_once(void)
{
    int i;
    int total = 0;
    for (i = 0; i < 4; i++) {
        String s = "y";
        Option<String> o = {1, s.to_string()};
        if (i == 1) {
            continue;
        }
        if (i == 3) {
            break;
        }
        total = total + o.value.len();
    }
    return total;
}

int main(void)
{
    printf("early %d live %d\n", early(1), ct_str_live_count());
    printf("early0 %d live %d\n", early(0), ct_str_live_count());
    printf("loop %d live %d\n", loop_once(), ct_str_live_count());
    return 0;
}
CT
cat >"$work/early/prog.exp" <<'OUT'
early 1 live 0
early0 0 live 0
loop 2 live 0
OUT
build_run early "$work/early"

if [ -f "$work/early.d/prog.c" ]; then
    if python3 - "$work/early.d/prog.c" <<'PY'
import re, sys
src = open(sys.argv[1], encoding="utf-8").read().splitlines()

def body(name):
    out, depth, started = [], 0, False
    for line in src:
        if not started:
            if re.match(r"^.*int ct_%s\([^;]*\)\s*\{" % name, line):
                started = True
                depth = line.count("{") - line.count("}")
            continue
        out.append(line)
        depth += line.count("{") - line.count("}")
        if depth == 0:
            break
    return out

early = body("early")
loop = body("loop_once")
if not early or not loop:
    sys.exit("a function body is missing")
# every return in early() releases both owners first
for i, line in enumerate(early):
    if re.match(r"\s*return\b", line):
        prev = early[i - 1] if i > 0 else ""
        if "ct_String_release(&s);" not in prev:
            sys.exit("early(): a return leaves the owner unreleased")
# one release per control path: two returns, then continue / break / tail
if sum("ct_Option_String_release(&o);" in l for l in early) != 2:
    sys.exit("early(): the release count changed")
if sum("ct_String_release(&s);" in l for l in early) != 2:
    sys.exit("early(): the string release count changed")
if sum("ct_Option_String_release(&o);" in l for l in loop) != 3:
    sys.exit("loop_once(): the release count changed")
if sum("ct_String_release(&s);" in l for l in loop) != 3:
    sys.exit("loop_once(): the string release count changed")
PY
    then
        ok "J5 early exits release before the jump"
    else
        bad "J5 early exit shape" "a return/break/continue is not preceded by its release"
    fi
fi

# ---------------------------------------------------------------------------
# J6: every unsupported form still fails in the front end with E-TYPE-002.
# ---------------------------------------------------------------------------
neg() { # <tag> <label>  (the program body arrives on stdin)
    local tag=$1 label=$2
    mkdir -p "$work/neg_$tag"
    cat >"$work/neg_$tag/prog.ct"
    if ! ( cd "$root" && "$CT" --diag-codes "$work/neg_$tag/prog.ct" \
             -o "$work/neg_$tag/out.c" ) \
            >"$work/neg_$tag.out" 2>"$work/neg_$tag.err"; then
        if grep -q 'E-TYPE-002' "$work/neg_$tag.err" \
            && grep -Eqi 'assign|initiali[sz]e|flatten|automatic local|bind' "$work/neg_$tag.err" \
            && ! grep -Eqi 'no member|member reference|error: expected|clang' \
                    "$work/neg_$tag.err"; then
            ok "J6 $label"
        else
            bad "J6 $label" "$(head -2 "$work/neg_$tag.err" | tr '\n' ' ')"
        fi
    else
        bad "J6 $label" "was accepted"
    fi
}

neg nested "nested aggregate" <<'CT'
struct Pair { String a; String b; }
struct Outer { Pair p; int n; }
int main(void) {
    String s = "x";
    Outer o = {{1, s.to_string()}};
    (void)o;
    return 0;
}
CT

neg array "array of aggregates" <<'CT'
struct Holder { int tag; String value; }
int main(void) {
    String s = "x";
    Holder a[1] = {{1, s.to_string()}};
    (void)a;
    return 0;
}
CT

neg designated "designated initializer" <<'CT'
struct Holder { int tag; String value; }
int main(void) {
    String s = "x";
    Holder h = {.value = s.to_string()};
    (void)h;
    return 0;
}
CT

neg compound "compound temporary" <<'CT'
struct Holder { int tag; String value; }
void take(Holder h) { (void)h; }
int main(void) {
    String s = "x";
    take((Holder){1, s.to_string()});
    return 0;
}
CT

neg global "file scope" <<'CT'
struct Holder { int tag; String value; }
Holder g = {1, "x".to_string()};
int main(void) { return 0; }
CT

neg localstatic "local static" <<'CT'
struct Holder { int tag; String value; }
int main(void) {
    String s = "x";
    static Holder h = {1, s.to_string()};
    (void)h;
    return 0;
}
CT

neg newobj "'new'" <<'CT'
struct Holder { int tag; String value; }
int main(void) {
    String s = "x";
    Box<Holder> b = new Holder {1, s.to_string()};
    b.release();
    return 0;
}
CT

neg tryitem "item with ?" <<'CT'
struct Holder { String value; String other; }
Result<String, int> run(void) {
    Result<String, int> src = Result<String, int>::ok("y".to_string());
    String s = "x";
    Holder h = {src?, s.to_string()};
    return Result<String, int>::ok(h.other);
}
int main(void) { return 0; }
CT

neg conditional "conditional item" <<'CT'
struct Holder { int tag; String value; }
int main(void) {
    String s = "x";
    Holder h = {1, s.to_string().len() == 1 ? s.to_string() : s.to_string()};
    (void)h;
    return 0;
}
CT

neg contfield "container field" <<'CT'
struct Bag { int n; Vec<String> items; }
int main(void) {
    String s = "x";
    Bag b = {1, {s.to_string()}};
    (void)b;
    return 0;
}
CT

neg recvcall "receiver is a call result" <<'CT'
struct Holder { int tag; String value; }
int main(void) {
    String s = "x";
    Holder h = {1, s.as_str().to_string()};
    (void)h;
    return 0;
}
CT

# The default text carries no stable code; --diag-codes is what appends it.
if ! ( cd "$root" && "$CT" "$work/neg_nested/prog.ct" \
         -o "$work/neg_nested/plain.c" ) >"$work/plain.out" 2>"$work/plain.err"; then
    if grep -q 'E-TYPE-002' "$work/plain.err"; then
        bad "J6 default text" "--diag-codes is not what gates the code"
    elif grep -qi 'aggregate initializer with a method call' "$work/plain.err"; then
        ok "J6 default text (no code without --diag-codes)"
    else
        bad "J6 default text" "$(head -1 "$work/plain.err")"
    fi
else
    bad "J6 default text" "the nested form was accepted without --diag-codes"
fi

# ---------------------------------------------------------------------------
# J7: method-free legacy brace lists keep their behaviour.
# ---------------------------------------------------------------------------
mkdir -p "$work/legacy"
cat >"$work/legacy/prog.ct" <<'CT'
struct Pair { int a; int b; }
int make(int x) { return x + 1; }
int main(void)
{
    Pair p = { make(1), 2 };
    Pair d = { .a = 3, .b = 4 };
    int z[2] = { 0 };
    printf("legacy %d %d %d %d %d\n", p.a, p.b, d.a, d.b, z[0]);
    return p.a == 2 && p.b == 2 && d.a == 3 && d.b == 4 ? 0 : 1;
}
CT
cat >"$work/legacy/prog.exp" <<'OUT'
legacy 2 2 3 4 0
OUT
build_run legacy "$work/legacy"

# ---------------------------------------------------------------------------
# J8: AST and LIR paths emit the same tree for every positive fixture.
# ---------------------------------------------------------------------------
for tag in option result holder scalar literal pair unwrap multi live early legacy; do
    if emit "par_${tag}_on" "$work/$tag" --ir=on; then
        if diff -r -q "$work/${tag}.d" "$work/par_${tag}_on.d" >/dev/null 2>&1; then
            ok "J8 $tag AST/LIR identical"
        else
            bad "J8 $tag AST/LIR" "$(diff -r -q "$work/${tag}.d" "$work/par_${tag}_on.d" | head -2 | tr '\n' ' ')"
        fi
    else
        bad "J8 $tag emit --ir=on" "$(head -2 "$work/par_${tag}_on.emit" | tr '\n' ' ')"
    fi
done

# ---------------------------------------------------------------------------
# J9: ASan/UBSan over the owning fixtures.
# ---------------------------------------------------------------------------
san_run() { # <tag>
    local tag=$1
    if ! emit "san_$tag" "$work/$tag" --ir=off; then
        bad "J9 $tag emit" "$(head -2 "$work/san_$tag.emit" | tr '\n' ' ')"
        return
    fi
    if "$cc" -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer \
            -I "$work/san_$tag.d" "$work/san_$tag.d"/*.c -o "$work/san_$tag.bin" \
            >"$work/san_$tag.cc" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 \
                "$work/san_$tag.bin" >"$work/san_$tag.out" 2>"$work/san_$tag.err"; then
            if grep -Eq 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
                    "$work/san_$tag.err"; then
                bad "J9 $tag" "$(head -3 "$work/san_$tag.err" | tr '\n' ' ')"
            elif cmp -s "$work/$tag/prog.exp" "$work/san_$tag.out"; then
                ok "J9 $tag ASan/UBSan"
            else
                bad "J9 $tag output" "$(diff "$work/$tag/prog.exp" "$work/san_$tag.out" | head -4 | tr '\n' ' ')"
            fi
        else
            bad "J9 $tag run" "$(head -3 "$work/san_$tag.err" | tr '\n' ' ')"
        fi
    elif grep -qi 'sanitizer' "$work/san_$tag.cc"; then
        ok "J9 $tag (skipped: the host compiler has no sanitizer runtime)"
    else
        bad "J9 $tag cc" "$(head -3 "$work/san_$tag.cc" | tr '\n' ' ')"
    fi
}
san_run option
san_run result
san_run holder
san_run pair
san_run unwrap
san_run multi
san_run live
san_run early

printf 'lang45_agginit_call: %d checks, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
