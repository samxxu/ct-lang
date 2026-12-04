# TEST-31 · 生成 C 体积预算门禁（G5）

| 项 | 值 |
| --- | --- |
| 模块 | testing（生成 C 体积/可达性回归） |
| 定性 | 门禁/预算/ratchet，不是语言特性 |
| 严重度 | **High（P1；没有预算门禁则 SH-133 无法证明有效、也无法防回退）** |
| 锚点 | `7cfdb2a3a`（v1.2.6）；本卡 §2 实测 |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批；红证先于 [SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md)） |
| 负责人 | TEST（脚本/夹具）；VERIFY（基线）；REV（阈值签收） |
| 依据 | `hello` 3 行 → `--emit-c=single` 636 行；`multi` 用户 28 + runtime 610 + header 92；无任何门禁约束「产物行数与真实依赖成比例」 |
| 关联 | [SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md)、[SH-134](../selfhost/sh134-core-unit-split.md)、[REQ-EMITSIZE-1](../../docs/planning/requirements-pool.md)、[TEST-30](test30-codegen-quality-gates.md) |

## 1 范围

1. **脚本**：新增 `selfhost/check-emit-size.sh`，默认对 3 个体积夹具跑 `--emit-c=multi` 与 `--emit-c=single`，输出每个夹具的行数与未触达符号检查，失败时非 0。
2. **夹具**：`test/ast/emit_size/` 下三个 `.ct`：
   - `hello_str.ct`：`String msg = "Hello, Ct!"; msg.println(); msg.release();`
   - `hello_lit.ct`：`"hello".println();`
   - `trait_vtbl.ct`：一个两方法 trait，`A` 只派发一个方法，`B` 完全不派发。
3. **G5 预算（初始值；SH-133 落地后按实测收紧，只许降）**：

| 夹具 | 形态 | 预算 |
| --- | --- | --- |
| `hello_str` | `single` 总行数 | ≤ 150 |
| `hello_str` | `multi` 用户 `.c` | ≤ 60 |
| `hello_str` | `multi` `ct_runtime.c` | ≤ 150 |
| `hello_lit` | `single` 总行数 | ≤ 30 |
| `hello_lit` | `multi` 运行时段 | ≤ 30 |

4. **G5 符号检查**：`hello_str` 的 runtime 中，`ct_String_len`、`ct_String_slice`、`ct_String_copy`、`ct_String_concat`、`ct_Str_byte_index_of` 的定义数必须为 0；`ct_String_println`、`ct_String_release`、`ct_String_as_str` 必须存在。
5. **G5 vtable 检查**：`trait_vtbl.ct` 中无派发的 trait 表定义数为 0；部分派发的表只出现被调用方法名。
6. **G5 行为检查**：两个 hello 夹具编译运行后 stdout 分别为 `Hello, Ct!` 与 `hello`（各带换行），退出码 0。
7. **G5 确定性**：同输入两次输出到不同目录，路径归一后 `cmp` 一致（复用 TEST-30 G3 规则）。

## 2 红证（当前 v1.2.6，未实现 SH-133）

```console
$ sh selfhost/check-emit-size.sh /tmp/emit-size
FAIL single hello_str: 636 lines > 150
FAIL multi hello_str: runtime 610 lines > 150
FAIL dead symbols: ct_String_len ct_String_slice ct_String_copy ct_String_concat
FAIL trait_vtbl: no-dispatch table emitted
emit-size: FAIL (… passed, 4 failed)   # exit 1
```

（行数为 [SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md) §2 的实测：636 / 610 / 92；脚本落地时以实际输出为准，红证保留原始输出。）

## 3 处置

- 先提交夹具与脚本（红），由 VERIFY 认定红证；再由 [SH-133](../selfhost/sh133-emit-c-dead-code-elimination.md) 转绿。
- 接线：`selfhost/check-all.sh` 先以 `--soft` 调用（只报告），基线稳定后转硬；macOS CI 硬跑。
- 预算表入库为 `test/codegen-baseline.tsv` 的新 `G5` 行（字段沿用 TEST-30 的十列），升预算必须单独提交并由 REV 写明理由。
- 不把 `greeter` 等大语料的绝对行数写成硬阈值（当前 1,381 行，SH-133 后的合理值需实测）；大语料只做 ratchet（只许降）。

## 4 验收判据

| # | 判据 | 命令 / 阈值 |
| --- | --- | --- |
| A1 | 脚本可重复运行，输出每个夹具两形态的行数与符号/vtable/行为结果 | `sh selfhost/check-emit-size.sh /tmp/emit-size` 连续两次结果一致 |
| A2 | 上述 5 条行数预算全部满足 | 脚本 `lines <= budget` 全绿 |
| A3 | 符号检查：未触达符号定义数 0、已触达符号存在 | `grep` 计数断言全绿 |
| A4 | vtable 检查：无派发 0 表；部分派发只初化可达槽 | 夹具断言全绿 |
| A5 | 行为：两个 hello 的 stdout/退出码符合预期 | 脚本运行断言全绿 |
| A6 | 确定性：两次输出归一后逐字节一致 | `cmp` 为空 |
| A7 | 接线：`check-all.sh` 有调用点；软阶段不阻塞，转硬后失败必须非 0 | `grep -n check-emit-size selfhost/check-all.sh`；失败注入测试 |
| A8 | 全量门禁零失败 | `bash selfhost/check-all.sh 2>&1 \| tail -3` |

## 5 风险与依赖

- 预算是「用户可见质量」的代理指标：阈值太松起不到作用，太紧会把合理的运行时增长判红。初始值按 §1 表，SH-133 后用实测收紧，升预算需 REV 签字。
- 依赖 SH-133 才能转绿；本卡先红后绿，红证由 VERIFY 认定。
- 与 TEST-30 共用 `--emit-c` 生成与确定性规则，避免两套脚本各行其是；不重复 G1–G4 的计数。
- 不覆盖 compile 模式（`ct hello.ct --emit-c=single`，910 行，`*.shim.h` 整段展开）；该路径单独跟踪。

## 6 范围外

- 不做二进制体积门禁（`-ffunction-sections` / `--gc-sections` 是用户侧构建选项）。
- 不把可读性评分、行宽、前奏比例纳入 G5。
- 不裁决 SH-134 是否执行；只提供同一批夹具作为拆分前后的度量。

## 7 DEV 红证（TEST-31 夹具与脚本落地，SH-133 实现前）

`baseline: 2826ed3b9`（v1.2.6；脚本与夹具先于实现提交）。构建方式：冻结 seed 构建
ct-ast（`sh selfhost/seed-ct.sh build`），再以该二进制执行：

```console
$ bash selfhost/check-emit-size.sh /tmp/emit-size ./.temp/ct-dev
== emit ==
ok   emit hello_str/multi
ok   emit hello_str/single
ok   emit hello_lit/multi
ok   emit hello_lit/single
ok   emit trait_vtbl/multi
ok   emit trait_vtbl/single
FAIL single hello_str lines <= 150
     636 lines
ok   multi hello_str user <= 60 (28)
FAIL multi hello_str runtime <= 150
     610 lines
ok   single hello_lit lines <= 30 (20)
ok   multi hello_lit runtime <= 30 (3)

== symbols (hello_str runtime) ==
FAIL multi dead ct_String_* definitions: 0
     8 match(es)
FAIL multi dead ct_Str_byte_index_of: 0
     2 match(es)
ok   multi ct_String_println present
ok   multi ct_String_release present
ok   multi ct_String_as_str present
FAIL single dead ct_String_* definitions: 0
     8 match(es)
FAIL single dead ct_Str_byte_index_of: 0
     2 match(es)
ok   single ct_String_println present
ok   single ct_String_release present
ok   single ct_String_as_str present

== vtable (trait_vtbl) ==
FAIL single no-dispatch vtable B absent
     2 reference(s)
ok   single partial vtable A has the dispatched slot
FAIL single partial vtable A omits the undispatched slot
FAIL multi no-dispatch vtable B absent
     2 reference(s)
ok   multi partial vtable A has the dispatched slot
FAIL multi partial vtable A omits the undispatched slot

== behaviour ==
ok   hello_str/multi: output 'Hello, Ct!'
ok   hello_lit/multi: output 'hello'
ok   hello_str/single: output 'Hello, Ct!'
ok   hello_lit/single: output 'hello'

== determinism ==
ok   determinism hello_str/multi
ok   determinism hello_str/single
ok   determinism hello_lit/multi
ok   determinism hello_lit/single
ok   determinism trait_vtbl/multi
ok   determinism trait_vtbl/single

check-emit-size: FAIL (27 passed, 10 failed)   # exit 1
```

即 4 条行数预算红（`hello_str` single 636、runtime 610 及其符号面）、2 条 vtable 红；
`hello_lit` 已满足预算（20 / 3）。退出码 1。

接线：`selfhost/check-all.sh` 以 `--soft` 调用（只报告）；macOS CI 硬跑
（`.github/workflows/ci.yml` 的 `generated-C size budgets (hard)`）。

## 8 DEV 绿证（SH-133 落地后）

`baseline: 2826ed3b9`；预算按 TEST-31 §1.3 只降不升：`single hello_str` 150→140、
`multi user` 60→40、`multi runtime` 150→110、`single hello_lit` 30→25、
`multi hello_lit runtime` 30→10。实测 126 / 28 / 91 / 20 / 3，已作为 5 条 `G5`
行写入 `test/codegen-baseline.tsv`。

```console
$ bash selfhost/check-emit-size.sh /tmp/emit-size ./.temp/ct-final
ok   single hello_str lines <= 140 (126)
ok   multi hello_str user <= 40 (28)
ok   multi hello_str runtime <= 110 (91)
ok   single hello_lit lines <= 25 (20)
ok   multi hello_lit runtime <= 10 (3)
...
ok   multi dead ct_String_* definitions: 0
ok   multi dead ct_Str_byte_index_of: 0
ok   multi ct_String_println present
ok   multi ct_String_release present
ok   multi ct_String_as_str present
...
ok   single no-dispatch vtable B absent
ok   single partial vtable A has the dispatched slot
ok   single partial vtable A omits the undispatched slot
...
ok   hello_str/multi: output 'Hello, Ct!'
ok   hello_lit/multi: output 'hello'
ok   determinism hello_str/single
ok   determinism trait_vtbl/single

check-emit-size: OK (37 checks)   # exit 0
```

## 9 REV 复核与收口（2026-12-04，DCE 批次）

独立复核报告：[2026-12-04 DCE 批次复核](../../docs/reviews/2026-12-04-dce-batch-rev.md) §2。
结论：**verified**，A1–A8 全部满足，无未过项。

- 绿证独立复跑：`check-emit-size: OK (37 checks)` 连续两次一致；确定性 6 例
  （3 夹具 × 2 形态）路径归一后逐字节一致。
- 红证独立复跑：以基线 `2826ed3b9` 自身的冻结 seed 构建编译器后跑同一脚本，
  `check-emit-size: FAIL (27 passed, 10 failed)`，636 / 610 行、8 + 2 个死符号、
  vtable 两条失败，与卡片 §7 逐项吻合；正向符号项在红/绿两侧都通过，证明断言
  不是「全删即绿」。
- 接线：`check-all.sh` 以 `--soft` 调用（红树 exit 0），macOS CI 硬跑（`.github/workflows/ci.yml`）；
  REV 实测硬路径在红树 exit 1、绿树 exit 0，A7「软不阻塞、硬失败非 0」成立。
- 预算只降不升：140 / 40 / 110 / 25 / 10，5 条 `G5` 行写入 `test/codegen-baseline.tsv`
  （实测 126 / 28 / 91 / 20 / 3）。
- 红证 sha 的侧支对应（U4）登记在 SH-133 §8.4：提交引用的 `2b50418b9` 在树干上为
  `93886c7bd`，两树逐文件相同；TEST-31 红与 SH-133 实现之间隔着 TEST-32 测试提交，
  属批次内顺序。

版本仍 `1.2.6`；未 push、未 tag；`1.3.0` 仅「仓库内已准备」，发布动作由所有者手工执行。
