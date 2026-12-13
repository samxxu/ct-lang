#!/usr/bin/env bash
# S5.5-04: the four `#c-name` negatives turn the naming gate red.
#   1 bad identifier, 2 duplicate directive, 3 orphan type, 4 TSV mismatch.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/s55neg.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT INT TERM
pass=0; fail=0
ok(){ pass=$((pass+1)); }
bad(){ fail=$((fail+1)); echo "FAIL s55neg: $1" >&2; }

spec() { # $1 = case dir
    mkdir -p "$1/selfhost/ct-ast/x"
    printf 'type\tkind_before\tkind_after\tfile\ttarget\tc_name\taction\towner\tfields\tglobals\tstatic_methods\tinstance_methods\tget_storage\tdelete\tcallsites\tacceptance\treview_note\tnaming\tpattern\tddr\tddr_signed\n' > "$1/spec.tsv"
    printf 'Foo\trow\trow\tselfhost/ct-ast/x/a.ct\tFoo\tct_Foo\tkeep-row\tFoo\tint x\t-\t-\t-\tnone\tnone\t0\tn/a\tn/a\tok\t-\t-\t-\n' >> "$1/spec.tsv"
}
metric() { # $1 root  $2 metric
    python3 "$root/tools/check-naming.py" --root "$1" --spec "$1/spec.tsv" --report --json 2>/dev/null \
        | python3 -c "import sys,json; print(json.load(sys.stdin)['metrics'].get('$2',0))"
}
case_run() { # name source metric
    d="$tmp/$1"; mkdir -p "$d"; spec "$d"
    printf '%b' "$2" > "$d/selfhost/ct-ast/x/a.ct"
    n=$(metric "$d" "$3")
    [ "$n" = "1" ] && ok || bad "$1: $3=$n (want 1)"
}

case_run bad      '#c-name 9bad\nstruct Foo {\n    int x;\n}\n' directive_bad
case_run duplicate '#c-name ct_Foo\nstruct Foo {\n    int x;\n}\n#c-name ct_Foo\nstruct Foo {\n    int y;\n}\n' directive_duplicate
case_run orphan   '#c-name ct_X\nstruct NotInSpec {\n    int x;\n}\n' directive_orphan
case_run mismatch '#c-name ct_bar\nstruct Foo {\n    int x;\n}\n' directive_mismatch

# positive control: a matching directive leaves all four counters zero
d="$tmp/good"; mkdir -p "$d"; spec "$d"
printf '#c-name ct_Foo\nstruct Foo {\n    int x;\n}\n' > "$d/selfhost/ct-ast/x/a.ct"
n=$(python3 "$root/tools/check-naming.py" --root "$d" --spec "$d/spec.tsv" --report --json 2>/dev/null | python3 -c "import sys,json; m=json.load(sys.stdin)['metrics']; print(sum(m.get(k,0) for k in ('directive_bad','directive_duplicate','directive_orphan','directive_mismatch')))")
[ "$n" = "0" ] && ok || bad "positive: counters sum $n (want 0)"

echo "s55cname-negatives: $pass passed, $fail failed"
[ "$fail" = 0 ]
