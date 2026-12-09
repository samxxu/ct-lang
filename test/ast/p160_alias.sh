#!/usr/bin/env bash
# v1-PH-6 S1 probe: `import ... as` 的两条 import 路径。
#
# LANG-59 的 B1：`skip_import` 在 `as` 分支把 rel 截成“去掉最后一段”，只支持
# “父路径是 unit、最后一段是符号”一种布局（`app::model::Point`）。另一种布局
# “整条路径是 unit”（`std::io::Stdout`，`Stdout` 既是 unit 文件名又是 trait 名）
# 被截成 `std/io`，依赖解析报 `cannot resolve import 'std/io'`。
#
# S1 把扫描期的 rel 改成整条路径，模块层先整条、后父路径探测；两条都命中报歧义。
# 本探针在基线上红：夹具 1 的 build 直接失败并出现被截断的 import 路径。
#
# Usage: bash test/ast/p160_alias.sh <ct-ast>
set -u
CT=${1:?usage: p160_alias.sh <ct-ast>}
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/p160alias.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL p160alias: $1${2:+: $2}" >&2; }

# ---------------------------------------------------------------- fixtures --
# A `std/io/Stdout.m.ct` unit: the last path segment is the unit file name and
# the trait name at once, which is the layout the old truncation broke.
make_std() {
    mkdir -p "$1/std/io"
    cat >"$1/std/io/Stdout.m.ct" <<'CT'
#include <stdio.h>

namespace std::io;

pub trait Stdout {
    int puts(char *s);
    int printf(char *fmt, ...);
}

map trait Stdout for namespace std::io {
    puts(s)          -> puts(s);
    printf(fmt, ...) -> printf(fmt, ...);
}
CT
}
# A `app/model.h.ct` unit: the parent path is the unit and `Point` is a symbol.
make_app() {
    mkdir -p "$1/app"
    cat >"$1/app/model.h.ct" <<'CT'
namespace app;

pub struct Point {
    int x;
    int y;
};

pub int scaled(int v);

int scaled(int v)
{
    return v * 3;
}
CT
}

# 1. both layouts resolve in one unit, and the two documented call shapes work.
p="$tmp/ok"
mkdir -p "$p"
make_std "$p"
make_app "$p"
cat >"$p/main.ct" <<'CT'
import std::io::Stdout as out;
import app::model::Point as P;

int main(void)
{
    struct P p;
    p.x = 1;
    p.y = 2;
    std::io::Stdout.puts("hi");
    printf("%d %d\n", p.x + p.y, app::scaled(4));
    return 0;
}
CT
if ( cd "$p" && "$CT" build -o "$tmp/ok.bin" main.ct ) >"$tmp/ok.log" 2>&1; then
    ok "S1: both import layouts resolve (parent-unit + whole-path-unit)"
    if "$tmp/ok.bin" >"$tmp/ok.out" 2>&1 && [ "$(cat "$tmp/ok.out")" = "hi
3 12" ]; then
        ok "S1: the program runs and the by-name alias still names the struct"
    else
        bad "S1 run" "$(head -3 "$tmp/ok.out" | tr '\n' ' ')"
    fi
else
    bad "S1 build" "$(head -3 "$tmp/ok.log" | tr '\n' ' ')"
fi
if grep -q "cannot resolve import 'std/io'" "$tmp/ok.log" 2>/dev/null; then
    bad "S1: the truncated 'std/io' path is still reported"
else
    ok "S1: no truncated 'std/io' import path in the diagnostic"
fi

# 2. a missing whole-path unit names the path as written, never the truncation.
p="$tmp/missing"
mkdir -p "$p"
make_app "$p"
cat >"$p/main.ct" <<'CT'
import std::io::Nope as n;

int main(void) { return 0; }
CT
if ( cd "$p" && "$CT" build --emit-c -o "$tmp/missing.out" main.ct ) >"$tmp/missing.log" 2>&1; then
    bad "S1 missing unit" "expected a non-zero exit"
elif grep -qF "cannot resolve import 'std/io/Nope'" "$tmp/missing.log" \
     && ! grep -qF "cannot resolve import 'std/io'" "$tmp/missing.log"; then
    ok "S1: a missing unit keeps the full import path in the fixed diagnostic"
else
    bad "S1 missing unit diagnostic" "$(head -2 "$tmp/missing.log" | tr '\n' ' ')"
fi

# 3. both layouts on disk is an ambiguity, not a silent pick.
p="$tmp/ambig"
mkdir -p "$p"
make_std "$p"
cat >"$p/std/io.h.ct" <<'CT'
namespace std::io;

pub struct Io {
    int fd;
};
CT
printf 'import std::io::Stdout as out;\n\nint main(void) { return 0; }\n' >"$p/main.ct"
if ( cd "$p" && "$CT" build --emit-c -o "$tmp/ambig.out" main.ct ) >"$tmp/ambig.log" 2>&1; then
    bad "S1 ambiguity" "expected a non-zero exit"
elif grep -q "is ambiguous: both" "$tmp/ambig.log"; then
    ok "S1: a unit and a whole-path unit with one name are an ambiguity"
else
    bad "S1 ambiguity diagnostic" "$(head -2 "$tmp/ambig.log" | tr '\n' ' ')"
fi

# 4. an alias target that is a function gets a fixed diagnostic of its own.
p="$tmp/fn"
mkdir -p "$p"
make_app "$p"
printf 'import app::model::scaled as f;\n\nint main(void) { return 0; }\n' >"$p/main.ct"
if ( cd "$p" && "$CT" build --emit-c -o "$tmp/fn.out" main.ct ) >"$tmp/fn.log" 2>&1; then
    bad "S1 function target" "expected a non-zero exit"
elif grep -q "is a function, not a type or static trait" "$tmp/fn.log"; then
    ok "S1: a function target gets its own fixed diagnostic"
else
    bad "S1 function target diagnostic" "$(head -2 "$tmp/fn.log" | tr '\n' ' ')"
fi

# 5. the existing plain unit import and the qualified spelling do not regress.
p="$tmp/unit"
mkdir -p "$p"
make_app "$p"
cat >"$p/main.ct" <<'CT'
import app::model;

int main(void)
{
    struct Point p;
    p.x = 5;
    return app::scaled(p.x) - 15;
}
CT
if ( cd "$p" && "$CT" build -o "$tmp/unit.bin" main.ct ) >"$tmp/unit.log" 2>&1 \
   && "$tmp/unit.bin"; then
    ok "S1: a plain unit import and the qualified call are unchanged"
else
    bad "S1 unit import" "$(head -3 "$tmp/unit.log" | tr '\n' ' ')"
fi

# ------------------------------------------------- S2: alias target identity --
# The alias row keeps the target's source full name and kind, so `out.puts`
# expands to the static trait call the qualified spelling builds. The emitted C
# is the map recipe itself: no iface, no vtable, no wrapper.
p="$tmp/call"
mkdir -p "$p"
make_std "$p"
cat >"$p/main.ct" <<'CT'
import std::io::Stdout as out;

int main(void)
{
    out.puts("hi");
    out.printf("%d\n", 7);
    return 0;
}
CT
rm -rf "$p/out"
mkdir -p "$p/out"
if ( cd "$p" && "$CT" build --emit-c -o out main.ct ) >"$tmp/call.log" 2>&1; then
    ok "S2: a static-trait alias call expands to the trait's namespace host"
    if grep -q 'puts(("hi"))' "$p/out/main.c" \
       && ! grep -q "iface\|vtable\|_vtbl" "$p/out/main.c"; then
        ok "S2: the emitted C is the map recipe (no iface / vtable)"
    else
        bad "S2 emitted shape" "$(grep -n "hi" "$p/out/main.c" | head -2 | tr '\n' ' ')"
    fi
else
    bad "S2 build" "$(head -3 "$tmp/call.log" | tr '\n' ' ')"
fi
if ( cd "$p" && "$CT" build -o "$tmp/call.bin" main.ct ) >"$tmp/call2.log" 2>&1 \
   && [ "$("$tmp/call.bin")" = "hi
7" ]; then
    ok "S2: the alias call runs"
else
    bad "S2 run" "$(head -3 "$tmp/call2.log" | tr '\n' ' ')"
fi

# A type alias is not a static trait: `P.puts(...)` stays a rejected type
# position and is not hijacked by the S2 alias-call path.
p="$tmp/typecall"
mkdir -p "$p"
make_app "$p"
printf 'import app::model::Point as P;\n\nint main(void) { P.puts("x"); return 0; }\n' >"$p/main.ct"
if ( cd "$p" && "$CT" build --emit-c -o "$tmp/typecall.out" main.ct ) >"$tmp/typecall.log" 2>&1; then
    bad "S2 type alias call" "expected a non-zero exit"
elif grep -q "static trait" "$tmp/typecall.log"; then
    bad "S2 type alias call" "a type alias was hijacked into the static-trait path"
else
    ok "S2: a type alias stays out of the static-trait alias path"
fi

# A method the static trait does not bind is its own fixed diagnostic.
p="$tmp/nomethod"
mkdir -p "$p"
make_std "$p"
printf 'import std::io::Stdout as out;\n\nint main(void) { out.nope("x"); return 0; }\n' >"$p/main.ct"
if ( cd "$p" && "$CT" build --emit-c -o "$tmp/nomethod.out" main.ct ) >"$tmp/nomethod.log" 2>&1; then
    bad "S2 unknown method" "expected a non-zero exit"
elif grep -q "has no method 'nope'" "$tmp/nomethod.log"; then
    ok "S2: an unbound method is a fixed diagnostic"
else
    bad "S2 unknown method diagnostic" "$(head -2 "$tmp/nomethod.log" | tr '\n' ' ')"
fi

# A static trait with no namespace host (the CharStr type class) cannot be
# called through an alias: it needs a concrete receiver.
p="$tmp/nohost"
mkdir -p "$p"
cat >"$p/main.ct" <<'CT'
import core::CharStr as cs;

int main(void) { cs.puts("x"); return 0; }
CT
if ( cd "$p" && CT_CORE_DIR="$root/lib/core" "$CT" build --emit-c -o "$tmp/nohost.out" main.ct ) >"$tmp/nohost.log" 2>&1; then
    bad "S2 no-host call" "expected a non-zero exit"
elif grep -q "a static trait alias has no host to call" "$tmp/nohost.log"; then
    ok "S2: a static trait with no namespace host is refused through an alias"
else
    bad "S2 no-host diagnostic" "$(head -2 "$tmp/nohost.log" | tr '\n' ' ')"
fi

echo "p160alias: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
