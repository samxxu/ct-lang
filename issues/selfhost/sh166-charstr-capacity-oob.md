# SH-166 · `CharStr.fill`/`copy_from` 无容量导致越界

| 项 | 值 |
| --- | --- |
| 模块 | lib/core / C boundary |
| 严重度 | **High** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | **12-25～01-02**（M1 四卡顺延——急件包 12-16～24 插头部；2026-12-16 USER 前移预案执行确认） |
| 来源 | [边界审计](../../docs/reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) B-3 |

## 现象

```ct
char buf[4];
char *p = buf;
p.fill(65, 64);     /* 写入 64 字节到 4 字节栈缓冲 */
```

`CharStr.fill` 包装 `memset`，`copy_from`/`move_from` 包装 `memcpy`/`memmove`，但没有目标容量参数，直接越界。

## 修复

- API 增加 `cap` 参数并检查 `n <= cap`；
- 或返回错误/截断；
- 或把低层 API 移出默认 `core`；
- 加负例和 C 边界夹具。

## 验收

- `fill`/`copy_from`/`move_from` 越界负例被拒绝/安全截断；
- 正常使用不破坏；
- 不改变 `Str`/`String` 语义。

## 处置（DEV，2026-12-17）

**已修**，锚点 `4a68d1009`。裁定见 battle `sh166-fill-api-shape`（采 A：加 `cap`）。

**J-3 是本砍的关键证据，两席原先都漏了**：同一 trait 里 `transform_locale` 与
`split_into` 这两个带 cap 的方法**都返回 `int`、超限返回 `-1`**；只有这三个是 `void` 且无 cap。
**不是「API 不该存在」，是这三个签名与同 trait 其余部分不一致。**

**改动**：

```ct
-int  copy_from(const char *src, int n);
-int  move_from(const char *src, int n);
-int  fill(int c, int n);
+int  copy_from(const char *src, int n, int cap);
+int  move_from(const char *src, int n, int cap);
+int  fill(int c, int n, int cap);
```

`-1` = 超限（`n > cap`）或 `cap <= 0` 或空指针；**不截断**。映射行与
`lib/core/Str.shim.h` 同步；不动其余方法。

**验收证据**：

| 用例 | 结果 |
| --- | --- |
| `fill(65, 64, 4)` | `-1`，缓冲区未被写 |
| `fill(65, 4, 4)` | `0`，写入正确 |
| `copy_from("abcdefgh", 8, 4)` | `-1` |
| ASan 全跑 | 零报告 |
| `test/ast/p160_charstr.sh` | **12 passed, 0 failed**（新增 SH-166 用例） |

**红证**：去掉 cap 检查 → ASan 报 `stack-buffer-overflow`；`p160_charstr.sh`
从 12/0 变 11/1。恢复后 12/0。

**顺带核实**：`CharStr` 现在所有接收 `char *` 并写入的方法**全部带 cap**，
这三个是最后补齐的。

**遗留（交 REQ）**：仓内零调用点，但这是公共 API 的签名变更，属破坏性变更。
按版本规则应记一次 **MINOR**（项目已发布），本提交未动版本号——归属由 REQ 定。

**随附的计数更新**：`CharStr` 三个方法的签名从 `void` 改为 `int`（多一个 cap 参数），
发射文本随之变化，`test/probes/p85_corpus_sha.tsv` 中 27/95 行过期，已在
`8f4a5f0c9` 重钉（与 SH-165 一起）。

## 版本归属与 REV 收口（2026-12-19）

- 代码验收：`fill` / `copy_from` / `move_from` 超限返回 `-1` 且不写缓冲区；`p160_charstr.sh` 13/13。
- 版本归属：该公共 API 签名变更已随 USER 2026-12-19 的版本重排/`v1.8.1` 发布进入正式版本（D-50：原 CHANGELOG-only 条目与全部已修未发版项合并）；不再追溯拆分旧 tag。后续如需兼容迁移，在下一版本窗口的迁移说明补显式提示。
- 状态：`verified`（REV 复核，2026-12-19）。
