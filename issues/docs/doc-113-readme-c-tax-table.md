# DOC-113 · README §1：C 的税 / 痛点表

| 项 | 值 |
| --- | --- |
| 模块 | docs（README §1） |
| 定性 | 文案/结构优化，不是新语言特性 |
| 严重度 | P2（README 已合格；补“为什么”入口） |
| 依据 | [README 重新评审 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §1.2 |
| 状态 | verified |
| 负责人 | DEV（改写）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.0 tag 前（文档项；不 bump） |
| 处置证据 | 实现 `ca880c95`（`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`，只改 `README.md`，+20/−8）；复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者，DOC-113 判 `verified`，未过项 0）；门禁末行 `check-docs` / `g1` / `g6` 均 OK（原文见文末 §5.3）；英文项延期到 [DOC-116](doc-116-english-full-retranslation.md)（`deferred`）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |
| 关联 | [DOC-112](doc-112-readme-tagline-definition.md)（首屏两行）；[DOC-101](doc-101-readme-first-impression.md)（结构基线） |

## 1 认可并落库

在 `README.md` 的 `## 1. Ct 是什么` 内增加一张 **5 行 C 的税表**，不新增 `### 1.1/1.2` 子标题：

| 在 C 里要手写 | 具体成本 | Ct 的对应 |
| --- | --- | --- |
| 接口 / 多态 | `struct Vtbl` + 函数指针 + `void *self` + 强转；每加一个实现都要改 vtable 和包装 | `trait` / `impl` / `use`，vtable 自动生成 |
| 字符串 / 数组 | NUL + `strlen` / `strdup` / `free`；`T *a, int n` 成对传；切片手算指针 | `String` / `Str` / `T[]`，`.len` 与借用视图 |
| 所有权 / 清理 | `malloc/free` 顺序、每个错误出口重复 `release`、`goto cleanup` | `own` / `Drop` / `defer` / `errdefer`，清理边生成 |
| 错误 / ADT | 返回码 + out 参数 + `goto`；`tag + union + switch + default`，缺穷尽检查 | `Result` / `?` / `errdefer`；ADT + 穷尽 `match` |
| 泛型 / 容器 | 宏、`void*`、每种类型重写；`realloc` / capacity / 元素释放自己维护 | 泛型单态化；`Vec` / `Map` / `Option` / `Result` |

表后保留报告的收束句：

> C 的极简、可预测与 ABI 是优点；问题在于项目变大后，这些手写样板从一次性成本变成持续维护成本。  
> Ct 不试图消除 C 的边界，只是把日常抽象、字符串、所有权和错误路径的样板收进语言。

## 2 不认可/收窄

- **不接受**新增 `### 1.1 传统 C 的税` / `### 1.2 取舍` 两个子标题：会把 §1 变成新章节，增加 TOC/锚点/行数成本；表直接放在 §1 下。
- **不接受**在 §1 再写一遍完整“不是 C 超集 / 不是内存安全 / 保留 C ABI”清单：§8 已有权威承诺；§1 只留一句“不是 C 超集，边界见 §8”，不复制整段。
- **不接受**把 §1 扩到 30 行并逼近 300 行上限；表 + 两句话即可，超限时压缩 §3 长表格，不删事实。
- **不接受**“vtable 自动生成”被读成“所有 trait 零成本”：保留原意，但不新增性能承诺。
- **不接受**把 `String/Str` 写成“内存安全”：它们只是 owning/borrow 视图，不替代 ASan/审查。

## 3 验收

- `README.md` §1 内出现 5 行表，列头为“C 里要手写 / 成本 / Ct 的对应”；
- 不新增 `### 1.1` / `### 1.2`；
- §1 只保留一句“不是 C 超集，边界见 §8”，不复制 §8 清单；
- `README.md` ≤300 行；`check-docs` 绿；
- **英文版延期**：中文定稿后整篇重译，不在本条验收；
- 不修改已修好的 Hello/§3/§8 事实。

## 4 不做

- 不改首屏 B + 定义（DOC-112 已冻结）；
- 不改 `print` / `println` 的 LANG-35 变参语义；
- 不新增版本、不打 tag、不 push。

## 5 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md) §1.2 / §2.3 / §4：113-1…113-6 全部通过，未过项 0。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§4 的判据与范围，不改源码 / 版本 / payload。

| 项 | 落点 |
| --- | --- |
| 实现 | `ca880c95`：`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`（只改 `README.md`，+20/−8）。`## 1. Ct 是什么` 内为表头 + 分隔 + 5 行（L34–L40）；表后收束句在 L42–L43；§1 共 23 行、无 `### 1.1` / `### 1.2`；§1 的 `C 超集` 只出现 1 处并指向 §8 |
| 复核报告 | [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者）：§1.2 判据表、§2.3 表与 issue 逐字节 diff（`TABLE BYTE-IDENTICAL`）、§1.5 与 DOC-101 / DOC-110 对账、§3 七条非阻断观察、§5 未覆盖声明 |
| 边界 | 提交只改 `README.md`；不碰编译器、`lib/core`、版本落点、snippet、`docs/capabilities.tsv`；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

### 5.1 与 issue 批准文案的差异（排版，不计未过项）

收束句在 issue 原文首行以行尾两个空格做硬换行；README L42 没有行尾空格，L42–L43 渲染为同一段。正文内容逐字一致，属排版差异（报告 §3 第 3 条），不按未过项计。

### 5.2 英文延期（由 DOC-116 承接）

本条只验收中文侧 §1 税表。英文版按 §3 第 5 条延期，`README.en.md` 未随本条改动；全篇英文重译由 [DOC-116](doc-116-english-full-retranslation.md)（`deferred`，中文定稿后最后一步）统一承接。`check-docs` 的 EN 断言只校结构与链接，绿色不作为英文语义同步的证据。

### 5.3 门禁末行（签收实跑）

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4204 relative links in 508 files, 2134 fragment(s) in 905 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 640 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (343 issues; verified=324 rejected=13 deferred=3 superseded=3)
```
