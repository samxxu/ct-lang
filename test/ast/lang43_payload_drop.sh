#!/usr/bin/env bash
# LANG-43 (D34-8 档3): an `Option` / `Result` value payload is released at the
# scope exit of the local that owns it, `clear()` releases it exactly once, an
# explicit `impl Drop` host does not stack a second release, and `unwrap()`
# hands back a retained copy that stays valid after the owner's scope.
#
# Claims (LANG-43 §3 J1-J4):
#   1. J1 -- a value-local `Option<String>` / `Result<String,int>` in a block:
#      `ct_str_live_count()` is back to the baseline after the block (before the
#      fix the payload had no release site and the count grew by one each);
#   2. J2 -- `clear()` releases the payload once: the probe line appears exactly
#      once, the scope exit does not run a second release, and nothing aborts;
#   3. J3 -- a host with an explicit `impl Drop` owns the body: the emitted C
#      carries the author's single `o.release()`, never a generated
#      `Option_..._Drop_drop(&_self->o)`; a host with no explicit impl still
#      gets exactly one glue drop for the field;
#   4. J4 -- `o.unwrap()` returns a retained copy (`String_retain` in the
#      emitted `Option_..._unwrap`), so the value stays valid after the owner's
#      scope exit (ASan/UBSan report nothing);
#   5. the AST path (`--ir=off`) and the LIR path (`--ir=on`) emit the same C
#      tree byte for byte.
#
# Usage: bash test/ast/lang43_payload_drop.sh <ct-ast>
set -u
CT=${1:?usage: lang43_payload_drop.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cc=${CC:-cc}
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/lang43.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL lang43: %s%s\n' "$1" "${2:+: $2}" >&2; }

# emit <tag> <dir> <mode>: emit the C tree under $work/<tag>.
emit() {
    local tag=$1 dir=$2 mode=$3
    rm -rf "$work/$tag"
    mkdir -p "$work/$tag"
    ( cd "$root" && "$CT" build "$mode" --emit-c --no-line "$dir/prog.ct" \
        -o "$work/$tag" ) >"$work/$tag.emit" 2>&1
}

run_bin() { # <tag> <bin> <expected>
    local tag=$1 bin=$2 exp=$3
    if ! "$bin" >"$work/$tag.out" 2>"$work/$tag.err"; then
        bad "$tag run" "$(head -2 "$work/$tag.err" | tr '\n' ' ')"
        return 1
    fi
    if ! cmp -s "$exp" "$work/$tag.out"; then
        bad "$tag output" "$(diff "$exp" "$work/$tag.out" | head -8 | tr '\n' ' ')"
        return 1
    fi
    ok "$tag"
    return 0
}

# ---------------------------------------------------------------------------
# 1. J1: the payloads are released at the block exit (live back to baseline).
# ---------------------------------------------------------------------------
mkdir -p "$work/j1"
cat >"$work/j1/prog.ct" <<'CT'
int main(void)
{
    printf("base %d\n", ct_str_live_count());
    {
        Option<String> a = Option<String>::none();
        a.value = "one".to_string();
        a.has = 1;

        Result<String, int> r = { 0 };
        r.value = "two".to_string();
        r.ok = 1;

        printf("inner %d a=%d r=%d\n", ct_str_live_count(),
               a.is_some(), r.is_ok());
    }
    printf("after %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j1/prog.exp" <<'OUT'
base 0
inner 2 a=1 r=1
after 0
OUT

# ---------------------------------------------------------------------------
# 2. J2: clear() releases the payload exactly once, no second release.
# ---------------------------------------------------------------------------
mkdir -p "$work/j2"
cat >"$work/j2/prog.ct" <<'CT'
struct Probe { int id; }
impl Probe {
    Probe retain() { return *self; }
    void release() { printf("probe %d\n", self->id); }
}

int main(void)
{
    {
        Option<Probe> o = Option<Probe>::none();
        Probe p;
        p.id = 7;
        o.value = p;
        o.has = 1;
        o.clear();
        printf("after clear\n");
    }
    printf("end\n");
    return 0;
}
CT
cat >"$work/j2/prog.exp" <<'OUT'
probe 7
after clear
end
OUT

# ---------------------------------------------------------------------------
# 3. J3: an explicit impl Drop host does not stack a second field release.
# ---------------------------------------------------------------------------
mkdir -p "$work/j3"
cat >"$work/j3/prog.ct" <<'CT'
struct Host { Option<String> o; } use Drop

impl Drop for Host {
    void drop() {
        self->o.release();
    }
}

struct GlueHost { Option<String> o; } use Drop

int main(void)
{
    {
        own Host *h = malloc(sizeof(struct Host));
        h->o = Option<String>::none();
        h->o.value = "explicit".to_string();
        h->o.has = 1;
        delete h;
    }
    printf("after explicit host %d\n", ct_str_live_count());
    {
        own GlueHost *g = malloc(sizeof(struct GlueHost));
        g->o = Option<String>::none();
        g->o.value = "glue".to_string();
        g->o.has = 1;
        delete g;
    }
    printf("after glue host %d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j3/prog.exp" <<'OUT'
after explicit host 0
after glue host 0
OUT

# ---------------------------------------------------------------------------
# 4. J4: unwrap() keeps the payload alive after the owner's scope exit.
# ---------------------------------------------------------------------------
mkdir -p "$work/j4"
cat >"$work/j4/prog.ct" <<'CT'
int main(void)
{
    String v;
    {
        Option<String> a = Option<String>::none();
        a.value = "kept".to_string();
        a.has = 1;
        v = a.unwrap();
    }
    char vbuf[16];
    v.to_char_str(vbuf, 16);
    printf("v=%s live=%d\n", vbuf, ct_str_live_count());
    v.release();
    printf("live=%d\n", ct_str_live_count());
    return 0;
}
CT
cat >"$work/j4/prog.exp" <<'OUT'
v=kept live=1
live=0
OUT

# ---------------------------------------------------------------------------
# Compile and run every program.
# ---------------------------------------------------------------------------
for tag in j1 j2 j3 j4; do
    rm -rf ".ctbuild"
    if ! ( cd "$root" && "$CT" build --ir=off "$work/$tag/prog.ct" \
            -o "$work/$tag.bin" ) >"$work/$tag.build" 2>&1; then
        bad "$tag build" "$(head -3 "$work/$tag.build" | tr '\n' ' ')"
        continue
    fi
    run_bin "$tag" "$work/$tag.bin" "$work/$tag/prog.exp"
done

# ---------------------------------------------------------------------------
# J3 C-shape: the explicit implementation owns the body; the generated glue
# host keeps exactly one field drop. `--ir=off` is the oracle here.
# ---------------------------------------------------------------------------
if emit j3_off "$work/j3" --ir=off; then
    body=$(python3 - "$work/j3_off/prog.c" <<'PY'
import re, sys
src = open(sys.argv[1], encoding="utf-8").read()
lines = src.splitlines()
def body(name):
    # a definition starts at column 0 and opens the body on the same line;
    # the prototype (`...;`) and the call sites are skipped.
    for n, line in enumerate(lines):
        if not re.match(r"^[A-Za-z_]", line):
            continue
        if not re.search(r"\b" + re.escape(name) + r"\s*\(", line):
            continue
        if "{" not in line or line.rstrip().endswith(";"):
            continue
        depth = 0
        out = []
        for line2 in lines[n:]:
            out.append(line2)
            depth += line2.count("{") - line2.count("}")
            if depth == 0:
                break
        return "\n".join(out)
    return None
explicit = body("ct_Host_Drop_drop")
glue = body("ct_GlueHost_Drop_drop")
print("explicit_missing" if explicit is None else
      "explicit_rel=%d explicit_cascade=%d" % (
          explicit.count("ct_Option_String_release(&_self->o)"),
          explicit.count("ct_Option_String_Drop_drop(&_self->o)")))
print("glue_missing" if glue is None else
      "glue_cascade=%d glue_rel=%d" % (
          glue.count("ct_Option_String_Drop_drop(&_self->o)"),
          glue.count("ct_Option_String_release(&_self->o)")))
PY
)
    printf '%s\n' "$body" >"$work/j3.shape"
    if [ "$(printf '%s\n' "$body" | sed -n '1p')" = "explicit_rel=1 explicit_cascade=0" ] \
        && [ "$(printf '%s\n' "$body" | sed -n '2p')" = "glue_cascade=1 glue_rel=0" ]; then
        ok "J3 explicit Drop host (single release, no stacked glue)"
    else
        bad "J3 C shape" "$(printf '%s' "$body" | tr '\n' ' ')"
    fi
else
    bad "J3 emit" "$(head -3 "$work/j3_off.emit" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# J4 C-shape: unwrap returns a retained copy.
# ---------------------------------------------------------------------------
if emit j4_off "$work/j4" --ir=off; then
    # LANG-51: `Option<String>`'s layout and methods live with their owner
    # (the String layer unit), so the definition can be in any emitted .c.
    cat "$work/j4_off"/*.c >"$work/j4_off.all.c"
    if python3 - "$work/j4_off.all.c" <<'PY'
import re, sys
src = open(sys.argv[1], encoding="utf-8").read()
lines = src.splitlines()
body = None
for n, line in enumerate(lines):
    if not re.match(r"^[A-Za-z_]", line):
        continue
    if not re.search(r"\bct_Option_String_unwrap\s*\(", line):
        continue
    if "{" not in line or line.rstrip().endswith(";"):
        continue
    depth = 0
    out = []
    for line2 in lines[n:]:
        out.append(line2)
        depth += line2.count("{") - line2.count("}")
        if depth == 0:
            break
    body = "\n".join(out)
    break
if body is None:
    sys.exit("no ct_Option_String_unwrap definition")
if "ct_String_retain(" not in body:
    sys.exit("unwrap body has no String_retain")
if "self->value" not in body:
    sys.exit("unwrap body does not answer the payload")
PY
    then
        ok "J4 unwrap returns a retained copy"
    else
        bad "J4 C shape" "ct_Option_String_unwrap does not retain its payload"
    fi
else
    bad "J4 emit" "$(head -3 "$work/j4_off.emit" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# AST/LIR byte equality on the J1 program.
# ---------------------------------------------------------------------------
for mode in off on; do
    emit "j1_$mode" "$work/j1" "--ir=$mode" || bad "emit j1 $mode" \
        "$(head -3 "$work/j1_$mode.emit" | tr '\n' ' ')"
done
if diff -r -q "$work/j1_off" "$work/j1_on" >/dev/null 2>&1; then
    ok "J1 AST/LIR paths emit the same C"
else
    bad "J1 AST/LIR" "$(diff -r -q "$work/j1_off" "$work/j1_on" | head -2 | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# ASan/UBSan on the unwrap program: releasing the owner must not invalidate
# the retained copy.
# ---------------------------------------------------------------------------
if emit j4_san "$work/j4" --ir=off; then
    if "$cc" -std=c99 -fsanitize=address,undefined -fno-omit-frame-pointer \
            -I "$work/j4_san" "$work/j4_san"/*.c -o "$work/j4.san.bin" \
            >"$work/j4.san.cc" 2>&1; then
        if ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1 \
                "$work/j4.san.bin" >"$work/j4.san.out" 2>"$work/j4.san.err"; then
            if grep -Eq 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
                    "$work/j4.san.err"; then
                bad "J4 ASan/UBSan" "$(head -3 "$work/j4.san.err" | tr '\n' ' ')"
            elif cmp -s "$work/j4/prog.exp" "$work/j4.san.out"; then
                ok "J4 ASan/UBSan (no report)"
            else
                bad "J4 ASan output" "$(diff "$work/j4/prog.exp" "$work/j4.san.out" | head -4 | tr '\n' ' ')"
            fi
        else
            bad "J4 ASan run" "$(head -3 "$work/j4.san.err" | tr '\n' ' ')"
        fi
    elif grep -qi 'sanitizer' "$work/j4.san.cc"; then
        ok "J4 ASan/UBSan (skipped: the host compiler has no sanitizer runtime)"
    else
        bad "J4 ASan build" "$(head -3 "$work/j4.san.cc" | tr '\n' ' ')"
    fi
else
    bad "J4 ASan emit" "$(head -2 "$work/j4_san.emit" | tr '\n' ' ')"
fi

printf 'lang43_payload_drop: %d checks, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
