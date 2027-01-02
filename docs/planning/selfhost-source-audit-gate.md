# selfhost 源码审计门禁方案

| 项 | 值 |
| --- | --- |
| 状态 | **决策已签（D-068–D-076）；S0 已提前完成 2026-12-17（D-42）；数据补齐完成** |
| 目标 | 阻止“Ct 外壳、C 风格”的新代码；存量只降不升；优先使用 Ct 已有语言特性 |
| 范围 | [D-068](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-068.md)：只审 `selfhost/ct-ast/**/*.ct` / `*.h.ct`；`lib/core` 另阶段 |
| 挂靠 | G1（`g1-source-audit`），不新增门禁编号 |
| 现有基础 | `free_fn_check` + `type_level_check` 已在 G1 |
| 特性对照 | [特性审计覆盖矩阵](../reviews/2026-12-10-source-audit-feature-coverage.md)：多数 Ct 特性尚无审计项 |
| 自动化 | [源码审计自动化](source-audit-automation.md)：AST 规则 + 置信度 + 豁免，人工只审告警 |
| 事实源 | [D-069](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-069.md)：`ct audit --json`；规则在外部分析器 |
| JSON 粒度 | [D-070](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-070.md)：schema v1，选中节点 |
| baseline/豁免 | [D-071](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-071.md)：unit+规则计数；REV 批 90 天豁免 |
| 规则升级 | [D-072](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-072.md)：2 phase、FP<5% 才升 H |
| 门禁执行 | [D-074](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-074.md)：挂 G1，全量 facts + diff，H 阻断/W 报告 |
| 实施顺序 | [D-075](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-075.md)：S0 spike → S1 facts → H → W → R → G1 |
| 小决策 | [D-076](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-076.md)：CLI/S0 unit/H3-H4/baseline/人工残余/core 阶段 |
| 当前基线 | 79 行为类型 / 0 type-level 债；1425 legacy 自由函数；147 `g_*`；793 malloc/free；309 goto；105 switch |

## 1 为什么现有门禁不够

- `free_fn_check` 只按 unit 数“未标 `ct-free:` 的自由函数”，可用 `pure`/`factory` 标签绕过；
- `type_level_check` 只证明“行为类型有方法、无自由实例/工厂”，不检查新代码是否继续用 C 风格；
- 没有 `g_*`、手动 malloc/free、goto、空壳对象、C switch 的棘轮；
- 没有“新代码是否使用 ADT/match/own/trait/generic/map/closure”的报告。

结论：需要 **type-level 契约 + 新代码源码审计 + 人工特性复核** 三层。

## 2 三层门禁

### A. 类型所有权（已有，保留）

`type_level_check`：

- 每个 behavior type 有方法；
- 同模块无自由实例/自由工厂；
- 例外只允许 `ffi/entry/callback/abi/generated/test`；
- `ct-free: pure/factory` 不再豁免；
- baseline 只降不升。

### B. 新代码源码审计（新增，自动）

新增 `tools/gates/source_audit.py`，挂 `g1-source-audit`：

对 **新增/修改行** 和 **unit 级计数** 做棘轮：

| 指标 | 新代码规则 | 存量 |
| --- | --- | --- |
| 未标 `ct-free:` 的自由函数 | 红 | baseline 只降 |
| `ct-free: pure/factory` | 新代码禁止 | 旧标签 grandfather |
| 空壳 `struct X { int unused; }` | 红 | baseline |
| 可变 `g_*` 全局 | 红（常量/生成物例外） | baseline |
| 手动 `malloc/calloc/realloc/free` | 红（allocator/core/shim 例外） | baseline |
| `goto` 清理 | 红（生成代码/状态机例外） | baseline |
| `switch` 用于 ADT 分派 | 警告，人工复核 | 报告 |
| `void *` + 函数指针业务分发 | 警告，人工复核 | 报告 |

例外登记：

```text
path<TAB>function<TAB>category<TAB>reason
```

`category` 只允许 `entry|callback|ffi|abi|generated|test|allocator|state_machine`；
`pure/factory` 不再作为新代码例外。

### C. 特性使用复核（人工，phase 收口）

每 phase 抽 5–10 个改动 unit，按清单复核：

- 行为是否落在类型方法上；
- 多分支/变体是否优先 `match`；
- 资源是否用 `own`/`Drop`/`defer`/`errdefer`；
- 多态是否用 trait/generic/type class；
- C 边界是否走 `.m.ct`/shim；
- 是否有“空壳对象/上帝函数”。

不要求每个 unit 用所有特性；只判断“该用的地方是否用了”。

### D. feature_usage 报告与等价警告（补充）

- 按 unit 统计 Ct 正向特性使用：trait/impl、`::`、ADT/match、`own`/Drop、defer/errdefer/`?`、generic/typeclass、closure、map/shim、`?.`/`$`/`into`/`loop`/`foreach`、String/Str/Vec/Map/Box；
- 先报告、不硬红，用于人工复核与趋势；
- 新增 C 风格等价 warning：tag+switch/if、goto、malloc/free、`void*`+fnptr、手动错误码、`char*`+len、手写下标循环、手写判空；
- 稳定后再逐项评估升硬门禁。

## 3 新增代码的硬规则

1. 新 behavior type 必须有方法；无自由实例/工厂。
2. 新顶层函数必须标 `ct-free: entry|callback|ffi|abi|generated|test|allocator|state_machine`；`pure/factory` 不再接受。
3. 新可变 `g_*` 全局默认红。
4. 新手动 malloc/free 默认红；用 `own`/`Arena`/allocator shim。
5. 新 `goto` 清理默认红；用 `defer`/`errdefer`/`?`。
6. 新空壳 `int unused` 对象红。
7. `switch` 分派 ADT 只警告；人工复核是否应改 `match`。

## 4 基线与棘轮

- 首次运行冻结 baseline：
  - 1425 free functions；
  - 147 `g_*`；
  - 793 malloc/free；
  - 309 goto；
  - 105 switch；
- 只允许下降；新增即红；
- 每 phase 目标：至少下降 **5%**（可调），由 REQ 在 phase 卡写死；
- 不允许用 `--write-baseline` 抬高；抬升必须走 decision + 用户签字。

## 5 实施安排

| 阶段 | 日期 | 交付 | 验收 |
| --- | --- | --- | --- |
| S0 | 12-15 ～ 12-16 | 方案签收；指标定义 | REQ/ARCH 签收 |
| S1 | 12-22 ～ 12-24 | `source_audit.py` + baseline + selftest | 5 条负例红；现有树绿 |
| S2 | 12-29 ～ 12-31 | 挂 `g1-source-audit`；CI 报告 | 新代码样例红/绿 |
| S3 | 下一 phase | 5–10 unit 人工复核；下降目标 | 复核记录 + 基线下降 |

> 与 TEST-33（12-15～19）不冲突：S0 只写文档；S1 才动 tools。
> 不占 phase、不 bump、不改编译器语义。

## 6 不做什么

- 不要求一次性清掉 1425 个旧自由函数；
- 不把“用了 match/closure”当硬性每文件要求；
- 不用主观评分做硬门禁；
- 不把 ABI/entry/callback/ffi/generated/test 误判为 C 风格；
- 不新增门禁编号。

## 7 结论

> **用“type-level 契约 + 新代码源码审计 + 人工特性复核”三层，挂在 G1。**
>
> 新代码不能再靠 `pure/factory` 或自由函数绕过；存量只降不升；特性使用由人工复核补自动化判不了的部分。
