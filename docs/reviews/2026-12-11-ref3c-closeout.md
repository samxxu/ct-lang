# REF-3c 收口报告（O7.8–O7.11）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-11 |
| 范围 | REF-3c O7.8–O7.11：277 → 0、`pure` 26 → 0、`ct-free-baseline.tsv` 清空 |
| 基线 | `1bf5dd640`（v1.7.0，277 条 / 30 unit） |
| 性质 | selfhost 结构重构；无 phase、不 bump、不打 tag、不 push |
| 详情 | [O7.8–O7.11 落地记录](../planning/ref3c-o78-o711-landing.md) |

## 1. 结论

四批 30 个 unit 的 277 条未标自由函数全部收口，三个 tagged-only 单元的
26 条 `pure` 也转成显式静态 namespace（1 条改为 `callback`）；末态
`free_fn_check` 为 `0 legacy free function(s)`，baseline 只有注释头，
`pure = 0`、`factory = 0`，版本仍是 1.7.0。

## 2. 门禁原始输出

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (18 unit(s), 0 legacy free function(s), 112 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (245 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (71 pinned type(s), 31 over-cap behaviour type(s), 40 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 544 row(s), all declared, no empty shell

$ sh test/ref1/run.sh REF-3C
test/ref1: 13 passed, 0 failed

$ bash selfhost/check-seed.sh
check-seed: OK (124 .c + 126 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh /tmp/ct-ref3c
archive-manifest: OK (46 files)
check-emit-goldens: 4/4
check-goldens-ast: 33/33

$ bash tools/check.sh g0
g0: OK (block 1.18.0, session-map present)

$ bash tools/check.sh g1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)

$ bash tools/check.sh g6
g6: OK (446 issues; open=10 verified=416 rejected=15 deferred=2 superseded=3)

$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)

$ python3 test/docs/check-docs.py
check-docs: OK

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

## 3. 账目

| 批次 | unit 数 | 旧 | 新 |
| --- | ---: | ---: | ---: |
| O7.8 | 9 | 87 | 0 |
| O7.9 | 7 | 103 | 0 |
| O7.10 | 13 | 87 | 0 |
| O7.11 | 3 | 26（`pure`） | 0 |

tagged 112 = `ffi` 28 + `entry` 8 + `callback` 76；`pure`/`factory` 为 0。

## 4. 偏离

1. `main.ct` 的两个 helper 落私有 `MainNs`（非 `ct_MainNs`）：entry 单元
   无 C header，emitter 不发射 `ct_` 前缀类型的 impl 方法体。
2. `Lexer::num_accumulate` 落 `ct_LexerNs`：`Lexer` 已在 pinned 17 方法，
   加实例方法会破 only-down cap。
3. `Module::mod_visible_alias_reaches` 保留自由函数并标 `callback`：它是
   Ct 函数指针值（`parse_boundary_visible_aliases` 的入参），不能方法化。
4. `ct_index_verify` / `ct_index_refresh` 是 `ct index` 命令入口，标
   `entry`；`ct_pkg_*` 五条标 `ffi`。

## 5. 既有红（不在本批范围）

`test/ref1/check_emit_entry.py` 在基线 `1bf5dd640` 上即报
`Module has 1 symbols:: references (ceiling 0)`：`Module.h.ct` 的注释里
有一处 `import symbols::SymbolsTypeText`，被 fixture 的 `\bsymbols::`
计数命中。本批未改该注释，也未改该 fixture 的判据。

## 6. 提交与回退

`1bf5dd640..HEAD` 共 68 个提交，每 unit 一对（先 `test(...) 红`，后
`feat(...)`），seed 与 `bootstrap/MANIFEST.sha256` 随实现提交同 commit
重钉；`git revert <unit-commit>` 即可回到一致的源码 + seed + MANIFEST。
