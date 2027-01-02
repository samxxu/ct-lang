# LANG-38 · 内置层字符串辅助函数命名退场（`str_concat` / `str_dup` / `str_dup_len`）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core`（`String.h.ct` 及全仓调用点） |
| 定性 | 命名债 + 冗余 API（`str_` 前缀是 C 时代残留；`str_dup` 与 `Str.to_string()` 完全重复） |
| 严重度 | **Medium**（不改行为，但污染内置层公开面；1.2 发布后即冻结，越晚越贵） |
| 锚点 | 2026-11-30，所有者：“**str_concat 这个名字不好吧，前面为什么还要 STR 呢？**”；随后裁定“**这几个问题全部在 V1.2 中实现。不要推到 1.3。**” |
| 依据 | `lib/core/String.h.ct:249` / `:254` / `:261` 三处定义；`Str.to_string()`（`:152`）与 `String.to_string()`（`:242`）已覆盖 `str_dup` 语义；`ct_str_alloc` 已 `pub` |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → 两轮 REV → 夹具补回 → EDITOR 签收 2026-11-30）；证据见下行「处置证据」与 §8 |
| ARCH 签名 | [2026-11-30-lang37-38-arch-signatures.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-lang37-38-arch-signatures.md) §2：`Str.concat(Str)` 单次 malloc 等价旧 `str_concat`；`str_dup` → `to_string()`、`str_dup_len` → `ct_str_alloc`（纯转发删除）；两发射点生成串改 `ct_str_alloc(`；`Str.shim.h:308` 的定长缓冲版 `ct_str_concat` 与新方法无冲突、不复用 |
| 卡审阅 | EDITOR 2026-11-30：五审打回、六审（V1/V2）打回、**七审批准**（非作者，见 §6） |
| 卡批准 | EDITOR 2026-11-30 七审（非作者） |
| 负责人 | ARCH（是否保留 C 边界自由函数）→ DEV（实施）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定。与 [LANG-37](lang-37-template-literal-outlet.md) **同批**落地，共用一次 `p85`/`p88` 重钉与一次 D1 dist 重出 |
| 关联 | [REQ-STRNAME-1](../../docs/planning/requirements-pool.md)；LANG-36 夹具（`test/ast/lang36/**` 46 处 / 37 文件）；发射点 `Lower.h.ct:2803` 与 `EmitInit.h.ct:286` |
| 处置证据 | DEV 2026-11-30（基线 `04822605`）：实现 `b3e0eb05`（与 LANG-37 同批，父 `3034d12a`）→ seed/pin `118af582` → 归档符号面 `869e6a9d` → README `6b0222de`（均为 HEAD `4cd575ff` 祖先；源分支等价链 `cf69b91e`/`5be420c9`/`bf888021`/`9cd5ff13` 逐对 `git patch-id --stable` 相同）；`Str.concat` 落地、`str_dup*` 删除、116 处 / 73 文件调用点迁移、两发射点 `Lower.h.ct:2803` / `EmitInit.h.ct:286` 成对改。**`lang38_concat` 夹具已补**：`f3a539a1`（`test/ast/lang38_concat.sh`，mode `100755`，blob `612d8f5d…`，`sha256 50ad0a77…`），与源分支红提交 `0f45ee5a` 该文件逐字节相同，树与源分支 HEAD `351c19ef` 逐字相同；红证复跑见 rev2 §1.1（基线 `04822605` 上 rc=4）。**T-7 提交序**：源分支序 `0f45ee5a`（LANG-38 红）→ `08b8a35d`（LANG-37 红）→ `cf69b91e`（实现）正确；本合并链把夹具补在实现之后（`f3a539a1` 父 `9b81891b`），两链逐对 patch-id 相同，合入时取源分支序或把 `f3a539a1` rebase 到 `b3e0eb05` 之前，G8 的 T-7 以源分支序为准（见 §7.6 / §8.2）。两轮 REV：[第一轮](../../docs/reviews/2026-11-30-lang37-38-rev.md)（`9b81891b`）判 `reopened`（夹具缺失）；[第二轮](../../docs/reviews/2026-11-30-lang37-38-rev2.md)（`f3a539a1`）判 **verified**（J1–J6 全过；夹具 3/3、`check-ast 1804 passed, 0 failed, 7 skipped`、`check-all: OK (8 hard gates green)`）。门禁：`check-all: OK (8 hard gates green)`、fixpoint 3 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK。EDITOR 签收 2026-11-30（非作者，见 §8）。 |

## 1 问题

`lib/core/String.h.ct` 里三个 `str_` 前缀自由函数：

| 定义 | 现状 | 问题 |
| --- | --- | --- |
| `:249` `pub String str_dup(Str s)` | 注释自述 “migrated spelling of the old str_concat” | 与 `Str.to_string()`（`:152`）**完全重复**，纯冗余 |
| `:254` `pub String str_dup_len(const char *p, int n)` | 按长度拷贝 | 等价于已 `pub` 的 `ct_str_alloc(p, n)` |
| `:261` `pub String str_concat(Str a, Str b)` | 二元拼接 | 同文件已有 `Str` / `String` 类型名，自由函数再冠 `str_` 属命名倒退；Ct 有方法与 trait，接收者天然是 `a` |

其余 `ct_str_*` 属内置层内核命名（`ct_` 前缀表示“运行时入口”），**不在本卡范围**。

## 2 要求

### S1 命名与删除

| 现状 | 目标 | 说明 |
| --- | --- | --- |
| `str_concat(a, b)` | **`a.concat(b)`**（`Str` 上的方法，返回 `String`） | `String` 侧同名方法转调，或直接复用 `Str` 实现 |
| `str_dup(s)` | **删除**，调用点改 `s.to_string()` | 行为等价，零新代码 |
| `str_dup_len(p, n)` | **删除**（或降为内部 `static`），调用点改 `ct_str_alloc(p, n)` | `ct_str_alloc` 已 `pub` |

约束：

- **行为逐字节不变**：`Str.concat` 的分配、`\0` 截断、空串语义必须与 `str_concat` 完全一致；
- 若 ARCH 判定必须保留 C 边界自由函数（供 `.m.ct` / shim 调用），保留形态必须是
  `ct_str_concat`（`ct_` 前缀表“运行时入口”），**不得**保留 `str_` 前缀；
- 不给 `String` 加 `+` 运算符（本卡只做命名，不做运算符糖）。

### S2 调用点迁移（全量，不保留兼容别名）

按 `*.ct` 限定统计 **116 处 / 73 个文件**（`String.h.ct` 自身 6 处 = 3 定义 + 3 注释，已排除；
`.h` 命中 0，但须用词边界口径复核，见 J1）：

- `test/ast/lang36/**` **46 处 / 37 文件**（LANG-36 已 verified 夹具）——只改写法，**不改期望结果**；
- `test/ast/p106_str_escape/**` 12 处、`p50_table` 8 处、`p50_str_has` 5 处、`231_str_ops` 5 处、
  `300_adt_payload_glue` 4 处、`241_map_str_key` 4 处、`242_map_str_release` 3 处、
  `p50_sanitize` 3 处、`230_str_embedded_nul` 2 处、`examples/40_str_ownership` 6 处，其余零散；
- **两个发射点**把函数名写进生成 C，必须同批改：
  - `selfhost/ct-ast/backend/lir/Lower.h.ct:2803` → `fputs("str_dup_len(", …)`
  - `selfhost/ct-ast/backend/emit/EmitInit.h.ct:286` → `fputs("str_dup_len(", self->out)`
  二者改漏的失败模式**不是静默**，而是生成的 C 里出现不存在的函数名 → `cc` 报错（`check-ast` /
  goldens 会红，属可发现失败）；但仍必须成对改，避免半改状态；
- `lib/core/String.h.ct` 6 处（3 定义 + 3 注释，属被排除的自身文件）、`lib/core/Str.h.ct` 2 处内部调用。

**不保留 `str_dup` / `str_concat` 兼容别名**（1.2 尚未发布，无外部用户；保留别名等于把债再冻结一轮）。

### S3 测试与文档

- 新增夹具：`Str.concat` 在空串、`\0` 截断、`Str`→`String` 所有权（`refs`）三种情形与旧实现逐字节一致；
- `test/ast/lang36/**` 全绿且**输出不变**（rename 不得改变任何断言结果）；
- 文档：`docs/language-spec.md` 的内置容器/字符串方法速查表（节锚点 `#4521-内置容器方法速查`）
  与 `glossary` 里的 `str_concat` / `str_dup` 条目同步；中英镜像同批。

## 3 不做

- 不改 `String` / `Str` 任何既有方法签名；
- 不做 `String + String` 运算符糖（另卡）；
- 不重命名 `ct_str_*` 内核（`ct_` 前缀是内置层入口约定，与 `str_` 债性质不同）。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | 词边界口径下零残留：`grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.ct' lib selfhost test examples docs/snippets` 为空，同一模式对 `--include='*.h'` 亦为空，同一模式对 `--include='*.sh' test` 亦为空（**ARCH 复核补**：6 个夹具 `.sh` 内嵌 `.ct` 含 12 处真实调用/断言串——p44_try_drop 4、l29b3_glue 3、sh113_builtin_live 2、lang32_t 1、c2p_limits 1、`intern_pool.sh:475` 对生成 C 的 `str_dup_len(` 断言串，漏改则 `check-ast` 红；只查 `*.ct` 会假绿）。**两条纪律**：① 不得用朴素子串匹配——`ct_str_concat`（`lib/core/CharStr.m.ct:70`、`lib/core/Str.shim.h:79/308`）含 `str_concat` 子串，朴素 grep 必误判；② 不得用 `git grep`（本机不支持 `\b`，实测 0 命中会**假绿**），且路径须限上述源码目录（用 `.` 会把 `.temp/` 的 14,896 条噪声算入） |
| J2 | 两个发射点 `Lower.h.ct:2803` / `EmitInit.h.ct:286` 已同批更新；LANG-36 夹具（46 处）全绿且输出逐字节不变 |
| J3 | `Str.concat` 空串 / `\0` 截断 / refs 增删与旧实现一致（新夹具） |
| J4 | `check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J5 | `p85` / `p88` 语料与 `emitted_after` live pin 重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批 |
| J6 | 文档：方法速查表、`glossary`、中英镜像同批；无新增诊断标签（本卡不产生诊断） |

## 5 顺序

**与 LANG-37 同一批次**（两者都改 `lib/core/String.h.ct`，分开做会把 `p85`/`p88` 重钉与 dist 重出各做两遍）：

1. ~~ARCH 定 `Str.concat` 签名与是否保留 `ct_str_concat`~~ ✅ 已完成（见头部 ARCH 签名行：单次 malloc 等价迁移；`Str.shim.h:308` 定长缓冲版不复用、不改名）；
2. DEV 先做 rename + 删除 + 调用点迁移（纯机械，先让 J1 绿）；
3. 同批做 LANG-37 的 `.format()` / `print` 去模板 / `Str.println_to(out)`；
4. 夹具与文档；
5. 全门禁 → `p85`/`p88` 重钉 → **D1 重出 dist**（一次）→ 所有者手工 tag（D3）。

> **顺序硬约束**：LANG-38 与 LANG-37 必须**落在同一棵最终树**上再重钉 pin、再出 dist，
> 否则 `emitted_after` 与 `MANIFEST.sha256` 要重来一遍。

## 6 签收（EDITOR，2026-11-30，非作者）

> 依据 REQ 提交 `60238aa8`（所有者：“`str_concat` 这个名字不好吧，前面为什么还要 STR 呢？”
> 以及“全部在 V1.2 实现”）。独立复核：`/tmp/lang37v5` + 静态核对；不改实现，不改源码 /
> `lib/core` / `bootstrap/` / 版本，不 push、不打 tag。只审「任务与判据」：不代笔实现、
> 不代 ARCH 定 ABI / 方法签名、不代 REV 复核。

### 6.1 五审（2026-11-30，非作者）—— 打回

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，五审） |
| 结论 | **打回**（命名方向成立；2 个阻断项待修） |
| 通过 | 三项删除/改方法的**语义前提成立**（见 §6.2 A）；`Str.concat` 名未被占用；与 LANG-37 同批排期的理由成立 |
| 未过项 | U1（迁移面 51/40 与实测不符）、U2（漏第二处发射点 + 把发射误作“检测串”） |

#### 6.1.1 实跑 / 静态核对

**A. 前提是否成立**

| 检查点 | 实测 / 代码 | 结论 |
| --- | --- | --- |
| `Str.to_string()` ≡ `str_dup` | `String.h.ct:242` 与 `:152` 均为 `return ct_str_alloc(self->ptr, self->len);`；`str_dup`（`:249`）为 `ct_str_alloc(s.ptr, s.len)`。实跑：空串 `len=0/0 refs=1/1`；内嵌 `\0`（`ct_str_alloc("a\0b",3)`）`len=3/3 refs=1/1`；`"Tom"` `len=3/3 refs=1/1` | ✅ 逐字节等价 |
| `ct_str_alloc` 可否替代 `str_dup_len` | `String.h.ct:58` `pub String ct_str_alloc(const char *p, int len)`；`str_dup_len`（`:254`）就是 `ct_str_alloc(p, n)` | ✅ |
| `Str.concat` 是否撞名 | `grep -n 'concat' lib/core/Str.h.ct lib/core/String.h.ct` 只命中注释与 `str_concat` 定义，无 `concat` 方法 | ✅ 名可用 |
| `Lower.h.ct:2803` 是什么 | 上下文：`if (litmode[i]) { const char *lit = "str_dup_len("; … memcpy(buf+used, lit, ll); … }` —— 这是往**生成 C** 里写 `str_dup_len(`，属**发射模板**，不是输入检测 | ⚠️ 定性错误，见 U2 |

**B. 51 处 / 40 文件核对**（`git grep`，只搜 tracked `*.ct`，天然排除 `.ctbuild/`、`dist/`）：

| 名字 | 文件 | 匹配行 | 其中非注释行 |
| --- | --- | --- | --- |
| `str_concat` | 8 | 10 | 6 |
| `str_dup_len` | 10 | 25 | 24 |
| `str_dup(` | 66 | 86 | 83 |
| **并集** | **74** | **121** | **113** |

`test/ast/lang36/**` 单独实测 `str_dup(` 为 **37 文件 / 46 行**（卡写“约 30 处”，亦偏低）。

#### 6.1.2 未过项

**U1 · 迁移面 51 处 / 40 文件与实测不符（阻断）。** 卡 S2 写“按 `*.ct` 限定统计 **51 处 / 40 个
文件**”，实测三名字并集为 **74 文件 / 121 行（非注释 113 行）**；即使只算 `str_dup(` 也有 66 文件 /
86 行。按 51/40 排期会漏掉约一半调用点，J1“零残留”会在收尾时爆。必须按实测重算并重写 S2 / 代价段。

**U2 · 漏第二处发射点，且把“发射”误作“检测”（阻断）。** 生成 C 写 `str_dup_len(` 的地方有两处：

- `selfhost/ct-ast/backend/lir/Lower.h.ct:2803`（卡已提）；
- `selfhost/ct-ast/backend/emit/EmitInit.h.ct:286`：`fputs("str_dup_len(", self->out);`（卡**未提**）。

两处都是**发射**，不是“识别逻辑”。删除 `str_dup_len` 后若漏改任一处，生成 C 会引用已删除的函数，
表现为**编译错误（响亮）**，不是“静默失效”。卡 S2 的“否则该识别逻辑静默失效”与“只列 `Lower.h.ct:2803`”
都要更正：两处同批改为发射 `ct_str_alloc(`（或 `ct_str_*` 保留名），并把 J2 的检查扩到两个文件。

#### 6.1.3 可否批准

命名债方向、`to_string`/`ct_str_alloc` 替代前提、`concat` 无撞名均成立；但迁移面数字与发射点清单
直接决定“做全没有”，且 J1/J2 依赖它们，故本轮不批准。修 U1/U2 后按 §6.1.1 前提复跑即可重签；
`状态` 在实现落地前仍为 `open`。

### 6.2 六审（2026-11-30，非作者）

> 依据 REQ 提交 `762b095b`。独立复核：`git grep`（只搜 tracked `*.ct`，天然排除 `.ctbuild/` /
> `dist/`）+ 读两个发射点；不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本，不 push、不打 tag。
> 只审「任务与判据」：不代笔实现、不代 ARCH 定 ABI、不代 REV 复核。

#### 6.2.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，六审） |
| 结论 | **打回**（U1 / U2 实质关闭；仅剩 J1 的 grep 口径一处阻断 + 1 条计数 nit） |
| U1 | **关闭**：116 处 / 73 文件可复现（见下），且各目录分布逐项一致 |
| U2 | **关闭**：两发射点均已列出、失败模式已更正为 `cc` 报错；J2 改为“两点同批 + lang36 46 处全绿” |
| 未过项 | **V1**（J1 的 grep 会误伤 `ct_str_concat`，判据不可过，阻断）；V2（计数口径 nit） |

#### 6.2.2 A / B 实测

**A. 计数**（`git grep -oE 'str_concat|str_dup_len|str_dup\(' -- '*.ct'`）：

| 口径 | 结果 | 与卡（116 / 73） |
| --- | --- | --- |
| 全并集 | **122 处 / 74 文件**（121 行） | 多 6 处 / 1 文件 |
| 排除 `lib/core/String.h.ct`（6 处：3 个定义 + 3 处注释） | **116 处 / 73 文件** | **完全一致** |
| `test/ast/lang36/**` | **46 处 / 37 文件** | 一致 |
| 分布抽查 | p106 12、p50_table 8、p50_str_has 5、231_str_ops 5、300_adt 4、241_map_str_key 4、242_map_str_release 3、p50_sanitize 3、230_str_embedded_nul 2、examples/40_str_ownership 6、`Str.h.ct` 2 | **逐项一致** |
| `.h` | 朴素 grep 命中 `lib/core/Str.shim.h:79` / `:308`（均为 **`ct_str_concat`**）；用词边界 `\bstr_concat\b` 才为 0 | ⚠️ 见 V1 |

**B. 两发射点**：`Lower.h.ct:2803`（`const char *lit = "str_dup_len("; … memcpy`）与
`EmitInit.h.ct:286`（`fputs("str_dup_len(", self->out);`）都是把名字**写进生成 C**，不是输入检测；
漏改任一处 → 生成 C 引用已删除的函数 → `cc` 报错。卡的更正属实。

#### 6.2.3 未过项

**V1 · J1 的 grep 口径会让判据永远不过（阻断）。** J1 写“`grep --include='*.ct'` 为空；`.h` 另行
确认为空”。但 `ct_str_concat` 含子串 `str_concat`，而它**已存在且本卡允许保留**：

- `lib/core/CharStr.m.ct:70`：`concat(s, other, out, cap) -> ct_str_concat(s, other, out, cap);`
- `lib/core/Str.shim.h:79` / `:308`：`static … ct_str_concat(…)`

即迁移做全之后，朴素 grep 仍非空，J1 无法判绿。J1（以及 S2 的“.h 命中 0”）必须写成
**词边界 / 排除 `ct_` 前缀**，例如 `grep -rnE '\bstr_concat\b|\bstr_dup\b|\bstr_dup_len\b'
--include='*.ct'` 为空、`.h` 同法确认为空。

**V2 · 计数口径需一句说明（nit）。** 116 / 73 是“排除 `lib/core/String.h.ct`”后的值，而 S2 同段
又把“`lib/core/String.h.ct` 3 处”列进分布：既排除又列入，且该文件实测为 **6 处**（3 个定义 +
`:15` / `:16` / `:259` 三处注释），不是“3 处内部调用”。建议写明“116 / 73 为调用点（不含定义文件
`String.h.ct`，该文件 3 个定义 + 3 处注释随删除一并处理）”。

#### 6.2.4 修正后重签条件

- V1：J1 / S2 的 grep 改词边界（或显式排除 `ct_str_*`），使“零残留”可真判绿；
- V2：补一句计数口径说明，并把 `String.h.ct` 的 3 处改为“3 定义 + 3 注释”；
- 其余（命名方案、`to_string` / `ct_str_alloc` 等价、两发射点、116/73 与分布、与 LANG-37 同批排期）
  均已核实，无需再改；修好后即可重签，`状态` 仍为 `open`。

### 6.3 七审（2026-11-30，非作者）—— 批准

> 依据 REQ 提交 `9c975c20`。独立复核：实跑 plain `grep`（BSD grep 2.6.0-FreeBSD）与 `git grep`
> 对比朴素 / 词边界两种口径；不改实现，不改源码 / `lib/core` / `bootstrap/` / 版本，不 push、
> 不打 tag。只审「任务与判据」。

#### 6.3.1 结论

| 项 | 值 |
| --- | --- |
| 签收人 | EDITOR（非作者，2026-11-30，七审） |
| 结论 | **批准**（只批准任务与判据；实现未开始，`状态` 保持 `open`） |
| V1 | **关闭**：J1 改词边界口径并明写“不得用朴素子串匹配”，实测词边界确实排除 `ct_str_concat` |
| V2 | **关闭**：`String.h.ct` 6 处 = 3 定义 + 3 注释，计数行“已排除”与分布行“属被排除的自身文件”一致 |
| 剩余阻断项 | 无（2 条非阻断执行注记见 §6.3.3） |

#### 6.3.2 A / D 实测

**A. 词边界口径**

| 口径 | 实测 | 结论 |
| --- | --- | --- |
| 三行样例 `str_dup(x)` / `ct_str_concat(a,b,c,d)` / `str_concat(a,b)` | 词边界命中 2 行（不含 `ct_str_concat`）；朴素命中 3 行 | `\b` 在 `_` 前不误切，符合预期 |
| `--include='*.h'`（`lib` / `selfhost`） | 朴素：`Str.shim.h:79`、`:308`（均 `ct_str_concat`）；词边界：**0** | 卡中“.h 为 0”在词边界下成立 |
| `lib/core/CharStr.m.ct:70` | 朴素命中 `ct_str_concat`；词边界 **0** | J1 不会再误判 |

**D. `String.h.ct` 6 处**：`:249` / `:254` / `:261` 三个定义 + `:15` / `:16` / `:259` 三处注释 = **6**；
S2 计数行“已排除”与分布行“属被排除的自身文件”相互印证，无矛盾。

#### 6.3.3 非阻断执行注记

- **搜索域**：卡中 J1 的字面命令以 `.` 为根，本机实测会扫进 `.temp/`（14,896 条噪声）；真实源码为
  `lib` 5 + `selfhost` 3 + `test` 100 + `examples` 6 + `docs` 1 = 115 行。建议 DEV 把搜索域限定到
  tracked 源（或加 `--exclude-dir=.temp` 等），避免工作区杂质影响“零残留”判绿。
- **不要用 `git grep` 替代**：本机 `git grep` 不支持 `\b`（同一模式实测 0 命中，会**假绿**）；
  J1 必须用卡中写的 plain `grep -rnE`。

#### 6.3.4 批准范围与后续

- 只批准任务与判据（`Str.concat` / 删 `str_dup` / 删 `str_dup_len`、116/73 迁移面、两发射点成对改、
  J1–J6、与 LANG-37 同批顺序）；不代笔实现、不代 ARCH 定 `Str.concat` 签名或是否保留 `ct_str_concat`、
  不代 REV 复核。
- `状态` 保持 `open`；与 LANG-37 落在同一棵最终树后再重钉 `p85` / `p88`、重出 D1 dist。

## 7 DEV 处置（2026-11-30，与 LANG-37 同批）

> 基线：`04822605`（分支 `issue/lang3738`）。范围按 §2 S1/S2/S3 执行；`D-013` / `D-015`、
> 版本号与 tag 未动。

### 7.1 红证（基线编译器 + 基线 `lib/core`）

```
$ CT_CORE_DIR=/tmp/l3738/oldtree/lib/core \
    bash test/ast/lang38_concat.sh /tmp/l3738/ct-ast-seed
FAIL lang38: concat build: .../c.ct:4:1: error: no method 'concat' for type 'struct Str'
```

基线调用点扫描（`grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\('`）在 `*.ct` 为非空
（本树迁移前实测 114 行 / 72 文件，含 3 个定义；`.sh` 另有 12 处内嵌调用与
`intern_pool.sh:475` 的生成 C 断言串）。

### 7.2 实现

- `lib/core/String.h.ct`：`impl Str { pub String concat(Str b) }`（原 `str_concat` 函数体，
  单次 malloc、refs=1、空串 / `\0` / OOM 语义逐字节不变），`impl String { concat }` 经
  `as_str()` 转调；`Str.to_string()` 保留。
- 删除 `str_dup` / `str_dup_len` / `str_concat` 三个自由函数，**不保留别名**；`str_dup(s)` →
  `s.to_string()`，`str_dup_len(p, n)` → `ct_str_alloc(p, n)`。
- 全量调用点迁移（`*.ct` / `.sh` 内嵌 `.ct`）：`test/ast/lang36/**` 46 处 / 37 文件（只改写法、
  期望结果不变）、`p106_str_escape` / `p50_*` / `23x_*` / `24x_*` / `300_*` / `p80_migrate` /
  `examples/40` / `examples/53` / `docs/snippets` 等；字面量接收者用 `"x".to_string()`，
  `Str` 变量用 `.to_string()` / `.concat()`；两个字面量拼接写 `"a".as_str().concat("b".as_str())`
  （`char *` 宿主也有 3 参数 `concat` recipe，直接 `"a".concat(...)` 会选到它）。
- 两个发射点同批改：`Lower.h.ct:2803` 与 `EmitInit.h.ct:286` 的生成串
  `"str_dup_len("` → `"ct_str_alloc("`；`intern_pool.sh:475` 的断言串同步改为
  `\.s = ct_str_alloc(`。
- 文档：spec §4.70（方法 / API / 删除说明）、`glossary`（`Str.concat` 与纯写出）、
  tutorial §22 / guide（中英）同批；`codes.md` 不动（本卡不产生诊断）。

### 7.3 验收 grep（三条，原样输出为空）

```
$ grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.ct' lib selfhost test examples docs/snippets
$ grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.h' lib
$ grep -rnE '\b(str_concat|str_dup|str_dup_len)\s*\(' --include='*.sh' test
（三条均无输出，rc=1）
```

口径说明：`ct_str_concat`（`Str.shim.h:79/308` 定长缓冲版）与 `CharStr.m.ct` 的
`concat` recipe 按 ARCH §2.1 保留、**不复用、不改名**；`\b` 词边界已排除它们。

### 7.4 夹具与门禁

```
$ bash test/ast/lang38_concat.sh <new ct-ast>
ok   Str.concat / String.concat: bytes, empty, embedded NUL, refs = 1
ok   zero word-boundary residues in *.ct / *.h / *.sh
ok   two emit points write ct_str_alloc(
lang38_concat: OK (3 checks)
$ bash test/ast/lang36_s1.sh <new ct-ast>   # 13 passed, 0 failed
$ bash test/ast/lang36_s2.sh <new ct-ast>   # 33 passed, 0 failed
$ bash selfhost/check-all.sh                # CT_FIXPOINT_ROUNDS=3
check-ast: 1804 passed, 0 failed, 7 skipped
  self-compile (fixpoint: 3 rounds byte-identical)
check-seed: OK (73 .c + 75 .h, two rebuild rounds byte-identical, hand-edit negative red)
check-warnings: 630 ok, 0 failed
check-goldens-ast: 25/25
check-docs: OK
check-all: OK (8 hard gates green)
```

`lang36/**` 的输出与迁移前逐字节一致（rename 只改写法）；`Str.concat` 的空串 / 内嵌 `\0` /
refs=1 由 `lang38_concat.sh` 固定。

### 7.5 J1–J6

| # | 状态 | 证据 |
| --- | --- | --- |
| J1 | ✅ | 三条词边界 grep 零命中；`.sh` 内嵌调用与 `intern_pool.sh` 断言串已同步；未用朴素子串、未用 `git grep` |
| J2 | ✅ | 两发射点均为 `ct_str_alloc(`；`lang36` 46 处全绿且输出不变 |
| J3 | ✅ | `lang38_concat.sh`：空串、内嵌 `\0`（4 字节含 `0x00`）、refs=1、`String.concat` 与 `Str.concat` 同义 |
| J4 | ✅ | 最终 `check-all` 8 门、`check-ast` 0 failed + fixpoint 3 轮、`check-seed` 两轮、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J5 | ✅ | `p85_corpus_sha.tsv` 重钉（37 个使用 `String` 的 examples 因 `str_dup_len` → `ct_str_alloc` 与 String 单元方法体变化；其余逐字节不变）；`p88_metrics` 的 `emitted_after` 同批更新；`bootstrap/` + `MANIFEST.sha256` 同批 |
| J6 | ✅ | 方法速查 / API 段（spec §4.70）、glossary、tutorial / guide 中英同批；无新增诊断标签 |

### 7.6 提交

源分支 `issue/lang3738` 的提交序（T-7 正确形态）：

| 提交 | 内容 |
| --- | --- |
| `0f45ee5a` | `test(ast): LANG-38 红`（父 `04822605`；含 `test/ast/lang38_concat.sh`） |
| `08b8a35d` | `test(ast): LANG-37 红` |
| `cf69b91e` | LANG-37/38 同批实现 |
| `5be420c9` | `bootstrap/` + `MANIFEST.sha256`、`p85_corpus_sha.tsv`、`p88_metrics` live pin |
| `bf888021` | p39 r5 归档符号面同步 |
| `9cd5ff13` | README / lib/core README 更新 |

本合并链的等价提交（与上表逐对 `git patch-id --stable` 相同，均为 HEAD `4cd575ff` 祖先）：
`f3a539a1`（LANG-38 红夹具补回，父 `9b81891b`）、`3034d12a`（LANG-37 红）、`b3e0eb05`（实现）、
`118af582`（seed/pin）、`869e6a9d`（符号面）、`6b0222de`（README）。红证基线 `04822605`，
基线编译器 `/tmp/l3738/ct-ast-seed`、基线内置层 `/tmp/l3738/oldtree/lib/core`。

> **T-7 顺序说明。** 本合并链的 `f3a539a1`（LANG-38 红）在实现 `b3e0eb05` 之后，原因是第一轮 REV
> 发现 `9b81891b` 上缺少 `test/ast/lang38_concat.sh`（`check-ast` 1804 passed / 1 failed / 6 skipped），
> 补回夹具只能落在合并链末端。它与源分支红提交 `0f45ee5a` 的该文件逐字节相同
> （`sha256 50ad0a77…`，mode `100755`），且 `git diff 351c19ef f3a539a1` 为空——**它是夹具补回，
> 不是新的实现红证**。合入时取源分支链（红在实现之前），或把 `f3a539a1` rebase 到 `b3e0eb05`
> 之前；只合本链会让 G8 的 T-7 判据红（rev2 §6.1 U2）。

## 8 处置签收（EDITOR，2026-11-30，非作者）

> 依据 [第二轮 REV 报告](../../docs/reviews/2026-11-30-lang37-38-rev2.md) §1.1 / §4.2 / §7 与
> `f3a539a1` 的夹具补回记录。本段只落 `状态` / `进度` / `处置证据`、追加 §7.6 的 T-7 说明与本节；
> 不改 §1–§7 的判据与范围，不改源码 / `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。
> 结论归 REV（两轮独立复现 + 逐条对照），本段不替代复核。

### 8.1 两轮 REV

| 轮 | 报告 | 基线 | 结论 |
| --- | --- | --- | --- |
| 第一轮 | [2026-11-30-lang37-38-rev.md](../../docs/reviews/2026-11-30-lang37-38-rev.md) | `9b81891b` | **reopened**：`test/ast/lang38_concat.sh` 在 HEAD 不存在，`check-ast 1804 passed, 1 failed, 6 skipped`；语义手测通过，缺的是交付物与门禁 |
| 第二轮 | [2026-11-30-lang37-38-rev2.md](../../docs/reviews/2026-11-30-lang37-38-rev2.md) | `f3a539a1` | **verified**：J1–J6 全过；夹具 3/3，基线 `04822605` 上复跑为红（rc=4）；`check-ast 1804 passed, 0 failed, 7 skipped`、`check-all: OK (8 hard gates green)` |

### 8.2 `lang38_concat` 夹具与 T-7 顺序

| 项 | 值 |
| --- | --- |
| 夹具 | `test/ast/lang38_concat.sh`；mode `100755`；blob `612d8f5d…`；`sha256 50ad0a77…` |
| 补回提交 | `f3a539a1`（父 `9b81891b`），内容与源分支红提交 `0f45ee5a:test/ast/lang38_concat.sh` 逐字节相同 |
| 树等价 | `git diff 351c19ef f3a539a1` 为空（源分支 HEAD 与本合并链树逐字相同） |
| 红证 | rev2 §1.1：基线 `04822605` + 该夹具，`FAIL concat build` / 残留 / 发射点四类，`rc=4` |
| T-7 | 源分支序 `0f45ee5a`（LANG-38 红）→ `08b8a35d`（LANG-37 红）→ `cf69b91e`（实现）正确；本合并链的红 `f3a539a1` 在实现 `b3e0eb05` 之后，属夹具补回，不构成新的实现红证。合入取源分支序，或把 `f3a539a1` rebase 到 `b3e0eb05` 之前（见 §7.6） |

### 8.3 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-11-30） |
| 依据 | rev2 §0 / §4.2 / §7：J1–J6 verified；夹具 3/3、`check-all: OK (8 hard gates green)`、`check-ast 1804 passed, 0 failed, 7 skipped`、fixpoint 3 轮、seed 两轮、goldens 25/25 |
| 签收人 | EDITOR（非作者，2026-11-30）：只改 `状态` / `进度` / `处置证据`、§7.6 与追加本段；未参与 LANG-38 实现 |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号；不 push、不打 tag；不代 REV 复核；不改写提交历史（T-7 由合入策略保证） |
| 再复核触发 | ①合入时若未取源分支序，T-7 需重新核；②`String.h.ct` / 两发射点 / pin 再变动；③夹具内容再变更 |
