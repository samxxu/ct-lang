# SH-155 · core OOM 行为不一致

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core` |
| 严重度 | P2 |
| 状态 | **open** |
| 窗口 | **12-25～01-02**（M1 四卡顺延——急件包 12-16～24 插头部；2026-12-16 USER 前移预案执行确认） |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-5 |
| 关联 | 2026-12-13 bootstrap 审计新增：`Vec::push` 容量倍增上限缺失另立 [SH-188](sh188-vec-push-cap-overflow.md)（guard 归 SH-188，abort/return-0 不一致仍归本卡）；scratch 无界增长见 [SH-190](sh190-scratch-unbounded-growth.md) |

## 现象

不同核心类型 OOM 行为不一致：

- `Vec::from` / `Map` header 分配：`abort()`；
- `Map` growth：返回 0；
- `String`：返回 `{0,0}`；
- 其他路径可能返回零值。

**pass-3 OOM 注入税目表（2026-12-13，M2 设计输入）**：`oom_inject.so` 逐点失败注入
（build 176 点 + check 82 点）：**静默 rc=0 降级 128/258**（79 build + 49 check，其中
10/10 抽样产出逐字节正确输出但类型解析已跳过）——典型：`DeclWriter.c:2723`、
`EmitWriters.c:2521`（malloc NULL → 跳过 `ct_inst_resolve` 继续编译）、`TypeInfer.c:984`
（返回空文本 rc=0）；`SIGABRT` 3 处（`ct_Vec_char_p_push`）；`SIGSEGV` 2 处
（[SH-200](sh200-setsource-return-ignored-sigsegv.md)）；干净 rc=1 仅 125/258。
**fail-fast vs degrade 的取舍必须覆盖"静默 rc=0"这一最大类**。

## 目标

- 统一策略：可恢复返回空句柄，或明确 abort；
- 文档写明每类 API 的 OOM 契约；
- 不静默产生半初始化对象。

## 验收

- 每个 owning 容器/字符串 API 的 OOM 行为表；
- 至少一个 OOM 注入夹具；
- 不改变正常路径；
- 与 `Result`/`Option` 错误通道不冲突。
