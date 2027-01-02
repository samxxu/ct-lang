# Antigravity 源码审计评估（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity 基于 `v1.7.0` 源码与实跑的修订评估 |
| 结论 | 源码依据明显增强；可作为正式审计输入，但不能整份转 issue |
| 处置 | 确认项 issue；设计取舍登记；未证明项要求补证 |
| 性质 | 只读评估；不改代码、不 bump |

## 1 确认的高价值项

| ID | 发现 | 分类 | 处置 |
| --- | --- | --- | --- |
| A-0 | 普通局部 struct 的 owning 字段不释放；`use Drop` 生成空 Drop 且不调用 | **确认缺陷** | [SH-156](../../issues/selfhost/sh156-struct-drop-not-called.md) |
| A-1 | `ct_str_live` 非原子全局计数；独立 String 跨线程也竞争 | 确认缺陷 | [SH-153](../../issues/selfhost/sh153-str-live-data-race.md) |
| A-2 | `46_result_try` 只 release `bad` 不 release `ok` | 待复现 | [TEST-35](../../issues/testing/test35-result-release-asymmetry.md) |
| A-3 | `$` 标识符、`__attribute__` 与严格 C99 口径冲突 | 确认口径问题 | [LANG-65](../../issues/lang/lang-65-dollar-identifiers-portability.md) |
| A-4 | `system/popen` 调外部工具，存在命令注入面 | 安全审计 | [SH-154](../../issues/selfhost/sh154-shell-command-injection-audit.md) |
| A-5 | OOM 行为不一致：abort/0/空句柄 | 设计债 | [SH-155](../../issues/selfhost/sh155-oom-policy.md) |
| A-6 | LIR 只覆盖子集，双后端并存 | 架构债 | 登记 REF-3c/后续 |
| A-7 | 语义层用 interned C 类型字符串 | 架构债 | 登记 REF-3c/后续 |
| A-8 | 3,607 `#define`、143 static 全局、56 哑 struct | 架构债 | 登记 REF-3c/后续 |
| A-9 | `selfhost` 自己 `c-boundary=allow`，333 include/793 malloc | 边界事实 | 纳入 C 边界审计 |
| A-10 | `Map` O(N)、`Result` 平铺 | 设计取舍/性能 | 需 benchmark，不直接判错 |

## 2 需要补证/降级

- **A-2 不等于已证泄漏**：示例 payload 是 immortal `Str`，只能证明 release 调用不对称；需 heap `String` 夹具。
- **“C99/C11 干净”** 只对选定样例成立；`$`/`__attribute__` 说明全量不可移植。
- **`Vec.get` 越界返回零值**是定义行为，不是越界读；可批评语义，不可称内存不安全。
- **`Map` O(N)/`Result` 平铺**是设计取舍，需 K=4/64/1024 benchmark 与布局数据。
- **“零外部依赖”** 应改为“无外部 Ct 编译器依赖”；仍有 cc/git/libc。
- **56 哑 struct、3,607 defines** 计数需脚本复跑，未复跑前标 `reported`。

## 3 不采纳为缺陷

- `Str` 不能放 struct 字段：语言设计边界；
- 单 unit impl/600 行上限：设计约束；
- `Vec.get` 零值：定义行为；
- `Result` 平铺：布局取舍；
- `Map` 线性扫描：小 K 可能合理。

## 4 处置顺序

1. SH-156：struct owning 字段泄漏（最高优先）；
2. SH-153：数据竞争；
2. TEST-35：Result release 夹具，确认是否泄漏；
3. SH-154：shell 命令注入审计；
4. LANG-65：C99/`$` 口径；
5. SH-155：OOM 策略；
6. A-6–A-8：并入 REF-3c/后续架构债。

## 5 结论

> 评估找到了真实的数据竞争、释放不对称、可移植性口径和命令注入面；
> 但把设计取舍、未复现推断与确认缺陷混在一起。
>
> 入库按四类处理；不把“看起来差”直接升级为 P1。

## 6 关联

- [Antigravity 第一次评估处置](2026-12-11-antigravity-disposition.md)
- [Antigravity 审计提示词](antigravity-audit-prompts.md)
- [BOOT-C-QUALITY](https://github.com/samxxu/ct-governance/blob/main/docs/planning/boot-c-quality.md)
- [ABI-AUDIT](https://github.com/samxxu/ct-governance/blob/main/docs/planning/abi-c-audit.md)
