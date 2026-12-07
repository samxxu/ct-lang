#!/usr/bin/env bash
# LANG-56 probe: every owning `match` payload binding is a retained copy.
#
# LANG-29 B3 says a `match` binding is a retained copy / shallow sharing, but
# v1.3.5 only did that for `String`: a `Vec` / `Map` / `Box` payload was a bare
# alias with no retain and no arm release. A binding that escaped the arm
# dangled once the subject was released, and a manual `release()` freed the
# subject tree's own container.
#
# The fix routes every owning payload through the same declaration decision
# (retain on entry, release at the arm/block tail: `Vec_*`, `Map_*`, `Box_*`,
# `String`, ADT and Option/Result), so there is one helper pair per type and no
# second mechanism. This probe pins:
#
#   * the emitted shape for String / Vec / Map / Box / nested-ADT bindings;
#   * the recursive `JsonNode` fixture (`Vec` and `Map` payloads) under
#     AddressSanitizer + UBSan, with the binding's own reference released at
#     the arm tail;
#   * the escape case: a binding moved into an outer handle stays alive after
#     the subject's scope released its reference;
#   * the manual-release negative: `items.release()` inside the arm drops the
#     binding's reference only; the arm tail skips its guarded release and the
#     subject tree is still usable (no double free, no abort);
#   * a temporary subject: `match (make())` binds and releases a copy without
#     touching the subject temporary.
#
# Usage: bash test/ast/l56_match_ownership.sh <ct-ast>
set -u
CT=${1:?usage: l56_match_ownership.sh <ct-ast>}
CC=${CC:-cc}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/l56.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL l56: $1" >&2; }
dump() { sed 's/^/    /' "$1" >&2; }
has() { grep -qF -- "$2" "$1"; }
san="-fsanitize=address,undefined -fno-omit-frame-pointer"
sanrun() { # <bin> <out> <err>
    ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1 \
        "$1" >"$2" 2>"$3"
}

# ---- the positive fixture: recursive JsonNode, all owning payloads ----------
src="$root/test/ast/l56_match_payload/prog.ct"
if ! "$CT" "$src" -o "$tmp/prog.c" >"$tmp/o" 2>&1; then
    bad "the LANG-56 fixture did not compile"
    dump "$tmp/o"
else
    ok
fi

c="$tmp/prog.c"
if [ -f "$c" ]; then
    # A1: one retained declaration per owning payload kind, all spelled with
    # the type's own retain helper (no parallel implementation).
    for pair in \
        "Vec_JsonNode:ct_Vec_JsonNode_retain" \
        "Map_String_JsonNode:ct_Map_String_JsonNode_retain" \
        "String:ct_String_retain" \
        "Msg:ct_Msg_retain" \
        "Box_String:ct_Box_String_retain"
    do
        inst=${pair%%:*}
        helper=${pair#*:}
        if has "$c" "struct $inst bound __attribute__((unused)) = ${helper}(&_ct_match"; then
            ok
        else
            bad "$inst binding is not a retained copy"
        fi
    done
    # A1: every retained copy has its arm-tail release. Vec / Map are guarded
    # (`if (x.h != 0)`), String / ADT / Box release themselves.
    for call in \
        "if (bound.h != 0) (void)ct_Vec_JsonNode_release(&bound);" \
        "if (bound.h != 0) (void)ct_Map_String_JsonNode_release(&bound);" \
        "ct_String_release(&bound);" \
        "ct_Msg_release(&bound);" \
        "ct_Box_String_release(&bound);"
    do
        if has "$c" "$call"; then
            ok
        else
            bad "the arm tail is missing '$call'"
        fi
    done
    # a scalar payload binding is not an owner and must not grow a release
    if has "$c" "ct_JsonNode_release(&_ct_match" \
       || has "$c" "ct_Vec_JsonNode_release(&_ct_match"; then
        bad "the subject temporary is released by the binding site"
    else
        ok
    fi

    if "$CC" -Wall -Wextra -std=c99 "$c" -o "$tmp/prog.bin" >"$tmp/o" 2>&1; then
        ok
    else
        bad "the generated C warns or fails under -Wall -Wextra"
        dump "$tmp/o"
    fi
    if [ -x "$tmp/prog.bin" ] && "$tmp/prog.bin" >"$tmp/prog.out" 2>&1 \
       && cmp -s "$tmp/prog.out" "$root/test/ast/l56_match_payload/prog.expected.out"; then
        ok
    else
        bad "the ownership trace differs: $(cat "$tmp/prog.out" 2>/dev/null | tr '\n' ' ')"
    fi

    # A4: recursive Vec/Map payloads run clean under ASan + UBSan.
    if ! "$CC" $san -Wall -Wextra -std=c99 "$c" -o "$tmp/prog.san" >"$tmp/o" 2>&1; then
        bad "the sanitizer build of the fixture failed"
        dump "$tmp/o"
    else
        sanrun "$tmp/prog.san" "$tmp/prog.san.out" "$tmp/prog.san.err"
        st=$?
        if [ "$st" -ne 0 ]; then
            bad "the sanitized fixture exited $st"
            dump "$tmp/prog.san.err"
        elif grep -Eq 'AddressSanitizer|LeakSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
                "$tmp/prog.san.err"; then
            bad "a sanitizer report is present"
            grep -E 'AddressSanitizer|LeakSanitizer|UndefinedBehaviorSanitizer|runtime error:' \
                "$tmp/prog.san.err" | head -3 >&2
        else
            ok
        fi
    fi
fi

# ---- macOS leak check: the fixture frees every handle ----------------------
if [ -x "$tmp/prog.bin" ] && command -v leaks >/dev/null 2>&1; then
    if leaks --atExit -- "$tmp/prog.bin" >"$tmp/leaks.out" 2>/dev/null \
       && grep -q '0 leaks for 0 total leaked bytes' "$tmp/leaks.out"; then
        ok
    else
        bad "the leak check did not report 0 leaked bytes"
        grep 'leaks for' "$tmp/leaks.out" >&2 || true
    fi
fi

# ---- negative: a manual `release()` of the binding is not a double free ----
# The binding owns one reference; the explicit release drops that reference and
# clears the planner row, so the guarded arm-tail release is skipped. The
# subject still owns its own reference, so a second `match` sees the tree.
cat >"$tmp/manual.ct" <<'CT'
enum JsonNode {
    JStr(String text),
    JArr(Vec<JsonNode> items),
    JNull(),
}

JsonNode text(Str s)
{
    return JsonNode.JStr(s.to_string());
}

int main(void)
{
    Vec<JsonNode> v;
    v.push(text("a"));
    v.push(text("b"));
    JsonNode n = JsonNode.JArr(v);
    match (n) {
        JsonNode.JArr(items) => {
            printf("manual before=%d\n", items.len());
            items.release();
        }
        _ => { printf("manual bad\n"); }
    }
    match (n) {
        JsonNode.JArr(items) => { printf("manual after=%d\n", items.len()); }
        _ => { printf("manual after bad\n"); }
    }
    printf("manual live=%d\n", ct_str_live_count());
    return 0;
}
CT
if "$CT" "$tmp/manual.ct" -o "$tmp/manual.c" >"$tmp/o" 2>&1 \
   && "$CC" $san -Wall -Wextra -std=c99 "$tmp/manual.c" -o "$tmp/manual.san" >"$tmp/o" 2>&1; then
    sanrun "$tmp/manual.san" "$tmp/manual.out" "$tmp/manual.err"
    st=$?
    if [ "$st" -ne 0 ] || grep -Eq 'AddressSanitizer|runtime error:' "$tmp/manual.err"; then
        bad "a manual release of a binding aborted or freed the subject tree"
        head -4 "$tmp/manual.err" >&2
    elif ! cmp -s "$tmp/manual.out" - <<'OUT'
manual before=2
manual after=2
manual live=2
OUT
    then
        bad "the manual-release trace differs: $(cat "$tmp/manual.out" | tr '\n' ' ')"
    else
        ok
    fi
else
    bad "the manual-release fixture did not build"
    dump "$tmp/o"
fi

# ---- temporary subject: the arm copy is released, the temporary is not ----
# `match (make())` has no named owner; the binding still retains/releases its
# own copy and the arm runs clean (the subject temporary keeps its reference,
# so there is no dangling binding).
cat >"$tmp/temp.ct" <<'CT'
enum JsonNode {
    JStr(String text),
    JArr(Vec<JsonNode> items),
}

JsonNode text(Str s)
{
    return JsonNode.JStr(s.to_string());
}

JsonNode make_arr(void)
{
    Vec<JsonNode> v;
    v.push(text("t"));
    return JsonNode.JArr(v);
}

int main(void)
{
    match (make_arr()) {
        JsonNode.JArr(items) => { printf("temp len=%d\n", items.len()); }
        _ => { printf("temp bad\n"); }
    }
    printf("temp done\n");
    return 0;
}
CT
if "$CT" "$tmp/temp.ct" -o "$tmp/temp.c" >"$tmp/o" 2>&1 \
   && has "$tmp/temp.c" "ct_Vec_JsonNode_retain(&_ct_match" \
   && "$CC" $san -Wall -Wextra -std=c99 "$tmp/temp.c" -o "$tmp/temp.san" >"$tmp/o" 2>&1; then
    sanrun "$tmp/temp.san" "$tmp/temp.out" "$tmp/temp.err"
    st=$?
    if [ "$st" -ne 0 ] || grep -Eq 'AddressSanitizer|runtime error:' "$tmp/temp.err"; then
        bad "the temporary-subject match aborted or used a freed subject"
        head -4 "$tmp/temp.err" >&2
    elif ! cmp -s "$tmp/temp.out" - <<'OUT'
temp len=1
temp done
OUT
    then
        bad "the temporary-subject trace differs: $(cat "$tmp/temp.out" | tr '\n' ' ')"
    else
        ok
    fi
else
    bad "the temporary-subject fixture did not build or is not a retained copy"
    dump "$tmp/o"
fi

echo "l56: $pass passed, $fail failed"
[ "$fail" -eq 0 ] && echo "OK l56"
exit $([ "$fail" -eq 0 ] && echo 0 || echo 1)
