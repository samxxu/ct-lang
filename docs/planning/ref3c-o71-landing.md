# REF-3c O7.1 落地记录：method_count、四个解析 unit、178 → 0

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O71-LANDING-1`（O7.1 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-10）**：`--types` 的 `method_count` 读固有 `impl T`；4 个解析 unit 178 条 → 0；`free_fn_check` 1,425 → **1,247** |
| 基线 | `26c70239e`（O7.1 开工前 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 落地记录](ref3c-o70-landing.md) · [开工前阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §6 |

> 本文件回答 O7.1 的四个交付：①`module_check --types` 的空壳判据；②6 个 ParseSupport companion 源码壳；③ParseSupport 49 / ParseEntry 48 / ParseUnit 41 / ParseBoundary 40 的迁移；④每 unit 一个可独立回退的 commit，fixture 与 seed 同 commit（B7/B11）。

## 1. 结论总表

| 项 | 结论 |
| --- | --- |
| `method_count` | `--types` 与 `--limits` 各自选口径：`--types` 传 `inherent=True`，读固有 `impl T` 的 pub/private、static/instance、0/4 空格缩进、同行/次行函数体；`--limits` 保持 D-067 B1-1 的 trait-only 记录值（22 条 FAIL 不变） |
| 空壳负例 | `module_check --selftest` 新增“0 字段 + 固有 static 方法 + 有消费者 → 绿”的反例；修前红（`inherent-method companion: expected green`），修后绿 |
| ParseSupport | 49 → 0；6 个 companion：`ct_PsSem` 10、`ct_PsOwnNs` 12、`ct_PsLeakNs` 9、`ct_PsProbeNs` 6、`ct_PsTyNs` 8、`ct_PsUtilNs` 4；`put_json_parse` 留 `callback` |
| ParseBoundary | 40 → 0；5 个 companion：`ct_BndCfg` 12、`ct_BndUnit` 8、`ct_BndScan` 4、`ct_BndImports` 7、`ct_BndTables` 9 |
| ParseUnit | 41 → 0；5 个 companion：`ct_PuCfg` 9、`ct_PuImports` 7、`ct_PuUnit` 11、`ct_PuFail` 5、`ct_PuTables` 9 |
| ParseEntry | 48 → 0；`ct_PeEntry` 1 方法（bind）+ **47 条 C callback**（见 §4 的口径修正） |
| 账目 | `free_fn_check`: `96 unit(s), 1247 legacy free function(s), 120 tagged exception(s)`；减少 178 = 49+40+41+48 |
| 类型级 | `type_level_check`: `95 behaviour type(s), 0 pinned, 0 new free instance/factory`（79 + 16 个新 companion） |
| 类型上限 | `type_cap_report: OK (66 pinned, 31 over-cap, 35 row-with-methods, 0 removed)`；`check_type_caps: ok` |
| seed | 每个 unit commit 都跑 `gen-seed.sh` + `check-seed.sh`；两轮字节一致、MANIFEST 同步 |
| 版本 | 1.7.0 未变；无 tag、无 push |

## 2. `method_count`（B1 的落地）

### 2.1 改了什么

`tools/module_check.py` 新增 `inherent_methods(unit, type)`，按 `impl T {` 的括号层级数方法：`pub`/private、`static`/instance、0 或 4 空格缩进、`{` 同行或次行。`method_count(..., inherent=True)` 把它加到 `impl_methods` 上。

`--types` 的 `check_types` 改用 `inherent=True`；`collect_types`（`--limits` 的记录口径）保持默认 `inherent=False`。这样：

- 0 字段 companion 不再被判空壳（`--types` 看得到 `pub static` 方法）；
- `module_check --limits --fields 12 --methods 12` 仍是 D-067 B1-1 的 **22** 条记录，不改变 R3 fixture 依赖的旧口径；
- `type_cap_report.py`（A9 判分口径）本来就取 p85 `kind=method`，不受影响。

### 2.2 红/绿证据

```console
$ python3 tools/module_check.py --selftest        # test 提交 36bd60b89
module_check selftest: FAIL: inherent-method companion: expected green
退出码 1

$ python3 tools/module_check.py --selftest        # fix 提交 17c1e3314
module_check: selftest ok (...)
退出码 0
$ python3 tools/module_check.py --types
module_check: types.tsv: 395 row(s), all declared, no empty shell
$ python3 tools/module_check.py --limits --fields 12 --methods 12 | grep -c 'FAIL:'
22
```

## 3. 四个 unit

每个 unit 一个 `test` 红提交 + 一个 `feat` 绿提交；`feat` 同 commit 带 `types.tsv`、`module.toml`、`ct-free-baseline.tsv` 缩行、fixture 形状与 `bootstrap/**` 重钉。

| unit | 旧 | 新 | companion（方法数） | test 红 | feat 绿 |
| --- | ---: | ---: | --- | --- | --- |
| `grammar/ParseSupport.h.ct` | 49 | 0 | `ct_PsSem`(10) `ct_PsOwnNs`(12) `ct_PsLeakNs`(9) `ct_PsProbeNs`(6) `ct_PsTyNs`(8) `ct_PsUtilNs`(4) | `177320bba` | `3b18fa11e` |
| `semantics/ParseBoundary.h.ct` | 40 | 0 | `ct_BndCfg`(12) `ct_BndUnit`(8) `ct_BndScan`(4) `ct_BndImports`(7) `ct_BndTables`(9) | `062777a71` | `47dc2ae45` |
| `grammar/ParseUnit.h.ct` | 41 | 0 | `ct_PuCfg`(9) `ct_PuImports`(7) `ct_PuUnit`(11) `ct_PuFail`(5) `ct_PuTables`(9) | `e7ffe5687` | `13aabaa2c` |
| `semantics/ParseEntry.h.ct` | 48 | 0 | `ct_PeEntry`(1) + 47 条 `callback` | `0d95ec908` | `4f4c341b2` |

### 3.1 机械形态

- 方法一律 `impl <Companion> { pub static ... }`，0 字段、无新 `g_*`；状态仍由原单元的模块私有全局持有（`g_sem`、`g_unit_path`、`g_pe_*`、`g_own` …）。
- 调用点按“模块前缀可选”的规则替换：`ps_x(` → `Ct_Ps*::x(`、`grammar::parse_entry_x(` → `ct_Pu*::x(`、`semantics::parse_boundary_x(` → `ct_Bnd*::x(`。不做 receiver 绑定，因此没有 method-on-temporary。
- `ParseSupport` 自己的 84 方法与 3 字段不动；`ParseUnit` / `ParseBoundary` / `ParseEntry` 的数据记录 kind 不动（B3）。
- `opaque_type_base` 自递归改循环（固有方法无 proto，R3）；改为 `pub static` 以避开 emitter 对 private static 方法的“非 static 原型 + static 定义”不一致。

## 4. 口径修正：ParseEntry 的 47 条是 C callback，不是方法

计划 §3.1/§4.2 把 `ParseEntry` 写成“提升为 session 对象/静态 namespace”。实测这 48 条里：

- 47 条 `sem_*` 是 `ct_PsOwnHooks`/`ct_PsLeakHooks`/`ct_PsMemProbe`/`ct_PsTyHooks`/`ct_PsTyExtra` 的**函数指针**；
- Ct **没有方法值形态**：`Type::method` 不带 `()` 会被 `grammar/Expr.h.ct` 的 `parse_qual_path` 判为“no variable of that name in that namespace”，不能赋给 `int (*)(...)`；
- 因此 47 条只能保留自由函数定义，按 §2.3 的“C 回调/分发（函数指针表）”计 `ct-free: callback -- <hook field> C callback`；
- 只有 `ct_parse_entry_bind` 是真正的入口，收成 `ct_PeEntry::bind(...)`（1 个 0 字段 host、1 方法），`main.ct` 改调它。

这使最终 tagged 从 O7.0 计划的 32 修正为 **79**（`ffi` 13 + `entry` 5 + `callback` 61），其中 `callback` 61 = 14 + 47。`pure`/`factory` 仍为 0 出口，不受影响；1,247 这个数也不受影响。该修正是“把计划漏算的 C 面补记”，不是新增例外。

## 5. fixture 与工具

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_parse_entry.py` | 四个 unit 的自由函数=0、companion 方法数、47 条 callback、Module 的 `ct_Bnd*` 调用面；旧的 `parse_boundary_*` 名改为 companion 方法（B7 同 commit） |
| `test/ref1/check_ref3c_report.py` | `free.legacy` 不再钉死 1425；改为等于 `ct-free-baseline.tsv` 行和且 ≤1425 |
| `test/ref1/check_ref3c_shells.py` | 已落地 unit 的 `--emit` 必须为空；骨架断言移到未落地的 O7.5 Emitter；O7.1 48 行标 `landed` |
| `tools/ref3c_shells.py` | 接受 `landed` 状态；`--emit` 跳过已全部落地/部分落地的行；签名表过滤到 free 集合，去掉重复 `pub static` |
| `tools/gates/ct-free-baseline.tsv` | 49 + 40 + 41 + 48 行删除；头 `# baseline: 0d95ec908` |

## 6. 验证记录（提交 `4f4c341b2` + fixture 对齐 `22d0a5d72`）

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (96 unit(s), 1247 legacy free function(s), 120 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (95 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/module_check.py --types
module_check: types.tsv: 395 row(s), all declared, no empty shell

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (66 pinned type(s), 31 over-cap behaviour type(s), 35 row-with-methods type(s), 0 removed)

$ python3 tools/gates/ref3c_report.py --check
ref3c_report: OK

$ python3 tools/ref3c_shells.py --check
ref3c_shells: OK (14 host(s), 121 method(s): O7.1 48 + O7.5 73; 48 landed in source)

$ python3 test/ref1/check_type_caps.py
check_type_caps: ok (8 behaviour type(s) within pinned real caps; only-down)

$ sh test/ref1/run.sh REF-3C
test/ref1: 2 passed, 0 failed
```

全量门禁：

```console
$ bash selfhost/gen-seed.sh
==> seed: 123 .c + 125 .h, 228120 lines, 9764 KB
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash test/ast/p88_metrics.sh /tmp/ct-ast-current
  p88metrics: Emitter.h.ct 8876 -> 1741
  p88metrics: 76 slices (34/26/6/8/2)
  p88metrics: emitted C 49115 -> 169011
p88metrics: 9 passed, 0 failed
```

`docs/history/p88_metrics.md` 的 `emitted_after` live pin 由 166913 更新为
169011（+2098：companion 的静态方法原型/定义）；PH-88 历史数字与
`Emitter.h.ct` 1741 不变。全量 `check-all.sh` 在 pin 更新前只红这一项
（`FAIL p88metrics: emitted C is 49115 -> 169011, doc says ... 166913`），
更新后 p88 探针 9/9 通过。

```console
$ bash selfhost/check-all.sh          # 提交 4478c32ad
...
check-all: OK (10 hard gates green)
退出码 0
```

`test/ref1/run.sh` 全量在 HEAD 与基线 `26c70239e` 上对照运行，失败集合逐条
相同：

```console
$ sh test/ref1/run.sh     # HEAD（含 O7.1）
test/ref1: 144 passed, 27 failed
$ sh test/ref1/run.sh     # 基线 26c70239e worktree
test/ref1: 144 passed, 27 failed
$ diff <baseline FAIL 列表> <HEAD FAIL 列表>
（无输出：27 条逐条相同）
```

## 7. 未完成 / 仍然红

1. **O7.2–O7.11 未开工**：1,247 条仍在 baseline；本批只做 O7.1 的 178 条。
2. **ref1 全量 27 条既有红，不是本批引入**：在基线 `26c70239e` 的独立
   worktree 上复跑，`144 passed, 27 failed`，失败集合与 HEAD 逐条相同
   （`diff` 无输出）。其中包括 `check_parse_entry` 的
   `Module has 1 symbols:: references (ceiling 0)`、`check_symbols_methods`
   的 `NameOps 14 > 10`，以及 REF-2 的旧版本/facade 断言；本批不靠改断言凑绿。
3. **`pure` 仍 38 条**：按计划由 O7.3（1）、O7.5（11）、O7.11（26）收口；本批不动。
4. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 只随 unit commit 重钉。

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `26c70239e` | 基线 | O7.1 开工前 HEAD |
| `36bd60b89` | `test` 红 | `method_count` 固有 impl 反例 |
| `17c1e3314` | `fix` 绿 | `method_count(inherent=True)` + `--types` 接线 |
| `177320bba` | `test` 红 | ParseSupport companion 形状 |
| `3b18fa11e` | `feat` 绿 | ParseSupport 49 → 0 + seed |
| `062777a71` | `test` 红 | ParseBoundary companion 形状 |
| `47dc2ae45` | `feat` 绿 | ParseBoundary 40 → 0 + seed |
| `e7ffe5687` | `test` 红 | ParseUnit companion 形状 |
| `13aabaa2c` | `feat` 绿 | ParseUnit 41 → 0 + seed |
| `0d95ec908` | `test` 红 | ParseEntry companion 形状 |
| `4f4c341b2` | `feat` 绿 | ParseEntry 48 → 0（47 callback + bind）+ seed |
| `22d0a5d72` | `test` | REF-3C 报告/壳 fixture 接受已落地 unit |

## 9. 下一步（O7.2 开工前）

1. O7.2 开工前重跑 `free_fn_check` / `type_level_check`，确认基线仍是 1,247；
2. `OwnershipPlanner` 的递归规则（B8）先写进 unit 卡，再动源码；
3. O7.1 的 16 个 companion 已进 `type-cap-baseline.tsv` 的新增面判定（0 字段 ≤12 方法），后续不得再往它们上堆方法。
