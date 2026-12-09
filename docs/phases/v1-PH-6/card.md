---
phase-id: v1-PH-6
version-minor: 6
---

# v1-PH-6 — v1.6.0：import alias + static type class

> **状态：已开卡、未开工（2026-12-09）；REF-3b T4 收口后解冻。**
> **性质**：新名称解析/类型系统能力（MINOR），不是 1.5.x patch。
> **依据**：[LANG-59](../../../issues/lang/lang-59-import-alias-namespace-host.md) ·
> [LANG-60](../../../issues/lang/lang-60-mapping-host-type.md) ·
> [D-058](../../decisions/D-058.md) · [LANG-59 计划](../../planning/lang-59-import-alias.md) ·
> [LANG-60 计划](../../planning/lang-60-mapping-host-type.md)。
> **范围**：`import ... as` 覆盖所有可导入类型/静态映射名；
> `CharStr` 按静态 type class + 初始化式推断；不做运行时接口值。
> **版本位**：`1.6.0`（`MINOR = 6`），无兼容窗；不升 MAJOR。
> **Owner**：REQ（卡/验收）· ARCH（S0 设计）· DEV（S1–S4）· VERIFY（C1–C7）· REVIEW（签收）。

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-6`（`MINOR = 6` ↔ `v1.6.0`） |
| 目标 | alias 全名还原覆盖类型/静态映射名；`CharStr cs = "..."` 按 type class 推断具体宿主；C ABI 不变 |
| 范围 | S0–S5（§2）；只做 LANG-59/60 与 D-058 |
| 非目标 | 不做动态接口/fat pointer、异构容器、namespace/unit 别名、隐式泛型参数 |
| 交付物 | S0 设计；别名全名/种类；import 路径探测；`CharStr` 局部推断；测试/文档/ABI；`v1.6.0` |
| 任务清单 | §2（6 项，开卡冻结） |
| 退出判据 | C1–C7（§3，开卡冻结） |
| 依赖 | REF-3b T4 收口；D-058；LANG-59/60；`v1.5.0` 已 tag |
| 规范版本 | `1.18.0` |

## 1 入口与约束

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 决策 | D-058：`CharStr` 是静态 type class + 单态化，不是 alias/接口值 | 已签发（2026-12-09） |
| alias 模型 | alias 行存 `local -> target_source_full + kind`；使用点还原全名，复用现有解析 | 待 S0 冻结 |
| 类型 class | 首版只支持**局部变量 + 初始化式推断**；参数/返回值/容器需显式泛型或具体类型 | 待 S0 冻结 |
| C ABI | 推断后只暴露具体宿主；`CharStr` 不导出为 C 类型；不生成 struct/iface | 冻结 |
| 单写者 | 本 phase 与 REF-3b 串行；S1 起才写 `selfhost/` | 冻结 |
| 解冻 | REF-3b T4 收口后；S0 可先做只读设计 | 未解冻 |

## 2 任务

| 任务 | 目标窗口 | 交付 | 验收（verify） | effort | 状态 |
| --- | --- | --- | --- | --- | --- |
| S0 | 2027-02-08 ～ 02-09 | S0 设计：alias 目标全名/kind、import 两种路径探测、type class 推断边界；补 D-059（如需要） | `python3 tools/gates/phase_id.py .`；`python3 test/docs/check-docs.py`；ARCH/REQ 签收 | S | 待开工 |
| S1 | 2027-02-10 ～ 02-13 | import 路径 bug：`as` 不丢 unit/type 歧义；非类型目标固定诊断 | 红测：`Stdout as out` 不再报 `cannot resolve 'std/io'`；`Point as P` 不回归 | M | 待开工 |
| S2 | 2027-02-16 ～ 02-20 | alias 全名/kind：`AliasRow` 存 target 全名与 kind；`out.puts` 还原为 `std::io::Stdout.puts` | 红测 + `out.puts` 编译/运行；静态 trait/类型别名正负例 | M | 待开工 |
| S3 | 2027-02-23 ～ 02-27 | `CharStr` 局部推断：`CharStr cs = "..."` → `char *`；未初始化拒绝 | 红测：声明/赋值/方法/C 输出；`CharStr cs;` 固定诊断 | M | 待开工 |
| S4 | 2027-03-02 ～ 03-04 | 边界与文档：参数/返回值/容器拒绝或泛型；spec/tutorial/CHANGELOG；ABI/goldens | `check-ast`；goldens；`grep` 无 `CharStr` C struct | M | 待开工 |
| S5 | 2027-03-05 | 版本落点 `1.6.0`；roadmap/卡/编号账本；全量门禁 | `check-all`；seed 两轮；`g4-version` | S | 待开工 |

> S1/S2 属于 LANG-59；S3/S4 属于 LANG-60。S2 的 `out.puts` 依赖 S1 的路径修复。
> S3 只做局部变量；函数参数/返回值/容器首版拒绝，另立后续卡。

## 3 退出判据（C1–C7，二值）

| # | 判据 | 命令 | 通过条件 |
| --- | --- | --- | --- |
| C1 | `import ... as` 类型别名零回归 | 现有 `test/modules/alias`；新增 `Point as P` | rc=0；输出逐字不变 |
| C2 | 静态 trait 别名 | `import std::io::Stdout as out; out.puts("hi")` | rc=0；生成 C 不含 iface/vtable |
| C3 | 非类型/非法目标诊断 | `Stdout` 无 `as`；不存在目标；unit/type 歧义 | 固定文案，不再出现 `cannot resolve import 'std/io'` |
| C4 | `CharStr` 局部推断 | `CharStr cs = "some char"; cs.len()` | rc=0；生成 C 为 `char *cs`；无 struct |
| C5 | `CharStr` 边界 | `CharStr cs;`；`CharStr f(CharStr)`；`Vec<CharStr>` 异构 | 均固定诊断；同宿主 `Vec` 可展开 |
| C6 | 全量回归 | `bash selfhost/check-all.sh`；goldens；seed | 10 门绿；goldens 全绿；seed 两轮逐字节 |
| C7 | 版本/文档 | `CTC_VERSION "1.6.0"`；`check-docs`；`g4-version` | 四处一致；`v1.6.0` tag 后收口 |

## 4 不做什么

- 不做动态接口值、fat pointer、vtable；
- 不做 heterogeneous `Vec<CharStr>`；
- 不做未初始化 `CharStr` 推断；
- 不做 namespace/unit 别名（`import std::io as io` 另议）；
- 不做隐式泛型参数；
- 不改 C ABI、不新增 iface 布局；
- 不在本卡并入 REF-3b 或无关 fix。

## 5 开卡记录

- 2026-12-09：LANG-59/60 立项，D-058 签发。
- 2026-12-09：所有者确认按静态 type class 处理，不走 alias 运行时多态。
- 2026-12-09：开 `v1-PH-6` / `v1.6.0`；REF-3b T4 收口后解冻，S0 只读设计可先行。
