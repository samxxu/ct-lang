#!/bin/sh
# test/ref1/run.sh - REF-1 task acceptance harness (W1 P0).
#
# One section per roadmap task. Each section is a red-first fixture (T-7): the
# `test(ref1): R<n>-<k> 红` commit adds it while the tree still fails it, and the
# implementation commit that follows turns it green. Run the whole set with no
# argument, or one task at a time:
#
#   sh test/ref1/run.sh            # every section
#   sh test/ref1/run.sh R1-5       # one section
#
# Exit: 0 all requested sections pass, 1 any check fails.
set -u

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
mkdir -p .temp || exit 1

task="${1:-all}"
fail=0
pass=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s%s\n' "$1" "${2:+: $2}"; }

# run <label> <command...>: pass when the command exits 0.
run() {
    label="$1"
    shift
    if "$@" >.temp/ref1.out 2>.temp/ref1.err; then
        ok "$label"
    else
        bad "$label" "$(head -3 .temp/ref1.out .temp/ref1.err 2>/dev/null | tr '\n' ' ')"
    fi
}

# expect_red <label> <command...>: pass when the command exits non-zero.
expect_red() {
    label="$1"
    shift
    if "$@" >.temp/ref1.out 2>.temp/ref1.err; then
        bad "$label" "expected a non-zero exit, got green"
    else
        ok "$label"
    fi
}

section_r15() {
    echo "== R1-5 gate scripts (direct_read / fn_size / unit-name-lint) =="
    # The three scripts exist and their selftests cover the J-1 negative cases.
    run "direct_read_check selftest" python3 tools/direct_read_check.py --selftest
    run "unit-name-lint selftest" sh selfhost/unit-name-lint.sh --selftest
    run "fn_size selftest" python3 tools/fn_size.py --selftest
    run "module_check selftest" python3 tools/module_check.py --selftest

    # D-050: types.tsv is the real type inventory, checked against the tree's
    # declarations, module.toml and the no-empty-shell rule. It is not pinned
    # to a total: a real split may add rows (the old 108/284 counts were a
    # caliber mix-up, see D-048/D-050).
    run "types.tsv present" test -s selfhost/types.tsv
    run "types.tsv real list + no empty shell" \
        python3 tools/module_check.py --types

    # J-1 baseline: 8,746 lines at 2d444630f; the ratchet may only go down.
    run "direct_read baseline (max 8746)" \
        python3 tools/direct_read_check.py --check --max 8746
    run "direct_read json" python3 tools/direct_read_check.py --json

    # The legacy tracked-function table must stay green.
    run "fn_size tracked table" python3 tools/fn_size.py --check

    # W1 function ceiling is 600 (D-040 / J-1; not 250). The three functions
    # above it are pre-existing debt owned by W5, pinned in the baseline file;
    # a new >600 function is still red.
    run "fn_size all <=600 (baseline-pinned)" \
        python3 tools/fn_size.py --all --max 600 --baseline tools/ref1-fn-baseline.tsv
    run "fn_size new prefixes <=200" \
        python3 tools/fn_size.py --prefix ref1_,prog_ --max 200

    # Recursive unit naming: the existing multi-type units are pinned debt
    # (W3/W5 split them); the recursion itself must run and a new violation at
    # a pinned path must exceed its recorded count. The expected unit count is
    # derived from the tree, so a non-recursive scanner cannot fake the line.
    n_units=$(find selfhost/ct-ast lib/core lib/core/utf16 -name '*.h.ct' | wc -l | tr -d ' ')
    if out=$(sh selfhost/unit-name-lint.sh --recursive \
            --baseline tools/ref1-unit-name-baseline.tsv \
            selfhost/ct-ast lib/core lib/core/utf16 2>&1) \
        && printf '%s\n' "$out" | grep -q "unit-name lint: $n_units units"; then
        ok "unit-name-lint recursive ($n_units units, baseline-pinned)"
    else
        bad "unit-name-lint recursive ($n_units units, baseline-pinned)" \
            "$(printf '%s' "$out" | head -2 | tr '\n' ' ')"
    fi
}

section_r11() {
    echo "== R1-1 Module split: every type <=40 fields =="
    # The structural fixture pins what "split" means: the five types exist,
    # each is <=40 fields, and the original 56 leaf fields are all preserved.
    run "Module split preserves every field" python3 test/ref1/check_split.py
    # `Module` is 56 fields at the baseline. The split moves them into
    # Program/UnitTable/RunOptions; each resulting type is capped at 40.
    run "Module <=40 fields after split" \
        python3 tools/module_check.py --limits --fields 40 --type Module
    run "Program/UnitTable/RunOptions <=40 fields" \
        python3 tools/module_check.py --limits --fields 40 \
        --type Program --type UnitTable --type ImportTable --type RunOptions \
        --type MapTable --type MapBind --type Call
    # W1 also caps methods (roadmap 2.2: W1 <=50). The ratchet below pins
    # pre-existing debt, so Module needs its own un-pinned assertion: the
    # baseline row must not excuse 58 > 50.
    run "Module <=50 methods after split" \
        python3 tools/module_check.py --limits --methods 50 --type Module
    # No type touched by this wave may grow past the W1 ceiling.
    run "W1 type ratchet (baseline-pinned)" \
        python3 tools/module_check.py --limits --fields 40 --methods 50 \
        --baseline tools/ref1-type-baseline.tsv
}

section_r12() {
    echo "== R1-2 program/ extraction =="
    for f in Unit MapTable; do
        if [ -f "selfhost/ct-ast/program/$f.h.ct" ]; then
            ok "program/$f.h.ct exists"
        else
            bad "program/$f.h.ct exists" "missing"
        fi
    done
    if [ -d selfhost/ct-ast/frontend/module ]; then
        bad "frontend/module program units moved out" \
            "selfhost/ct-ast/frontend/module still holds the program model"
    else
        ok "frontend/module program units moved out"
    fi
    # Every program unit declares the new namespace.
    for f in selfhost/ct-ast/program/*.h.ct; do
        [ -f "$f" ] || continue
        if grep -q '^namespace program;' "$f"; then
            ok "$(basename "$f") namespace program"
        else
            bad "$(basename "$f") namespace program" "wrong namespace"
        fi
    done
    # No unit still imports the old `frontend::module` data path (the program
    # model moved to `program/` in R1-2; a `program::` import is the new path).
    if grep -rEq '^import frontend::module::(Unit|MapTable|MapBind|Call|ModuleBoundary)' \
            selfhost/ct-ast --include='*.ct'; then
        bad "no old program imports" "$(grep -rEl '^import frontend::module::(Unit|MapTable)' \
            selfhost/ct-ast --include='*.ct' | head -3 | tr '\n' ' ')"
    else
        ok "no old program imports"
    fi
    # No unit still declares the old namespace.
    if grep -rq '^namespace frontend::module;' selfhost/ct-ast --include='*.ct'; then
        bad "no program namespace" "the old namespace is still declared"
    else
        ok "no program namespace"
    fi
    # The map family travels with MapTable: MapBind and Call stay exported.
    if grep -q 'pub struct MapBind' selfhost/ct-ast/program/MapTable.type.ct \
       && grep -q 'pub struct Call' selfhost/ct-ast/program/MapTable.type.ct; then
        ok "program/MapTable carries MapBind and Call"
    else
        bad "program/MapTable carries MapBind and Call" "missing"
    fi
}

section_r24() {
    echo "== R2-4 ast: NodeRef + nodes[] entry =="
    if [ -f selfhost/ct-ast/ast/NodeRef.type.ct ]; then
        ok "ast/NodeRef.type.ct exists"
    else
        bad "ast/NodeRef.type.ct exists" "missing"
    fi
    if grep -q 'pub struct NodeRef {' selfhost/ct-ast/ast/NodeRef.type.ct 2>/dev/null; then
        ok "NodeRef is a value type"
    else
        bad "NodeRef is a value type" "declaration missing"
    fi
    if grep -q 'pub struct Node \*node(int i)' selfhost/ct-ast/ast/Arena.type.ct \
       && ! grep -q 'arena_node' selfhost/ct-ast/ast/Arena.type.ct; then
        ok "Arena::node entry declared (no free arena_node)"
    else
        bad "Arena::node entry declared" "missing or stale free function"
    fi
    # The acceptance is the textual count: no consumer reads the pool array.
    n=$(grep -rE --include='*.ct' -- '->arena->nodes\[' selfhost/ct-ast | wc -l | tr -d ' ')
    if [ "$n" -eq 0 ]; then
        ok "0 direct nodes[] reads"
    else
        bad "0 direct nodes[] reads" "$n remain"
    fi
    run "types.tsv real list" python3 tools/module_check.py --types
    # Behavioural fixture: two nodes through arena_node + NodeRef.
    run "ast fixture (Arena::node + NodeRef)" sh test/ref1/w2_ast_run.sh
}

section_r25() {
    echo "== R2-5 leaves: Lexer/Arena opaque + J-5 =="
    # The declaration-site classifier: no `pub struct` on either leaf.
    if python3 tools/module_check.py --opaque --leaves Lexer,Arena >.temp/ref1.out 2>.temp/ref1.err; then
        ok "module_check --opaque Lexer,Arena"
    else
        bad "module_check --opaque Lexer,Arena" "$(head -3 .temp/ref1.err | tr '\n' ' ')"
    fi
    # The emitted public headers carry a tag, not the layout.
    run "emitted headers carry tags only" sh test/ref1/w2_opaque.sh
    # W2's new functions stay under the new-function cap (200), and the leaf
    # entries are all inside the wave's 500-line function ceiling.
    run "new lex/ast entries <=200 lines" \
        python3 tools/fn_size.py --prefix lex_,ts_,noderef_,get,make_node,nnode,truncate,node --max 200
    # The types added in this wave stay under W2's 30-field / 40-method cap.
    run "W2 new types <=30 fields / <=40 methods" \
        python3 tools/module_check.py --limits --fields 30 --methods 40 \
        --type Pos --type Span --type LineIndex --type SourceFile \
        --type NodeRef --type TokenStream
    run "types.tsv real list" python3 tools/module_check.py --types
}

section_r23() {
    echo "== R2-3 lex: TokenStream + lex-> entry =="
    if [ -f selfhost/ct-ast/lex/TokenStream.type.ct ]; then
        ok "lex/TokenStream.type.ct exists"
    else
        bad "lex/TokenStream.type.ct exists" "missing"
    fi
    if grep -q 'pub struct TokenStream {' selfhost/ct-ast/lex/TokenStream.type.ct 2>/dev/null; then
        ok "TokenStream is a session type"
    else
        bad "TokenStream is a session type" "declaration missing"
    fi
    # The acceptance is the J-1 direct-read metric (comments/strings blanked):
    # no consumer reads a Lexer field.
    n=$(python3 -c 'import sys; sys.path.insert(0, "tools"); import direct_read_check as d; print(d.count_tree(".")["self->lex->"]["lines"])')
    if [ "$n" -eq 0 ]; then
        ok "0 direct self->lex-> field reads"
    else
        bad "0 direct self->lex-> field reads" "$n remain"
    fi
    run "types.tsv real list" python3 tools/module_check.py --types
    # Behavioural fixture: initialise the cursor, then peek/next/expect/mark/
    # reset/span on a hand-computed token stream.
    run "lex fixture (TokenStream session)" sh test/ref1/w2_lex_run.sh
}

section_r22() {
    echo "== R2-2 source: Pos/Span/LineIndex/SourceFile + 198 positional pairs =="
    # One unit per type (the unit-name lint keeps one main type per unit).
    for f in Pos Span LineIndex SourceFile; do
        if [ -f "selfhost/ct-ast/source/$f.h.ct" ]; then
            ok "source/$f.h.ct exists"
        else
            bad "source/$f.h.ct exists" "missing"
        fi
    done
    # The acceptance is the textual count: no `(int line, int col)` signature
    # survives anywhere in the tree. Comments were reworded, so a raw count is
    # the honest gate (a code-view count would hide a comment-only leftover,
    # which is not the debt this task removes).
    n=$(grep -rE --include='*.ct' 'int +line, *int +col' selfhost/ct-ast | wc -l | tr -d ' ')
    if [ "$n" -eq 0 ]; then
        ok "0 bare (int line, int col) parameter pairs"
    else
        bad "0 bare (int line, int col) parameter pairs" "$n remain"
    fi
    # The four types are in the pinned inventory and the module declaration.
    run "types.tsv real list + no empty shell" \
        python3 tools/module_check.py --types
    run "recursive module declarations still green" \
        python3 tools/module_check.py --check --recursive \
        --baseline tools/ref1-module-baseline.tsv
    # Behavioural fixture: two instances of every value type, offset <-> line
    # and column in both directions, borrowed slice.
    run "source fixture (two instances, offsets)" sh test/ref1/w2_source_run.sh
}

section_r13() {
    echo "== R1-3 emit no longer imports frontend::module =="
    n=$(grep -rcE '^import frontend::module' selfhost/ct-ast/emit \
        --include='*.ct' 2>/dev/null | awk -F: '{s += $2} END {print s + 0}')
    if [ "$n" -eq 0 ]; then
        ok "emit -> frontend::module import count = 0"
    else
        bad "emit -> frontend::module import count = 0" "found $n"
    fi
    run "layering_check green" python3 tools/layering_check.py --check
    # The mechanical gate: no lower layer may import the build orchestration.
    run "reverse-dependency gate (emit !-> build)" \
        python3 tools/layering_check.py --reverse-deps
}

section_r14() {
    echo "== R1-4 module.toml + recursive module_check =="
    # 14 target-module declarations, spread over the directory slices that
    # exist in W1 (a module may own more than one directory until G1 renames).
    n_files=$(find selfhost/ct-ast -name module.toml | wc -l | tr -d ' ')
    n_mods=$(grep -h '^module = ' selfhost/ct-ast/module.toml \
        selfhost/ct-ast/*/module.toml selfhost/ct-ast/*/*/module.toml \
        2>/dev/null | sed -E 's/.*"([a-z]+)".*/\1/' | sort -u | wc -l | tr -d ' ')
    if [ "$n_files" -ge 14 ] && [ "$n_mods" -eq 14 ]; then
        ok "14 target modules declared ($n_files module.toml)"
    else
        bad "14 target modules declared" "$n_files files, $n_mods distinct modules"
    fi
    run "module_check --check --recursive (baseline-pinned)" \
        python3 tools/module_check.py --check --recursive \
        --baseline tools/ref1-module-baseline.tsv
}

section_r27() {
    echo "== R2-7 source: one-past position/span bounds =="
    # An offset equal to the text length is the one-past position, so a span
    # over [0,len) ends one past the last byte (never at the last byte).
    run "source one-past boundary (offset == len)" sh test/ref1/w2_source_run.sh
}

section_r28() {
    echo "== R2-8 lex: TokenStream snapshot + trunc boundaries =="
    # reset without a mark fails; only the latest mark is live; a toktrunc
    # token's span covers its full source spelling.
    run "lex snapshot/trunc boundaries" sh test/ref1/w2_lex_run.sh
}

section_r32() {
    echo "== R3-2 parser: field/method split + function caps =="
    # R3-2 caps `Parser` at the W3 20-field limit. The fixture pins the split
    # shape: two embedded phase records, all 43 baseline fields preserved.
    run "Parser split fixture (2 phase records)" \
        python3 test/ref1/check_parser_split.py
    run "Parser <=20 fields" \
        python3 tools/module_check.py --limits --fields 20 --type Parser
    # The method side: ParseDeclOps (8) + the two drop-body walkers leave
    # Parser for ct_ParseDecl; ParseOps drops to 24 protos.
    run "Parser method fixture (ParseDeclOps host)" \
        python3 test/ref1/check_parser_methods.py
    run "Parser <=25 methods" \
        python3 tools/module_check.py --limits --methods 25 --type Parser
    echo "-- parse_decl_node --"
    # W3 caps the function at 400 lines (roadmap §3 R3-2). The assertion also
    # requires the extraction helpers to exist -- a "split" that leaves one
    # 559-line body is the same debt, and the helpers themselves stay under the
    # same cap (the SH-127 rule).
    r32_out=$(python3 -c '
import json, subprocess, sys
p = subprocess.run(["python3", "tools/fn_size.py", "--all", "--max", "400",
                    "--json"], capture_output=True, text=True)
d = json.loads(p.stdout)
rows = d["items"]
main = [i for i in rows if i["name"] == "parse_decl_node"]
helpers = [i for i in rows if i["name"].startswith("pdn_")]
bad = []
if not main:
    bad.append("parse_decl_node not measured")
elif main[0]["lines"] > 400:
    bad.append("parse_decl_node is %d lines" % main[0]["lines"])
if not helpers:
    bad.append("no pdn_ helper extracted")
for h in helpers:
    if h["lines"] > 400:
        bad.append("%s is %d lines" % (h["name"], h["lines"]))
print("; ".join(bad))
sys.exit(1 if bad else 0)
' 2>&1)
    if [ $? -eq 0 ]; then
        ok "parse_decl_node <=400 and pdn_* helpers <=400"
    else
        bad "parse_decl_node <=400 and pdn_* helpers <=400" "$r32_out"
    fi
    echo "-- W3 >400 functions --"
    # One line per function split (each `test` commit adds the next one).
    run "parse_expr_stmt_node <=400 (pes_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_expr_stmt_node pes_
    run "parse_enum_def <=400 (ped_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_enum_def ped_
    run "parse_impl <=400 (pim_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_impl pim_
    run "parse_trait <=400 (ptr_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_trait ptr_
    run "parse_func <=400 (pfun_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_func pfun_
    run "parse_impl_inst <=400 (pii_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_impl_inst pii_
    run "pat_parse_atom <=400 (ppa_* helpers)" \
        python3 test/ref1/check_fn_cap.py pat_parse_atom ppa_
    run "parse_type <=400 (tp_* helpers)" \
        python3 test/ref1/check_fn_cap.py parse_type tp_
}

section_r31() {
    echo "== R3-1 Expr: 70 fields split into <=20-field family hosts =="
    # W3 caps every type at 20 fields (roadmap §3 R3-1). The fixture pins the
    # split shape: nine expression-family hosts, one `ct_ExprSlices` record and
    # all 70 baseline leaf fields preserved exactly once.
    run "Expr split fixture (9 hosts + slices)" \
        python3 test/ref1/check_expr_split.py
    run "Expr <=20 fields" \
        python3 tools/module_check.py --limits --fields 20 --type Expr
}

section_r31m() {
    echo "== R3-1m Expr methods: one host per expression family =="
    # W3 caps methods at 25 as well (roadmap §3 R3-1). The fixture grows one
    # family per slice: the trait leaves `Expr`, lands on its `ct_Expr*` host,
    # and every host stays <= 25 methods.
    run "Expr method fixture (families on hosts)" \
        python3 test/ref1/check_expr_methods.py
    run "Expr <=25 methods" \
        python3 tools/module_check.py --limits --methods 25 --type Expr
}

section_r33() {
    echo "== R3-3 Stmt: 59 declarators split into <=20-field statement hosts =="
    # W3 caps every type at 20 fields (roadmap §3 R3-3). The fixture pins the
    # split: six statement-family hosts, one `ct_StmtSlices` record, and all
    # 59 baseline declarators preserved exactly once (five lines carried more
    # than one field, which a line-count would hide).
    run "Stmt split fixture (6 hosts + slices)" \
        python3 test/ref1/check_stmt_split.py
    run "Stmt <=20 fields" \
        python3 tools/module_check.py --limits --fields 20 --type Stmt
}

section_r33m() {
    echo "== R3-3m Stmt methods: one host per statement family =="
    # The method side of W3 (<=25). The fixture grows one family per slice:
    # the trait leaves `Stmt`, lands on its `ct_Stmt*` host, each host <= 25.
    run "Stmt method fixture (families on hosts)" \
        python3 test/ref1/check_stmt_methods.py
    run "Stmt <=25 methods" \
        python3 tools/module_check.py --limits --methods 25 --type Stmt
}

section_r34() {
    echo "== R3-4 semantics: slice + mem_path entry =="
    # R3-4 (roadmap §3): the semantics slice exists, `Memory` lives in it and
    # its diagnostic-path surface is an entry, not a direct `->mem->path` read.
    run "semantics slice fixture" \
        python3 test/ref1/check_semantics_slice.py
    run "layering_check green (semantics boundary)" \
        python3 tools/layering_check.py --check
}

section_r41() {
    echo "== R4-1 Symbols: opaque, 60 fields split into <=15-field tables =="
    # W4 caps every type at 15 fields (roadmap §2.2) and R4-1 makes `Symbols`
    # opaque: `Scope` + one record per table (types/bare/alias/import/ADT/fn/
    # cname) + a parse context. The fixture pins the split, the field
    # preservation and the zero cross-unit field reads.
    run "Symbols split fixture (opaque + 9 tables)" \
        python3 test/ref1/check_symbols_split.py
    run "Symbols <=15 fields" \
        python3 tools/module_check.py --limits --fields 15 --type Symbols
    run "Symbols tables <=15 fields" \
        python3 tools/module_check.py --limits --fields 15 \
        --type Scope --type ParseCtx --type TypeTable --type BareTable \
        --type AliasTable --type ImportAliasTable --type AdtTable \
        --type FnRegistry --type CNameTable
    run "module_check --opaque Symbols" \
        python3 tools/module_check.py --opaque --leaves Symbols
}

section_r41b() {
    echo "== R4-1b Symbols methods: nine <=10-method record traits =="
    # W4 caps the method surface: `Symbols` <=10 methods, and the 87
    # `SymbolOps` methods split into nine traits on the nine records (each
    # <=10).  Each record carries an `owner` back-pointer, so a method reaches
    # another table through the owner.
    run "Symbols method fixture (9 traits, owner links, 87 methods)" \
        python3 test/ref1/check_symbols_methods.py
    run "Symbols <=10 methods" \
        python3 tools/module_check.py --limits --methods 10 --type Symbols
    run "record hosts <=10 methods" \
        python3 tools/module_check.py --limits --methods 10 \
        --type Scope --type ParseCtx --type TypeTable --type BareTable \
        --type AliasTable --type ImportAliasTable --type AdtTable \
        --type FnRegistry --type CNameTable
}

section_r42a() {
    echo "== R4-2a TModule: stats/files split (53 -> 42 fields) =="
    # W4 caps types at 15 fields; R4-2a is the first slice, so the `TModule`
    # cap here is the intermediate 40 (the final <=15 gate is R4-2b).
    run "TModule stats/files split fixture" \
        python3 test/ref1/check_tmodule_split.py --slice a
    run "TModule <=42 fields (R4-2a intermediate)" \
        python3 tools/module_check.py --limits --fields 42 --type TModule
    run "TirStats/TirFiles <=15 fields" \
        python3 tools/module_check.py --limits --fields 15 \
        --type TirStats --type TirFiles
}

section_r42b() {
    echo "== R4-2b TModule: thirteen pools into TirPools/TirBody/TirAdt =="
    # The final slice: `TModule` is a six-link composition and no unit reads
    # one of the 53 baseline fields directly any more.
    run "TModule split fixture (6 links, 53 fields preserved)" \
        python3 test/ref1/check_tmodule_split.py --slice b
    run "TModule <=15 fields" \
        python3 tools/module_check.py --limits --fields 15 --type TModule
    run "TirPools/TirBody/TirAdt <=15 fields" \
        python3 tools/module_check.py --limits --fields 15 \
        --type TirPools --type TirBody --type TirAdt
}

section_r44() {
    echo "== R4-4 grammar: call shape / type spelling / precedence records =="
    # `TypeSpelling`, `CallSite` and `PrecedenceChain` stay in the existing
    # `grammar` module (`frontend/parse`): the three hosts embed them and no
    # consumer reads the old host fields.
    run "call shape / type spelling fixture" \
        python3 test/ref1/check_grammar_types.py
    run "new grammar types <=15 fields" \
        python3 tools/module_check.py --limits --fields 15 \
        --type TypeSpelling --type CallSite --type PrecedenceChain
}

section_r51() {
    echo "== R5-1 giant functions: lw_expr_body / em_expr_mcall <=250 =="
    run "W5 giant-function split fixture" \
        python3 test/ref1/check_w5_fn_split.py
}

section_r52() {
    echo "== R5-2 host types: Emitter / LowerSession split =="
    run "W5 host-type split fixture" \
        python3 test/ref1/check_w5_host_split.py
}

section_r53() {
    echo "== R5-3 LIR printer: lw_pw_* -> emit, g_lir_out = 0 =="
    run "LIR printer relocation fixture" \
        python3 test/ref1/check_w5_printer.py
}

section_r61() {
    echo "== R6-1 Driver::run: Command + subcommands <=250 =="
    run "W6 driver split fixture" \
        python3 test/ref1/check_r6_1.py
}

section_r62() {
    echo "== R6-2/W6 function cap: build + emit_impls =="
    run "build/Module giant-function split fixture" \
        python3 test/ref1/check_r6_2_fn.py
    run "Module facade method cap fixture" \
        python3 test/ref1/check_r6_2_methods.py
}

section_r62c() {
    echo "== R6-2c/S1: parse entry owns the parse session =="
    # The structural fixture pins the S1 edge: grammar/ParseUnit.type.ct owns
    # Lexer/Parser/ParseSupport/Symbols/Arena and returns pure data, while
    # build/Module.h.ct names neither lex:: nor grammar:: (the symbols::
    # tail is pinned for S3/S5).
    run "parse entry / Module edge fixture" \
        python3 test/ref1/check_parse_entry.py
    echo "== R6-2c/S2: check entry owns the semantics session =="
    # S2 pins the other half: semantics/CheckEntry.type.ct owns the
    # TypeCheck/Memory session and returns checkpoint data, build/CheckBoundary
    # is the only face Module sees, and Module's 19 semantics:: / 3 TypeCheck /
    # 3 Memory references go to zero (a staged slice can pin above zero via
    # --semantics-ceiling).
    run "check entry / Module semantics edge fixture" \
        python3 test/ref1/check_check_entry.py
    echo "== R6-2c/S3: emit entry owns shell/map/model planning =="
    # S3 pins the third edge: emit/EntryWriter.h.ct owns the plan context and
    # the C-product primitives, build/EmitBoundary is Module's only face, and
    # Module's emit:: tail is zero. The lir ceiling is the S4 hand-off (20
    # today, 0 after S4); the symbols:: ceiling pins the 226 baseline minus
    # the shell/map/model rows that moved into emit.
    run "emit entry / Module edge fixture" \
        python3 test/ref1/check_emit_entry.py
    echo "== R6-2c/S5: program owns the build core =="
    # S5 moves the last non-orchestration rows out of Module: the four
    # collaborator fields, the scratch/diag helpers and the cycle / layout /
    # --lib ABI bodies. Module names no ast/source/diag/symbols/tir unit any
    # more; build/module.toml keeps its 11 deps until S6 moves the remaining
    # build-side units (deleting a line without moving the code is the fake).
    run "program core / Module edge fixture" \
        python3 test/ref1/check_program_core.py
    echo "== R6-2c/S6: build deps == 4 =="
    # S6 finishes the cut: source reaches the build units through
    # program/BuildApi, ParseBoundary moves to semantics, and build deps are
    # exactly program/semantics/emit/lir. The fixture rejects a deleted deps
    # line by checking every build unit's imports and the moved owner.
    run "build deps == 4 / unit imports" \
        python3 test/ref1/check_build_deps.py
}

section_r62d() {
    echo "== R6-2d: full DoD residuals (opaque methods / exports / two-instance) =="
    # D-045: the opaque leaves count their method surface, not only field
    # visibility.  J-1 §2.3: exports is the declared narrow face (facade type
    # or `prefix_*` pub-function family), and every value/session/host type
    # carries a two-instance fixture.
    run "opaque methods Lexer/Arena/Symbols" \
        python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols
    # D-045 §4: the generated header's external functions are the G1 target,
    # not the trait method surface.  The fixture counts bootstrap/ct-ast (gate
    # 13 keeps it byte-identical to `build --emit-c`).
    # D-045 §4: after the W11 seed re-pin the header is at the 6/5/10 target.
    run "generated-header externals Lexer/Arena/Symbols (6/5/10)" \
        python3 test/ref1/check_externals_d052.py
    # D-057 C8: `impl Arena` declares the five public entries; their emitted
    # names are ct_ast_Arena_get / ct_ast_Arena_make_node / ct_ast_Arena_nnode
    # / ct_ast_Arena_truncate / ct_ast_Arena_node.  The frozen-seed header
    # assertion is gate 13's job and lands with the S3e regeneration below.
    miss=""
    for m in get make_node nnode truncate node; do
        grep -q "pub .*$m(" selfhost/ct-ast/ast/Arena.type.ct || miss="$miss $m"
    done
    if [ -z "$miss" ] && ! grep -q 'arena_node' selfhost/ct-ast/ast/Arena.type.ct; then
        ok "Arena methods get/make_node/nnode/truncate/node"
    else
        bad "Arena methods" "missing:$miss or a stale free entry"
    fi
    # C8: the frozen seed's Arena header is gate 13's byte-identical product;
    # it carries exactly the five entries, no old free name and no trait or
    # layout residue.
    n=$(grep -oE 'ct_ast_Arena_[a-z_]+' bootstrap/ct-ast/Arena.h | sort -u | wc -l | tr -d ' ')
    miss=""
    for m in get make_node nnode truncate node; do
        grep -q "ct_ast_Arena_$m(" bootstrap/ct-ast/Arena.h || miss="$miss $m"
    done
    if [ "$n" -eq 5 ] && [ -z "$miss" ] \
       && ! grep -qE 'ct_ast_arena_node|Ops_iface|Ops_vtbl|struct ast_Arena \{' bootstrap/ct-ast/Arena.h; then
        ok "frozen seed Arena header: exactly 5 ct_ast_Arena_* entries"
    else
        bad "frozen seed Arena header" "count=$n missing:$miss or a stale name/layout"
    fi
    run "exports narrow face <=3" \
        python3 tools/module_check.py --exports --max 3
    run "two-instance fixtures present" \
        python3 tools/module_check.py --two-instance
    run "module_check selftest" python3 tools/module_check.py --selftest
}

section_ref2w9() {
    echo "== REF-2 W9: D-054 ADR + frozen baseline (doc-only wave) =="
    # W9 is the ADR wave: it must not change source or the 112 baseline. The
    # fixture re-derives the 112/25/6-5-9 numbers and the 10 facades; the
    # externals command stays rc=1 (D-052 registered exception).
    run "REF-2 W9 ADR/baseline" python3 test/ref1/check_ref2_w9.py
    run "REF-2 W9 fixture selftest" python3 test/ref1/check_ref2_w9.py --selftest
}

section_ref2w10() {
    echo "== REF-2 W10: host-owned registries + real symbols_new =="
    # The 22 process-level registries moved into Symbols.registries; the real
    # constructor is exercised by the two-instance REAL fixtures.  W10 kept the
    # then-frozen seed at 112 (D-052 exception) without regenerating
    # bootstrap/; W11 re-pinned it and W12 removed the exception.
    run "REF-2 W10 registries/real hosts" python3 test/ref1/check_ref2_w10.py
    run "REF-2 W10 fixture selftest" python3 test/ref1/check_ref2_w10.py --selftest
}

section_ref2w11() {
    echo "== REF-2 W11: 74 role entries -> 9 session facades (B1-B6) =="
    # D-054 W11 retires the 74 role entries and the nine `sym_*_of`
    # accessors batch by batch.  The expectation moves with the green
    # commit: B1..B5 use --expect, B6 closes with --require-all.
    run "REF-2 W11 closeout" python3 test/ref1/check_ref2_w11.py --require-all
    run "REF-2 W11 fixture selftest" python3 test/ref1/check_ref2_w11.py --selftest
    run "symbols session facades" python3 tools/sym_layout_check.py --check
    run "symbols session facades selftest" python3 tools/sym_layout_check.py --selftest
}

section_ref2w12() {
    echo "== REF-2 W12: D-052 exception removal + full DoD closeout =="
    # W12 removes the D-052 exception: the generated header is at 6/5/10 and
    # the only-down baseline pins it. The same fixture re-runs the full DoD
    # command set (14 modules / 0 cycles / direct reads 0 / 12-12 / 250) and
    # the release-doc/version assertions.
    run "REF-2 W12 closeout" python3 test/ref1/check_ref2_w12.py
    run "REF-2 W12 fixture selftest" python3 test/ref1/check_ref2_w12.py --selftest
}

section_r6fn() {
    echo "== R6-fn: W6 terminal function cap <=250 =="
    # E5-7's terminal cap. The highest-value debts are pinned one by one so a
    # split that leaves a 300-line body or renames it into a helper is red.
    run "pkg_index_refresh <=250 (pir_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 pkg_index_refresh pir_
    run "pp_qual <=250 (pp_qual_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 pp_qual pp_qual_
    run "pp_call <=250 (pp_call_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 pp_call pp_call_
    run "template_expand <=250 (tmpl_expand_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 template_expand tmpl_expand_
    run "parse_foreach <=250 (pf_foreach_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_foreach pf_foreach_
    run "top_decl <=250 (top_decl_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 top_decl top_decl_
    run "tb_stmt <=250 (tb_stmt_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 tb_stmt tb_stmt_
    run "lw_stmt_decl <=250 (lw_decl_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 lw_stmt_decl lw_decl_
    run "parse_decl_node <=250 (pd_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_decl_node pd_
    run "parse_match <=250 (pm_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_match pm_
    run "parse_match_expr <=250 (pme_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_match_expr pme_
    run "tc_maybe_box <=250 (tc_mb_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 tc_maybe_box tc_mb_
    run "parse_enum_def <=250 (ped_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_enum_def ped_
    run "parse_impl <=250 (pim_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_impl pim_
    run "parse_func <=250 (pfun_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_func pfun_
    run "parse_type <=250 (tp_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_type tp_
    run "parse_trait <=250 (ptr_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_trait ptr_
    run "pat_parse_atom <=250 (ppa_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 pat_parse_atom ppa_
    run "parse_expr_stmt_node <=250 (pes_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_expr_stmt_node pes_
    run "MapBuild.parse <=250 (mapb_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse mapb_
    run "parse_impl_inst <=250 (pii_* helpers)" \
        python3 test/ref1/check_fn_cap.py --cap 250 parse_impl_inst pii_
    # W12: the full-tree terminal judge, not a pinned list. `parse_record_def`
    # was the last 251-line body; its use-clause split lands in the W12 green
    # commit. A new >250 function anywhere makes this red.
    run "all functions <=250 (full tree)" \
        python3 tools/fn_size.py --all --max 250
}

section_r6cycle() {
    echo "== R6-cycle: module graph acyclic without a cycle pin (E5-7) =="
    # The W1 baseline pinned the eight grammar/lir/semantics/tir cycle edges.
    # E5-7 wants zero cycles, so the declaration graph must be acyclic on its
    # own: this run passes no --baseline, and checks the reported count.  A
    # re-added pin would leave the count at 1 and fail here.
    if out=$(python3 tools/module_check.py --check --recursive 2>&1) \
       && printf '%s\n' "$out" | grep -q ', 0 cycle(s)'; then
        ok "module graph is acyclic (0 cycles, no baseline)"
    else
        bad "module graph is acyclic (0 cycles, no baseline)" \
            "$(printf '%s\n' "$out" | grep 'FAIL' | head -1)"
    fi
}

section_r6tree() {
    echo "== R6-tree: 14 module directories, legacy dirs gone (E5-7) =="
    # G1 structural assertion (D-040 D2, plan §2.1): the top level is exactly
    # the 14 target modules, each with one module.toml; frontend/backend/
    # runtime/tool are gone, and the root carries only main.ct.
    run "module_check --tree (14 dirs, legacy gone)" \
        python3 tools/module_check.py --tree
    bad_list=""
    for d in source lex ast grammar symbols semantics tir lir emit program build diag pkg cli; do
        [ -f "selfhost/ct-ast/$d/module.toml" ] || bad_list="$bad_list $d"
    done
    if [ -z "$bad_list" ]; then
        ok "14 module.toml (one per module directory)"
    else
        bad "14 module.toml (one per module directory)" "missing:$bad_list"
    fi
    n_files=$(find selfhost/ct-ast -name module.toml | wc -l | tr -d ' ')
    if [ "$n_files" -eq 14 ]; then
        ok "module.toml count is 14"
    else
        bad "module.toml count is 14" "$n_files"
    fi
    for leg in frontend backend runtime tool; do
        if [ -d "selfhost/ct-ast/$leg" ]; then
            bad "legacy $leg/ gone" "still exists"
        else
            ok "legacy $leg/ gone"
        fi
    done
    root_ct=$(find selfhost/ct-ast -maxdepth 1 -type f -name '*.ct' -printf '%f\n' 2>/dev/null || find selfhost/ct-ast -maxdepth 1 -type f -name '*.ct' -exec basename {} \;)
    if [ "$root_ct" = "main.ct" ]; then
        ok "root carries only main.ct"
    else
        bad "root carries only main.ct" "$root_ct"
    fi
    if out=$(python3 tools/module_check.py --check --recursive 2>&1) \
       && printf '%s\n' "$out" | grep -q '14 module declaration(s)' \
       && printf '%s\n' "$out" | grep -q ', 0 cycle(s)'; then
        ok "14 declarations, acyclic module graph"
    else
        bad "14 declarations, acyclic module graph" \
            "$(printf '%s\n' "$out" | head -2 | tr '\n' ' ')"
    fi
}

section_r6dod() {
    echo "== R6 DoD: four-class direct reads = 0 (E5-7 terminal) =="
    # J-1 §3 terminal expectation: no `self->lex->`, `->arena->nodes[`,
    # `->sup->` or `->sym->` consumer remains. The count is code-only lines.
    run "direct_read_check --expect 0" \
        python3 tools/direct_read_check.py --check --expect 0
}

section_r6types() {
    echo "== R6-types: real type caps, only-down (D-050 / D-067 B1) =="
    # D-050 keeps the <=12/12 ceiling for value/session/host and exempts rows.
    # D-067 B1-1: the count is tools/type_cap_report.py (p85 real methods), not
    # module_check.method_count (which reads one impl spelling and undercounts
    # ParseSupport 2/84, Expr 11/71, Stmt 15/34).  The O7.0 baseline pins the
    # 22 `--limits` violations and all 31 real over-cap types; only-down.
    run "behaviour type caps (pinned real list)" \
        python3 test/ref1/check_type_caps.py
    # Baseline gate: a new (module,type) over 12/12, a pinned type that grew,
    # or a new row carrying methods is red.  The O7.0 baseline records the
    # 31 real over-cap types (HEAD `bed998899`), so a green run means "no new
    # debt", not "already split".
    run "all value/session/host caps within baseline" \
        python3 tools/type_cap_report.py --root . --check
}

section_ref3c() {
    echo "== REF-3c O7.0: free/type merged report (D-067 B1/B10) =="
    # O7.0 exit is "nine items have a conclusion, free/type numbers agree".
    # One tool reads the three existing axes; this fixture keeps a batch from
    # quoting 1,425 without the type-level and cap numbers (or vice versa).
    run "merged free/type/cap report" \
        python3 test/ref1/check_ref3c_report.py
    # Companion shell registration (D-067 B2/B4): 14 hosts / 121 methods.
    # Source landing is deferred to the O7.1/O7.5 unit commits because
    # module_check --types cannot see inherent impl methods yet.
    run "companion shell registry" \
        python3 test/ref1/check_ref3c_shells.py
    # O7.2 unit shape (D-067 B3): `TypeCheck` is a `row`, so its 33 inference
    # entries cannot become 33 methods.  They land on `ct_TypeInfer` (host +
    # recursive trait) and four companion namespaces; this fixture is the
    # red-first shape check for that unit.
    run "O7.2 TypeInfer shape" \
        python3 test/ref1/check_o72_typeinfer.py
    # The ownership unit: the planner row becomes the `ct_OwnPlanner` host with
    # 11 companions; this fixture is its red-first shape check.
    run "O7.2 OwnershipPlanner shape" \
        python3 test/ref1/check_o72_owner.py
    # O7.3 (LIR closeout): session-first helpers become `LowerSession`
    # methods (recursive clusters in a `use` trait impl), statics go to `ct_`
    # companions, the `LowerHooks` targets stay free `callback`s.  `LANDED`
    # grows one unit per red/green pair; the last one also checks 874.
    run "O7.3 LIR unit shape" \
        python3 test/ref1/check_o73_lir.py
    # O7.4 (module/TIR closeout): `LModule`/`TModule` stay `row`, their
    # instance accessors move to `ct_` companions and only the singleton
    # entries stay on the type; `TGraph`/`Verifier` take a thin method face;
    # `TBuilder`'s five entries land on `ct_TirEntry` (it is at its pinned
    # 14-method cap).  `LANDED` grows one unit per red/green pair; the last
    # unit also checks 874 -> 758.
    run "O7.4 module/TIR unit shape" \
        python3 test/ref1/check_o74_tir.py
    # O7.5 (emit/build closeout): the big objects take D-067 B4 companions
    # (`ct_EmitBind`/`ct_EmitCfg`/`ct_EmitRun`, `ct_EntryText`/`ct_EntryMap`,
    # the three EmitBoundary companions), the small stateless helpers land on
    # a static namespace, and `LirPrint` grows the `LirPrinter` object with a
    # `use` trait for the recursive walk.  `LANDED` grows one unit per
    # red/green pair; the last unit also checks 758 -> 608.
    run "O7.5 emit/build unit shape" \
        python3 test/ref1/check_o75_emit.py
    # O7.6 (diag/symbols/source closeout): `Symbols` is methodized per
    # D-045/D-064 (9 accessors + `new`, 14 inline, 6 private `ct_SymRows`),
    # Diag's Pos entries land on <=12 static namespaces, and the source
    # helpers land on static namespaces.  `LANDED` grows one unit per
    # red/green pair; the last unit also checks 608 -> 474.
    run "O7.6 diag/symbols/source unit shape" \
        python3 test/ref1/check_o76_units.py
    # O7.7 (grammar closeout): the remaining grammar units land their helpers
    # on explicit static namespaces (`ct_<Unit>Ns`), the singleton accessors
    # become `host()` statics, and `StmtMatch` pattern buffers move to the
    # `ct_MatchPat` child object.  `LANDED` grows one unit per red/green pair;
    # the last one also checks 474 -> 277.
    run "O7.7 grammar unit shape" \
        python3 test/ref1/check_o77_units.py
    # O7.8 (semantics-rest/program closeout): every unit here is a `row`, so
    # the helpers land on explicit static-only namespaces; the big units split
    # into two companions to stay <=12 methods.  `LANDED` grows one unit per
    # red/green pair; the last one also checks 277 -> 190.
    run "O7.8 semantics/program unit shape" \
        python3 test/ref1/check_o78_units.py
    # O7.9 (pkg closeout): the seven row units land their helpers on
    # explicit static-only namespaces; `ct_pkg_*` keep `ffi` and the two
    # `ct_index_*` command entries keep `entry`; self-recursive helpers get a
    # trait prototype plus a static wrapper.  `LANDED` grows one unit per
    # red/green pair; the last one also checks 190 -> 87.
    run "O7.9 pkg unit shape" \
        python3 test/ref1/check_o79_units.py
    # O7.10 (build/ast/cli/lex/main closeout): the last 87 free functions land
    # on static-only namespaces; `main` stays `entry`, the two main helpers
    # move to a private namespace, Driver keeps its C ABI + body-hook
    # exceptions, and UnitGraph recursion gets a trait prototype + wrapper.
    # `LANDED` grows one unit per red/green pair; the last one checks 87 -> 0.
    run "O7.10 build/ast/cli/lex/main unit shape" \
        python3 test/ref1/check_o710_units.py
    # O7.11 (tagged-only `pure` closeout): the 26 remaining `pure` exceptions
    # in AmalgamWriter / Module / EmitWriters move to static-only namespaces
    # (their types are already over the 12-method cap); the Ct function-pointer
    # callback in Module stays a free `callback`.  `LANDED` grows one unit per
    # red/green pair; the last one checks pure == 0 and an empty baseline.
    run "O7.11 tagged-only pure unit shape" \
        python3 test/ref1/check_o711_units.py
}

section_r6revdep() {
    echo "== R6-revdep: lir/tir must not import grammar (slot-text sink) =="
    # The trait-slot / overload text helpers are a symbol-table concern, so
    # they sink to `symbols::TraitSlot`. lir/tir may then drop the grammar
    # edge; grammar -> semantics stays a separate debt (D-049 §4).
    n=$(grep -rlE '^import grammar::' selfhost/ct-ast/lir selfhost/ct-ast/tir \
        --include='*.ct' 2>/dev/null | wc -l | tr -d ' ')
    if [ "$n" -eq 0 ]; then
        ok "lir/tir import grammar = 0"
    else
        bad "lir/tir import grammar = 0" \
            "$(grep -rlE '^import grammar::' selfhost/ct-ast/lir selfhost/ct-ast/tir --include='*.ct' | tr '\n' ' ')"
    fi
    # R6-revdep-2: the seam is inverted, not whitelisted.  The unit path is
    # pure data and the remaining parse-time session calls go through the
    # grammar-owned entry table bound by semantics, so the compile-time import
    # count is 0 and the transitional whitelist file is empty.
    run "grammar->semantics reverse imports = 0 (no whitelist)" \
        python3 test/ref1/check_revdep.py --expect 0 --no-whitelist
}

section_r64a() {
    echo "== R6-4a single return-place decision + two adapters =="
    run "W6 ownership single-decision fixture" \
        python3 test/ref1/check_r6_4a.py
}

section_r43() {
    echo "== R4-3 Diag: the error state is a session (two instances) =="
    # R4-3 (roadmap §3 W4): `Diag` stops being an implicit singleton receiver.
    # The static fixture pins the explicit-session entries; the behaviour
    # fixture records into two sessions and asserts the counters do not cross.
    run "Diag session fixture (explicit session entries)" \
        python3 test/ref1/check_diag_session.py
    run "Diag two-session behaviour" \
        sh test/ref1/w4_diag_two_run.sh
}

run_section() {
    case "$1" in
        R1-1) section_r11 ;;
        R1-2) section_r12 ;;
        R1-3) section_r13 ;;
        R1-4) section_r14 ;;
        R1-5) section_r15 ;;
        R2-2) section_r22 ;;
        R2-4) section_r24 ;;
        R2-3) section_r23 ;;
        R2-5) section_r25 ;;
        R2-7) section_r27 ;;
        R2-8) section_r28 ;;
        R3-1) section_r31 ;;
        R3-1m) section_r31m ;;
        R3-2) section_r32 ;;
        R3-3) section_r33 ;;
        R3-3m) section_r33m ;;
        R3-4) section_r34 ;;
        R4-1) section_r41 ;;
        R4-1b) section_r41b ;;
        R4-2a) section_r42a ;;
        R4-2b) section_r42b ;;
        R4-4) section_r44 ;;
        R4-3) section_r43 ;;
        R5-1) section_r51 ;;
        R5-2) section_r52 ;;
        R5-3) section_r53 ;;
        R6-1) section_r61 ;;
        R6-2) section_r62 ;;
        R6-cycle) section_r6cycle ;;
        R6-tree) section_r6tree ;;
        R6-fn) section_r6fn ;;
        R6-DOD) section_r6dod ;;
        R6-4a) section_r64a ;;
        R6-types) section_r6types ;;
        R6-revdep) section_r6revdep ;;
        REF-3C) section_ref3c ;;
        R6-2c) section_r62c ;;
        R6-2d) section_r62d ;;
        R2-W9) section_ref2w9 ;;
        R2-W10) section_ref2w10 ;;
        R2-W11) section_ref2w11 ;;
        R2-W12) section_ref2w12 ;;
        all)
            section_r11
            section_r12
            section_r13
            section_r14
            section_r15
            section_r22
            section_r24
            section_r23
            section_r25
            section_r27
            section_r28
            section_r32
            section_r31
            section_r31m
            section_r33
            section_r33m
            section_r34
            section_r41
            section_r41b
            section_r42a
            section_r42b
            section_r44
            section_r43
            section_r51
            section_r52
            section_r53
            section_r61
            section_r62
            section_r6cycle
            section_r6tree
            section_r6fn
            section_r6dod
            section_r64a
            section_r6types
            section_r6revdep
            section_ref3c
            section_r62c
            section_r62d
            section_ref2w9
            section_ref2w10
            section_ref2w11
            section_ref2w12
            ;;
        *)
            printf 'usage: %s [R1-1|R1-2|R1-3|R1-4|R1-5|R2-2|R2-3|R2-4|R2-5|R2-7|R2-8|R3-1|R3-1m|R3-2|R3-3|R3-3m|R3-4|R4-1|R4-1b|R4-2a|R4-2b|R4-3|R4-4|R5-1|R5-2|R5-3|R6-1|R6-2|R6-cycle|R6-tree|R6-fn|R6-DOD|R6-4a|R6-types|R6-revdep|REF-3C|R6-2c|R6-2d|R2-W9|R2-W11|R2-W12]\n' "$0" >&2
            exit 2
            ;;
    esac
}

run_section "$task"

printf '\ntest/ref1: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
