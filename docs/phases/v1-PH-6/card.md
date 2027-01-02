---
phase-id: v1-PH-6
version-minor: 6
---

# v1-PH-6 — v1.6.0：import alias + static type class

> **状态：S0–S5 完成（2026-12-10）；C1–C7 见 §6；tag `v1.6.0` → `b56b373bb`。**
> **性质**：新名称解析/类型系统能力（MINOR），不是 1.5.x patch。
> **依据**：[LANG-59](../../../issues/lang/lang-59-import-alias-namespace-host.md) ·
> [LANG-60](../../../issues/lang/lang-60-mapping-host-type.md) ·
> [D-058](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-058.md) · [LANG-59 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/lang-59-import-alias.md) ·
> [LANG-60 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/lang-60-mapping-host-type.md)。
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
| alias 模型 | alias 行存 `local -> target_source_full + kind`；使用点还原全名，复用现有解析 | 已冻结（S0） |
| 类型 class | 首版只支持**局部变量 + 初始化式推断**；参数/返回值/容器需显式泛型或具体类型 | 已冻结（S0） |
| C ABI | 推断后只暴露具体宿主；`CharStr` 不导出为 C 类型；不生成 struct/iface | 冻结 |
| 单写者 | 本 phase 与 REF-3b 串行；S1 起才写 `selfhost/` | 冻结 |
| 解冻 | REF-3b T4 收口后；S0 只读设计 | 已解冻（已完成） |

## 2 任务

| 任务 | 目标窗口 | 交付 | 验收（verify） | effort | 状态 |
| --- | --- | --- | --- | --- | --- |
| S0 | 2027-02-08 ～ 02-09 | S0 设计：alias 目标全名/kind、import 两种路径探测、type class 推断边界；补 D-059（如需要） | `python3 tools/gates/phase_id.py .`；`python3 test/docs/check-docs.py`；ARCH/REQ 签收 | S | 已完成 |
| S1 | 2027-02-10 ～ 02-13 | import 路径 bug：`as` 不丢 unit/type 歧义；非类型目标固定诊断 | 红测：`Stdout as out` 不再报 `cannot resolve 'std/io'`；`Point as P` 不回归 | M | 已完成 |
| S2 | 2027-02-16 ～ 02-20 | alias 全名/kind：`AliasRow` 存 target 全名与 kind；`out.puts` 还原为 `std::io::Stdout.puts` | 红测 + `out.puts` 编译/运行；静态 trait/类型别名正负例 | M | 已完成 |
| S3 | 2027-02-23 ～ 02-27 | `CharStr` 局部推断：`CharStr cs = "..."` → `char *`；未初始化拒绝 | 红测：声明/赋值/方法/C 输出；`CharStr cs;` 固定诊断 | M | 已完成 |
| S4 | 2027-03-02 ～ 03-04 | 边界与文档：参数/返回值/容器拒绝或泛型；spec/tutorial/CHANGELOG；ABI/goldens | `check-ast`；goldens；`grep` 无 `CharStr` C struct | M | 已完成 |
| S5 | 2027-03-05 | 版本落点 `1.6.0`；roadmap/卡/编号账本；全量门禁 | `check-all`；seed 两轮；`g4-version` | S | 已完成 |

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

## 6 收口记录（S5，2026-12-10）

### 6.1 阶段提交（先红后绿，独立提交）

| 阶段 | 红（test） | 绿（feat） | seed 再生 | 验收 |
| --- | --- | --- | --- | --- |
| S0 | —（`no-test:` 纯文档设计） | `c1d86fe99` | — | `phase_id.py` + `check-docs` |
| S1 | `264e5c84e` | `c83ef152a` | `81dd43c14` | `p160_alias.sh` S1 7/7 |
| S2 | `0728d395c` | `b261d39cb` | `6294d12a5` | `p160_alias.sh` 13/13 |
| S3 | `888e7602e`（含 S4 边界守门） | `da0841ae2` | `ecda89152` | `p160_charstr.sh` 11/11 |
| S4 | 同上（参数/返回/容器为基线即绿守门断言） | `cf3024848` | — | goldens 33/33；生成 C 无 `CharStr` |
| S5 | —（收口提交，版本随收口） | 收口提交 | 收口提交 | `check-all` 10 门；`g0/g1/g2/g5/g6/g8/g9`；seed 两轮 |

红证（`baseline` + 原始输出）见 [LANG-59](../../../issues/lang/lang-59-import-alias-namespace-host.md) §7/§8 与
[LANG-60](../../../issues/lang/lang-60-mapping-host-type.md) §7；baseline 分别是 `d523683ac`（S1）、
`81dd43c14`（S2）、`6294d12a5`（S3）。

### 6.2 退出判据 C1–C7

| # | 判据 | 命令 | 结果 |
| --- | --- | --- | --- |
| C1 | 类型别名零回归 | `bash test/ast/p160_alias.sh`（前两条）+ 既有 `test/modules/alias` | rc=0；`Point as P` 与 `app::model` 单元 import 逐字不变 |
| C2 | 静态 trait 别名 | `p160_alias.sh` S2 三条 | rc=0；发射 `puts(("hi"))`，无 `iface`/`vtable`/`_vtbl` |
| C3 | 非类型/非法目标固定诊断 | `p160_alias.sh` 缺路径 / 歧义 / 函数目标 / 无 host / 无方法 | 固定文案；不再出现 `cannot resolve import 'std/io'` |
| C4 | `CharStr` 局部推断 | `bash test/ast/p160_charstr.sh` S3 六条 | rc=0；发射 `char * cs = "some char";`；无 struct/iface/vtable |
| C5 | `CharStr` 边界 | 同上 S4 四条 | `CharStr cs;`、参数、返回值、`Vec<CharStr>` 均固定诊断；同宿主 `Vec` 不回归 |
| C6 | 全量回归 | `bash selfhost/check-all.sh`；`check-goldens-ast.sh`；`check-seed.sh` | 10 门全绿；goldens 33/33；seed 两轮逐字节 |
| C7 | 版本/文档 | `CTC_VERSION`；`check-docs`；`g4-version` 手工核对 | `1.6.0` 落点四处一致（`selfhost/ct-ast/main.ct`、`README.md`、`docs/README.md`、`AGENTS.md`）；`install.sh` 默认 ref 同步；tag `v1.6.0` → `b56b373bb` 已创建 |

### 6.3 未消解清单（收口清点）

主规范「未消解清单」1 条（C-6：降级偏离的收敛方式三选一），本 phase 不新增、不涉及。

### 6.4 未完成 / 偏离

- `v1.6.0` tag 已创建（`b56b373bb`）；push 状态不在本卡声明。
- 参数/返回值/字段/容器的 type class **泛型物化**不在本卡（§4 非目标），另立后续卡。
- 无新增 `deviation:`。
