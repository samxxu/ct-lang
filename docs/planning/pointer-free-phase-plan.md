# 指针退场 phase 安排（v0.78–v0.82）

| 项 | 值 |
| --- | --- |
| 性质 | 需求与计划；本计划不代替卡面。v0-PH-79 已收口（v0.79.0），v0-PH-80–82 已开卡准备（施工入口未过）；不 bump |
| 日期 | 2026-11-20 |
| 依据 | [提案 v2](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/pointer-free-v2.md)、[D-011](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-011.md)、[battle pointer-free-1](../../battle/pointer-free-1/verdict.md) |
| 门槛 | J-6 证据（P-7.1a/P-7.1b/P-7.2/P-7.3）、J-7 成本、J-8 依赖；各卡按自己的入口收窄/等待 |
| 版本规则 | `phase = MINOR`；v0-PH-78 → v0.78.0，依此类推，无偏移表 |

## 0. 原则

1. 一轮一张卡；J-6 证据通过后才开第一张正式卡。
2. `S2` 与 `S3` 无技术依赖，可并行准备；按单卡纪律先开 S2。
3. `S5` 依赖 S3 与句柄协议；`S1` 依赖 S5 的句柄协议，放最后。
4. `S4` 函子并入 `v1-PH-2` S3（2026-11-25 改判），不占 v0 phase。
5. 每个 phase 独立红/绿、独立回滚；S5 分 S5a/S5b，不能整体单回滚。
6. **并行准备、串行施工**：同一时刻只有一张卡处于施工态；其余卡可开卡做证据/设计/夹具，
   但施工入口未过前不得落实现代码。

## 1. phase 表

| phase | 主题 | 版本 | 入口证据 | 退出判据 | 回滚 |
| --- | --- | --- | --- | --- | --- |
| **v0-PH-78** | S2 `ref` / `out` 参数（[卡](../phases/v0-PH-78/card.md)） | v0.78.0 | P-7.1a + P-7.1b 原型（`j6-evidence/ref_out`）；不要求 P-7.2/P-7.3 | 附录 A.5 全绿；调用点 lvalue 硬错；`out` 每条路径赋值（L1）在 `ct build` 默认硬错；类型负例；S2b 方法/trait；ASan 无泄漏 | 单卡回滚，去掉标注与指针发射 |
| **v0-PH-79** | S3 切片 `T[]`（[卡](../phases/v0-PH-79/card.md)） | v0.79.0 | P-7.2 原型（25/25、10/10 放置；已在 `ca3354a5` 重放）；不要求 J-6 全量；v0-PH-78 收口 | 附录 A.4 全绿；`T[]` 唯一拼写；`T a[]` 迁移；`s[i]` 带检查 place、越界 trap；`get` 软访问；`const T[]` 只读 | 单卡回滚；数组仍走 C |
| **v0-PH-80** | S5 `String` / `Str`（[卡](../phases/v0-PH-80/card.md)） | v0.80.0 | P-7.3 最小切片 + D-013 修订后的 P-7.4 子集；S3 收口 | 附录 A.3/A.6 全绿；UTF-8/UTF-16 双类型；L1 字面量；`.data`/`cstr`；U16 核心方法；std 消费者迁移 dry-run | S5a 内建层 + 旧 `Str` 并存；S5b 删旧 + 外部迁移；S5b 前不可整体回滚 |
| **v0-PH-81** | S1 `Box<T>` + `new`（[卡](../phases/v0-PH-81/card.md)） | v0.81.0 | P-7.5；S5 句柄协议收口 | 附录 A.2/A.3 相关项；`new` 仅具名 struct；共享 refs 头；借用视图/失效检测；旧 golden 不变 | 单卡回滚；`new` 与 Box 同退 |
| **v0-PH-82** | 泄漏防护（[卡](../phases/v0-PH-82/card.md)，非指针退场本体） | v0.82.0 | v0-PH-81 收口 + [D-012](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-012.md)；`Box<T>` 已落地 | `leaks` 两档；`Box` 字段直接环告警；树模式文档；E82-1…8 | 单卡回滚；`--debug-leaks` 语义不变 |

> v0-PH-78 已收口（v0.78.0 / fix v0.78.1），v0-PH-79 已收口（v0.79.0，入口只要求 P-7.2 原型）；
> v0-PH-80/81/82 已收口（v0.80.4 / v0.81.0 / v0.82.0）；施工串行：P-7.5 + v0-PH-80 → v0-PH-81 → v0-PH-82。
> J-6 全量仍未过；准备态不得落实现代码。
> J-6 进度（2026-11-20 更新）：P-7.1a/P-7.1b 已用临时工作树原型验证；P-7.2 最小垂直原型 16/16（A.4 放置矩阵 4/10，字段/全局/泛型实参/数组元素已硬错，其余 6 类未覆盖）；P-7.3 最小垂直切片 16/16（A.3.1/A.3.3 过，A.3.2 部分）。证据见 `docs/planning/j6-evidence/p72|p73/`（含 patch 与原始输出）。P-7.2 已补到 A.4 放置矩阵 10/10（Box 仅放置硬错，存储语义随 v0-PH-81）。**P-7.1a/P-7.1b + P-7.2 + P-7.3 原型包已齐**；J-6 全量仍缺 P-1…P-6 正式证据包（语料/语法/ABI/逃逸/所有权/跨仓），v0-PH-78 卡只要求 P-7.1a/P-7.1b，已满足。

## 2. 依赖与顺序

```text
J-6 证据（P-7.1a / P-7.1b ∥ P-7.2 → P-7.3 S5 最小）
        ↓
v0-PH-78 S2 ──┐
v0-PH-79 S3 ──┴→ v0-PH-80 S5（S5a → S5b）→ v0-PH-81 S1 → v0-PH-82 泄漏防护 → v1.0 → v1.1
```

- S2 / S3 零互赖；单卡纪律下先 S2，S3 紧随。
- S5 依赖 S3 的切片表示 + 句柄协议；S1 依赖 S5 验证过的句柄协议。
- S4 函子：并入 `v1-PH-2` S3（2026-11-25 改判），不进本表。
- v1.0 范围仍为 AST-only 收口，只顺延发布，不塞语言特性；v1.1 继续行为保持 + A strict。

## 3. 入口门槛（J-6/J-7/J-8）

| 门槛 | 内容 | 状态 |
| --- | --- | --- |
| J-6 | P-7.1a 自由函数全量、P-7.1b 方法/trait 原型、P-7.2 S3 全量、P-7.3 S5 最小垂直切片；可编译可运行并通过负例 | 未过：P-7.1a/P-7.1b/P-7.2/P-7.3 原型均已落库（`j6-evidence/`）；全量仍缺 P-1…P-6 正式证据包 |
| J-7 | 成本表：编译器/ std/测试/迁移/性能/工时；已知 649/494/36/2 | 未过 |
| J-8 | 依赖图无环；S5a/S5b 分期；外部迁移清单 | 部分成立 |

## 4. 每相验收要点

### v0-PH-78 S2 `ref` / `out`

- `ref`/`out` 上下文关键字，仅形参表生效；
- 签名发射 `T *`，函数体内 `(*name)`，调用点自动 `&`；
- 调用点 lvalue 白名单：变量、字段、`*p`、数组/切片/Vec/Map 元素；字面量/表达式/调用结果/cast 硬错；
- `out` 调用方初始化：trivial 可未初始化；owning 必须已初始化；借用可未初始化；
- `out` 每条退出路径赋值：L1（顺序 + if/else 精确；循环/switch/goto 保守），`ct build` 默认硬错；
- 类型匹配负例；ASan 无泄漏/悬挂。

### v0-PH-79 S3 切片

- `T[]` 唯一切片拼写；`T a[]` 仅无初始化器/形参废弃；`T a[] = {...}` 保留为推断长度数组；
- 切片 place：`s[i]` 读/写/借用作用于底层；越界 trap；`get` 软访问；
- `T[]` 可写、`const T[]` 只读；`String`/`U16String` 不可写；
- 四位置白名单：字段/全局/接口/Box/Option/Result/容器/数组元素/泛型实参/闭包捕获硬错；
- 返回局部数组/局部 owning 视图的 lint。

### v0-PH-80 S5 `String` / `Str`

- `String`/`Str` UTF-8；`U16String`/`U16Str` UTF-16，只走工厂；
- `String` 字面量 L1 immortal；`String` 不可变，内容变化返回新值；
- `.data` 只读、不保证 NUL；`cstr()` 是 C 边界出口；
- UTF-8 用户接口码点下标，`byte_*` 字节级；`String[i]` 单码点只读 `Str`；
- U16 核心 JS 方法集（snake_case）；`match`/locale/normalize 走包 + shim；
- S5a 内建层 + 旧 `Str` 限定名并存；S5b 删旧 + std/消费者迁移 + 文档三处同步。

### v0-PH-81 S1 `Box<T>` + `new`（✅ v0.81.0）

- `Box<T>` 共用 refs 头与静态 release；借用视图/失效检测复用 Vec；
- `new` 完全关键字；只接受具名 struct；`new String`/数组/容器硬错；
- 引用环作者责任；`--debug-leaks` 只报未配对计数；
- 旧 golden 不变；`new` 与 Box 同退。

### v0-PH-82 泄漏防护（✅ v0.82.0）

- `ct.pkg` 窄键 `leaks = warn|error`：error 升级现有 leak 诊断与直接环告警，build/compile 失败；
- `Box<X>` 字段直接环（限深 3、同环去重、`ct check` 报被抑制点）；
- `/* ct: allow-cycle */` 必须与 struct 同行；树模式见 patterns §5；
- 非目标：运行期环检测、GC/weak、容器/泛型/typedef 间接环；`--debug-leaks` 契约不变。

## 5. 版本与发布

| 事件 | 版本 | 说明 |
| --- | --- | --- |
| v0-PH-78 收口 | v0.78.0 | S2 |
| v0-PH-79 收口 | v0.79.0 | S3 |
| v0-PH-80 收口 | v0.80.0 | S5（S5a/S5b 同一 MINOR，不单独 bump） |
| v0-PH-81 收口 | v0.81.0 | S1 |
| v0-PH-82 收口 | v0.82.0 | 泄漏防护（`leaks` + 直接环告警 + 树模式；[D-012](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-012.md)） |
| v1.0 | v1.0.0 | AST-only 收口，顺延到 v0-PH-82 后 |
| v1.1 | v1.1.0 | 语法现代化 + A strict（Wave 2 函子不在 v1.1 内） |
| v1.2 | v1.2.0（拟） | Wave 2 函子并入 [`v1-PH-2` S3](../phases/v1-PH-2/card.md)；2026-11-25 所有者裁定不单开 phase |

- 不引入 `version-minor-offset`；不按 phase 号猜 MINOR；
- S5a/S5b 是同一 phase 的 stage，不换号、不单独 bump；
- 已发布 tag 不回改。

## 6. 不做什么

- 本计划不代替 phase 卡；卡面另立且保持「规划中」；不改源码、不 bump；
- 不把 S4 函子塞进 v0；
- 不把 `match`/locale/normalize 塞进编译器；
- 不承诺运行期环检测/全量借用检查/线程安全类型系统；
- 不用跨过程分析替代 J-4a/J-4b 的契约。

## 7. v2 → phase 卡追溯矩阵

| v2 内容 | 归属 | 状态 |
| --- | --- | --- |
| §2.1 切片 `T[]`、四位置白名单、`s[i]` place、`const T[]` | v0-PH-79 / S3 | 已落卡 |
| 附录 C：`T a[] = {...}` 数组、`T[]` 唯一 | v0-PH-79 / S3b | 已落卡 |
| §2.2 `ref/out`、lvalue、`out` 初始化/L1 | v0-PH-78 / S2a/S2b | 已落卡 + battle s2-scope-1 |
| §3 `String/Str`、L1 字面量、UTF-8/UTF-16、不可变 | v0-PH-80 / S5a/S5b | 已落卡 |
| 附录 C：UTF-16 核心方法 + shim 扩展 | v0-PH-80 / S5b | 已落卡 |
| §4 `Box<T>` + `new`、共享句柄协议 | v0-PH-81 / S1 | 已落卡 |
| §3 函子 `(A,B)=>R` | v1.1+ / Wave 2 | 明确不占 v0 |
| C 数组 `T[N]` / C 下标 | C 机制 | 不纳入本提案 |
| J-6/J-7/J-8 | 门槛 | 未过，不落卡 |

## 8. 卡面就绪检查

| 卡 | 范围/非目标 | 入口 | 退出判据 | 回滚 | 依赖/风险 | 结论 |
| --- | --- | --- | --- | --- | --- | --- |
| v0-PH-78 | ✅ | ✅ P-7.1a/b | ✅ E78-1…6 | ✅ 单卡 | ✅ | 敲定 |
| v0-PH-79 | ✅ | ✅ P-7.2 | ✅ E79-1…6 | ✅ 单卡 | ✅ | 敲定 |
| v0-PH-80 | ✅ | ✅ P-7.3/P-7.4 | ✅ E80-1…8 | ✅ S5a/S5b | ✅ | 敲定 |
| v0-PH-81 | ✅ | ✅ P-7.5 | ✅ E81-1…6 | ✅ 单卡 | ✅ | 敲定 |

> v0-PH-78 已收口（完成）；v0-PH-79 已收口（完成，v0.79.0）；v0-PH-80–82 已开卡（准备，施工入口未过）。
