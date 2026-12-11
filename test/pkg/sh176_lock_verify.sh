#!/bin/sh
# SH-176: the default build must verify ct.lock, and a `dir` row is a
# deliberate choice rather than a silent bypass.
#
# The shipped contract before this probe:
#
#   - a default `ct build` only checked that the store directory existed; a
#     tampered store still compiled without `--locked`;
#   - `--locked` checked only `git` rows, so a tampered local `dir` row (the
#     dev override) still compiled;
#   - `ct verify` hashed the store copy for every row, so a tampered local
#     `dir` tree passed while the build compiled that very tree.
#
# The probe pins the three consumers against those swap paths and asks for an
# explicit opt-in when a default build is meant to use a live local tree:
#
#   - default build: a tampered store is red (`does not match ct.lock`);
#   - `--locked`: a tampered `dir` row is red, an intact one is green;
#   - default build + `dir` row: red unless `--allow-dev-override` is given
#     (the flag keeps the live tree usable and prints the dev-override note);
#   - `ct verify`: hashes the tree the build actually adds as `-I`, so a
#     tampered dir is red and a missing dir is red;
#   - legal store-backed and pinned-dir builds stay green.
#
# Usage: CT_AST=<ct-ast> sh test/pkg/sh176_lock_verify.sh [<ct-ast>]
# Exit: 0 every assertion passed, 1 at least one failed.
set -u

ctast=${CT_AST:-${1:-}}
[ -n "$ctast" ] || { echo "usage: CT_AST=<ct-ast> sh test/pkg/sh176_lock_verify.sh" >&2; exit 1; }
case "$ctast" in
    /*) ;;
    *) ctast=$(cd -- "$(dirname -- "$ctast")" && pwd)/$(basename -- "$ctast") ;;
esac
[ -x "$ctast" ] || { echo "sh176: not executable: $ctast" >&2; exit 1; }

work=$(mktemp -d "${TMPDIR:-/tmp}/sh176.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }

# mkpkg <dir> <name>: a package with ns-root = src and one compilable unit.
mkpkg() {
    d=$1
    n=$2
    mkdir -p "$d/src" || return 1
    printf 'name = %s\npublisher = acme\nversion = 0.1.0\nns-root = src\n' "$n" >"$d/ct.pkg"
    printf 'pub int twice(int x);\nint twice(int x) { return 2 * x; }\n' >"$d/src/$n.h.ct"
    return 0
}

# tamper/restore <file>: a change that still compiles but has a different
# answer. The replacement also changes the file size, so the compiler's
# (mtime, size) build cache cannot serve the previous emission when the two
# writes land in the same second.
tamper() {
    file=$1
    sed 's/return 2 \* x/return (3) * x/' "$file" >"$file.tmp" && mv "$file.tmp" "$file"
}
restore() {
    file=$1
    sed 's/return (3) \* x/return 2 * x/' "$file" >"$file.tmp" && mv "$file.tmp" "$file"
}

# --- fixtures --------------------------------------------------------------
mkdir -p "$work/repo" "$work/digest/proj" "$work/digest/home" \
         "$work/gproj" "$work/ghome" "$work/devpkg" "$work/dproj" "$work/dhome" || exit 1
mkpkg "$work/repo" victim || exit 1
( cd "$work/repo" && git init -q && git add -A \
    && git -c user.email=sh176@test -c user.name=sh176 commit -qm one \
    && git tag v0.1.0 ) || { echo "sh176: cannot create the fixture repo" >&2; exit 1; }

# The lock digest is the tree digest `ct get` writes for the same tree.
printf 'name = demo\nversion = 0.1.0\n' >"$work/digest/proj/ct.pkg"
( cd "$work/digest/proj" && HOME="$work/digest/home" CT_HOME="$work/digest/home" \
    "$ctast" get "$work/repo" >/dev/null 2>&1 ) \
    || { echo "sh176: cannot digest the fixture tree" >&2; exit 1; }
dig=$(awk 'NR>1 { print $NF; exit }' "$work/digest/proj/ct.lock" 2>/dev/null)
case "$dig" in
    sha256v2:*) ;;
    *) echo "sh176: unexpected fixture digest '$dig'" >&2; exit 1 ;;
esac
printf 'victim 0.1.0 acme file://%s v0.1.0 %s\n' "$work/repo" "$dig" >"$work/index"

printf 'name = demo\nversion = 0.1.0\n' >"$work/gproj/ct.pkg"
printf 'import victim;\nint main(void) { printf("%%d\\n", twice(21)); return 0; }\n' \
    >"$work/gproj/main.ct"
( cd "$work/gproj" && HOME="$work/ghome" CT_HOME="$work/ghome" \
    "$ctast" get --index "$work/index" acme/victim >"$work/gget.out" 2>"$work/gget.err" ) \
    || { echo "sh176: cannot install the store fixture: $(cat "$work/gget.err")" >&2; exit 1; }
gstore="$work/ghome/pkg/acme/victim/0.1.0"
gunit="$gstore/src/victim.h.ct"
if [ "$(awk 'NR>1 { print $3; exit }' "$work/gproj/ct.lock")" != "git" ]; then
    echo "sh176: the store fixture is not a git row" >&2
    exit 1
fi

mkpkg "$work/devpkg" localdev || exit 1
printf 'name = demo\nversion = 0.1.0\ndep = ../devpkg@^0.1.0\n' >"$work/dproj/ct.pkg"
printf 'import localdev;\nint main(void) { printf("%%d\\n", twice(5)); return 0; }\n' \
    >"$work/dproj/main.ct"
( cd "$work/dproj" && HOME="$work/dhome" CT_HOME="$work/dhome" \
    "$ctast" get ../devpkg >"$work/dget.out" 2>"$work/dget.err" ) \
    || { echo "sh176: cannot install the dir fixture: $(cat "$work/dget.err")" >&2; exit 1; }
dunit="$work/devpkg/src/localdev.h.ct"
if [ "$(awk 'NR>1 { print $3; exit }' "$work/dproj/ct.lock")" != "dir" ]; then
    echo "sh176: the dev fixture is not a dir row" >&2
    exit 1
fi

run_g() {   # run_g <out> <err> <args...>: in the store-backed project
    out=$1; err=$2; shift 2
    ( cd "$work/gproj" && HOME="$work/ghome" CT_HOME="$work/ghome" \
        "$ctast" "$@" ) >"$out" 2>"$err"
}
run_d() {   # run_d <out> <err> <args...>: in the dev-override project
    out=$1; err=$2; shift 2
    ( cd "$work/dproj" && HOME="$work/dhome" CT_HOME="$work/dhome" \
        "$ctast" "$@" ) >"$out" 2>"$err"
}

echo "== SH-176: the default build verifies the store digest =="
if run_g "$work/g.ok.out" "$work/g.ok.err" build main.ct -o "$work/g.ok" \
   && [ "$("$work/g.ok")" = "42" ]; then
    ok "an intact store builds by default (legal build unchanged)"
else
    bad "store control" "$(cat "$work/g.ok.out" "$work/g.ok.err")"
fi
tamper "$gunit"
if run_g "$work/g.t.out" "$work/g.t.err" build main.ct -o "$work/g.t"; then
    bad "store tamper" "a tampered store passed the default build"
elif grep -Fq "does not match ct.lock" "$work/g.t.err"; then
    ok "a tampered store is red without --locked"
else
    bad "store tamper" "wrong diagnostic: $(cat "$work/g.t.err")"
fi
if run_g "$work/g.v.out" "$work/g.v.err" verify; then
    bad "store verify" "a tampered store passed verify"
elif grep -Fq "does not match ct.lock" "$work/g.v.err"; then
    ok "verify still rejects a tampered store"
else
    bad "store verify" "wrong diagnostic: $(cat "$work/g.v.err")"
fi
restore "$gunit"
if run_g "$work/g.back.out" "$work/g.back.err" build main.ct -o "$work/g.back" \
   && [ "$("$work/g.back")" = "42" ]; then
    ok "the restored store builds again"
else
    bad "store restore" "$(cat "$work/g.back.out" "$work/g.back.err")"
fi

echo "== SH-176: --locked verifies the actual dir row =="
if run_d "$work/d.lok.out" "$work/d.lok.err" build main.ct -o "$work/d.lok" --locked \
   && [ "$("$work/d.lok")" = "10" ]; then
    ok "--locked accepts an intact dir row"
else
    bad "--locked control" "$(cat "$work/d.lok.out" "$work/d.lok.err")"
fi
tamper "$dunit"
if run_d "$work/d.lockt.out" "$work/d.lockt.err" build main.ct -o "$work/d.lockt" --locked; then
    bad "--locked dir tamper" "a tampered dir row passed --locked"
elif grep -Fq "does not match ct.lock" "$work/d.lockt.err"; then
    ok "--locked rejects a tampered dir row"
else
    bad "--locked dir tamper" "wrong diagnostic: $(cat "$work/d.lockt.err")"
fi
restore "$dunit"

echo "== SH-176: a live dir override is explicit opt-in =="
if run_d "$work/d.no.out" "$work/d.no.err" build main.ct -o "$work/d.no"; then
    bad "dir opt-in" "a dir row built without --allow-dev-override"
elif grep -Fq -- "--allow-dev-override" "$work/d.no.err"; then
    ok "a dir row needs --allow-dev-override on the default build"
else
    bad "dir opt-in" "wrong diagnostic: $(cat "$work/d.no.err")"
fi
if run_d "$work/d.yes.out" "$work/d.yes.err" build main.ct -o "$work/d.yes" \
        --allow-dev-override \
   && [ "$("$work/d.yes")" = "10" ] \
   && grep -Fq "resolves to the local directory (dev override)" "$work/d.yes.err"; then
    ok "--allow-dev-override builds the live tree and keeps the note"
else
    bad "dir opt-in build" "$(cat "$work/d.yes.out" "$work/d.yes.err")"
fi
tamper "$dunit"
if run_d "$work/d.live.out" "$work/d.live.err" build main.ct -o "$work/d.live" \
        --allow-dev-override \
   && [ "$("$work/d.live")" = "15" ]; then
    ok "the opt-in still builds an edited local tree (no re-pin needed)"
else
    bad "dir live edit" "$(cat "$work/d.live.out" "$work/d.live.err")"
fi
restore "$dunit"
if run_d "$work/d.both.out" "$work/d.both.err" build main.ct -o "$work/d.both" \
        --locked --allow-dev-override; then
    bad "flag conflict" "--locked accepted --allow-dev-override"
elif grep -Fq -- "--allow-dev-override cannot be combined with --locked" "$work/d.both.err"; then
    ok "--locked refuses the live-override opt-in"
else
    bad "flag conflict" "wrong diagnostic: $(cat "$work/d.both.err")"
fi
# `ct install` promises a build command that can actually run; with a dir row
# it must carry the same explicit opt-in.
if run_d "$work/d.inst.out" "$work/d.inst.err" install \
   && grep -Fq -- "--allow-dev-override" "$work/d.inst.out"; then
    ok "ct install's build hint carries --allow-dev-override for a dir row"
else
    bad "install hint" "$(cat "$work/d.inst.out" "$work/d.inst.err")"
fi

echo "== SH-176: ct verify hashes the path the build uses =="
if run_d "$work/d.v.ok.out" "$work/d.v.ok.err" verify; then
    ok "verify accepts an intact dir row"
else
    bad "dir verify control" "$(cat "$work/d.v.ok.out" "$work/d.v.ok.err")"
fi
tamper "$dunit"
if run_d "$work/d.v.t.out" "$work/d.v.t.err" verify; then
    bad "dir verify tamper" "verify passed a tampered dir row"
elif grep -Fq "does not match ct.lock" "$work/d.v.t.err"; then
    ok "verify rejects a tampered dir tree (the one the build uses)"
else
    bad "dir verify tamper" "wrong diagnostic: $(cat "$work/d.v.t.err")"
fi
restore "$dunit"
mv "$work/devpkg" "$work/devpkg.away"
if run_d "$work/d.v.m.out" "$work/d.v.m.err" verify; then
    bad "dir verify missing" "verify passed a missing dir row"
elif grep -Fq "is not a directory" "$work/d.v.m.err"; then
    ok "verify rejects a missing dir tree"
else
    bad "dir verify missing" "wrong diagnostic: $(cat "$work/d.v.m.err")"
fi
mv "$work/devpkg.away" "$work/devpkg"
if run_d "$work/d.strict.out" "$work/d.strict.err" verify --strict; then
    bad "dir strict" "a dir row passed --strict"
elif grep -Fq "dev override (dir row)" "$work/d.strict.err"; then
    ok "--strict still refuses any dir row"
else
    bad "dir strict" "wrong diagnostic: $(cat "$work/d.strict.err")"
fi
if run_d "$work/d.v.end.out" "$work/d.v.end.err" verify \
   && run_d "$work/d.lok.end.out" "$work/d.lok.end.err" build main.ct -o "$work/d.end" --locked \
   && [ "$("$work/d.end")" = "10" ]; then
    ok "legal dir verification and build stay green"
else
    bad "dir end control" "$(cat "$work/d.v.end.err" "$work/d.lok.end.err")"
fi

printf 'sh176: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
