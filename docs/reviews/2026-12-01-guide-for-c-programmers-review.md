# ct-lang `guide-for-c-programmers.md` 评审报告

| 项 | 值 |
| --- | --- |
| 基线 | `5009c593`；`docs/guide-for-c-programmers.md`（577 行，评审时 git 无改动） |
| 日期 | 2026-12-01 |
| 席位 | REV（文档评审；只读，未改代码） |
| 对象 | C 程序员心智模型、String/Str、ADT/match、性能、迁移边界、C 互操作 |
| 方法 | 独立评审单元通读 + REV 逐项复核；从工作区源码构建编译器实跑片段；`test/docs/check-docs.py` 全量校验 |
| 环境 | macOS 27.2 / arm64；Apple clang 21.0.0；`ct v1.2.0` |
| 结论 | **不建议按现状合并**：P1 × 6、P2 × 5、P3 × 2；§4 ADT 与 §3/§7 的“编译器会拦什么”需重写 |
| 产物 | 本报告；构建与运行产物在 `/tmp/ctguide/`（未入库） |

> 本报告只记录评审结论与复现证据，不包含代码或文档修改；评审期间未执行 `git add` / `commit`。

## 1. 结论摘要

1. §4 ADT 内部自相矛盾且与 spec 相反：同一节既写“构造 retain、作用域出口释放”，又写“构造不 retain、当 move 语义用、无 Drop glue”。后者会直接教读者写出悬垂 / 双释放。
2. §3 有一处事实错误：`"x".to_string()` 被写成非法，实际合法且本文 §5 自己推荐。
3. §7“残余风险清单”漏掉 `print` 格式串与公开不安全构造器，与安全评审结论不一致。
4. §2 声称字段临时视图会被 warning 拦住，实测只有直接 `String` 临时量会；这是安全承诺过度。
5. 结构、C 类比、链接与文档门禁均正常（`check-docs` 全绿）。

## 2. 发现

| ID | 级别 | 位置 | 证据 | 建议 |
| --- | --- | --- | --- | --- |
| G1 | **P1** | [`L212`](../guide-for-c-programmers.md#L212)、[`L497`](../guide-for-c-programmers.md#L497) | 两处称 ADT 负载可编译；同文 [`L513`](../guide-for-c-programmers.md#L513) 与 [spec §4.73](../language-spec.md) 明确“裸 `Str` payload 声明即硬错” | 三处统一改为“裸 `Str` payload 硬错，存 `String`、用时 `as_str()`” |
| G2 | **P1** | [`L392-395`](../guide-for-c-programmers.md#L392-L395) | 写“构造 `Msg.Text(x)` 不会 retain；当 move 语义用；`body.release()` 后原 `x` 悬垂”。与同文 [`L376-378`](../guide-for-c-programmers.md#L376-L378) 及 [spec §4.73](../language-spec.md) 相反：构造 / 拷贝 / 按值实参 / 绑定均 retain，作用域出口释放 | 删掉“move 语义”整段，改为“浅共享 + 编译器 retain/release；显式 release 后原句柄仍有效（绑定各持一份）” |
| G3 | **P1** | [`L231`](../guide-for-c-programmers.md#L231)、[`L555`](../guide-for-c-programmers.md#L555) | 称“ADT payload 本轮不生成 Drop glue”“ADT 负载仍需你收尾”；[spec §4.73](../language-spec.md) 明确由生成的 `<T>_retain/_release` 在作用域出口释放 | 删掉两处，改为“ADT owning payload 自动 release 一次” |
| G4 | **P1** | [`L528-530`](../guide-for-c-programmers.md#L528-L530) | 矩阵写“存入普通字段 / 全局 = 硬错”，与 [`L494`](../guide-for-c-programmers.md#L494)“全局/static 可编译，只是视图”直接冲突；评审单元实测全局 `Str g = "hello"` 可编译运行 | 改为“字段硬错；全局/static 可编译但只是视图” |
| G5 | **P1** | [`L296-299`](../guide-for-c-programmers.md#L296-L299) | 称 `"x".to_string()` 是错的；tutorial §22.2 明确字面量按 `Str` 物化，同文 [`L433`](../guide-for-c-programmers.md#L433) 也推荐该写法；评审单元实测可编译输出 | 删除“仍然是错的”，改为“字面量先物化为 `Str`，`to_string()` 得到独立副本” |
| G6 | **P1** | [`L328-331`](../guide-for-c-programmers.md#L328-L331) | 称 `make_person().name.as_str()`（字段临时量）从 v0.88.2 起有 warning；评审单元实测 `ct build` / `ct check` 均 0 告警，只有 `make().as_str()`（直接 `String` 临时量）才告警 | 如实写“字段临时量尚未覆盖”，或补 lint 后再声称；§7.1 矩阵同步 |
| G7 | P2 | [`L157`](../guide-for-c-programmers.md#L157)、[`L503-516`](../guide-for-c-programmers.md#L503-L516) | 示例 `Msg.Text("100% done")` + `body.println()` 把载荷当 C 格式串，实测输出乱码；§7 未列 `print` / `%n`，也未提 `ct_str_view`、`Vec::from` 等公开不安全构造器 | §7 增两行；示例改 `.write()` / `puts()`，或只用常量格式串 |
| G8 | P2 | [`L483`](../guide-for-c-programmers.md#L483) | 写 `test/run.sh` 165 个程序；实测该脚本 `4 passed`，165 属 `test/pkg/run.sh` | 更正脚本与计数 |
| G9 | P2 | [`L310-316`](../guide-for-c-programmers.md#L310-L316) | 本地 `Config{String} use Drop` 实测 live 计数不降，生成的 `Config_Drop_drop` 未被调用；文中易被读成“本地值自动 drop” | 明说局部值仍需显式 `release()`；胶水只在宿主被 drop/delete 时执行 |
| G10 | P2 | [`L252`](../guide-for-c-programmers.md#L252) | `"42".to_int()` 在 `ct compile` 报 `no method`，仅 `ct build` 可用（CharStr 方法需 build 模式） | 注明模式差异，或示例改用 `ct build` |
| G11 | P2 | [`L530`](../guide-for-c-programmers.md#L530) | “LANG-22 规划 warn”已过时：v1.2 实测 `Vec<Str>` / `Option<Str>` 已 warning，ADT payload 为硬错 | 改为“已实现；ADT 为硬错” |
| G12 | P3 | [`L529`](../guide-for-c-programmers.md#L529) | 证据列 `test/ast/p79_places.sh` 只覆盖 `T[]` 全局，`p81_box/neg_*` 是 Box 用例，均不覆盖 `Str` 全局 / `Vec<Str>` | 换 `lang22_str_store.sh` 或补探针 |
| G13 | P3 | [`L181`](../guide-for-c-programmers.md#L181)、[`L402`](../guide-for-c-programmers.md#L402) | “指针圈禁在边界”不准确：strict 允许本单元 `.shim.h` 的 include，指针在任何 `.ct` 都合法；“拷贝 `{ptr,len}` 零成本”仍是两次字拷贝 | 加“除本单元 shim 外”；改“无分配 / 常数大小” |

## 3. 已验证无误

- §1.1 的 `greet` / `sum` / `inc` / `Box<Point>` / `match` 片段均可编译运行；examples 50–53 由 `check-warnings.sh` 实际构建。
- `Str.slice(1,2)`、`trim`、`Str` 字段硬错、`Map<Str,V>` 键硬错、`out` owning 未初始化报错等与实现一致。
- `String` 字段赋值 retain、全局赋值不 retain、局部 `String` 自动 release；ADT payload 作用域退出自动 release（与 G3 结论一致）。
- `print` 的 `%` 解释与 [spec §4.78](../language-spec.md) 一致；§10 shim 契约与矩阵四列与实现一致。
- `check-docs` 全绿（4534 链接、2276 片段、0 裸 `CT`）。

## 4. 处置建议

1. 先重写 §4 ADT：G1–G3 是同一块过时口径，必须一次改净，并同步 §6 矩阵（G4）。
2. 修 §3 的两处事实错误（G5、G6）；G6 若暂不补 lint，就把“会被拦”改成“尚未覆盖”。
3. §7 增补 `print` / `%n` 与公开不安全构造器（G7），并修正示例输出方式。
4. G8–G11 批量更新计数、模式差异与状态；G12–G13 随文顺带修。
5. 修完跑 `check-docs` 与文中片段构建；本报告只读，未改任何文件。

## 5. 验证限制

- 性能类断言未实跑，按“无法验证”处理；评审单元只跑了文中片段与 `test/run.sh`。
- 安全评审基线早于工作区：聚合字面量伪造句柄现已被拒，故未计入 §7 漏项。
- 英文镜像未评审。
