# DOC-113 · README §1：C 的税 / 痛点表

| 项 | 值 |
| --- | --- |
| 模块 | docs（README §1） |
| 定性 | 文案/结构优化，不是新语言特性 |
| 严重度 | P2（README 已合格；补“为什么”入口） |
| 依据 | [README 重新评审 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §1.2 |
| 状态 | open |
| 负责人 | DEV（改写）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.0 tag 前（文档项；不 bump） |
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
