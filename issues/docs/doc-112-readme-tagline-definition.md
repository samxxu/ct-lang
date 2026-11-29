# DOC-112 · README 首屏：B 口号 + 定义句

| 项 | 值 |
| --- | --- |
| 模块 | docs（README 中英首屏） |
| 定性 | 文案/入口优化，不是新语言特性 |
| 严重度 | P2（README 已合格；提升第一印象，不阻塞功能） |
| 依据 | [README 重新评审 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §1.1、§1.5、§1.6；battle `readme-tagline-1` |
| 状态 | open |
| 负责人 | DEV（改写）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.0 tag 前（文档项；不 bump） |
| 关联 | [DOC-101](doc-101-readme-first-impression.md)（已验证的结构改造）；[DOC-110](doc-110-readme-lang33-fact-sync.md)（当前事实基线） |

## 1 认可并落库

只处理**首屏两行**：

```text
> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。
```

接受条件：

1. B 口号与定义句**必须相邻**，不得拆开；
2. 定义句必须同时写 **`.ct` 源文件**与**普通 C**，并保留 C ABI/渐进接入；
3. 中文侧保留英文品牌句原文；**英文版延期**：中文定稿后整篇重译，不在本条验收；
4. 首屏两行内不出现 `source-to-source`、vtable、`_self`、`--check-level`、C 超集声明；
5. 不删除 `README.md:242` 附近的“不再自称 C 超集”与 `ct-compat` 说明（CB-4）；
6. README 总行数不超过 300；`check-docs` 绿。

## 2 不认可/收窄

- **不接受**“B 可以单独作为首屏一行”：B 必须与定义句成对，禁止 About/单行幻灯片单独使用（CB-3）；
- **不接受**“中英逐字等长/直译”：英文只需语义等价，不硬译中文语序；
- **不接受**为了首屏删除 §8 的 C 超集承诺：承诺保留，只把细节移出首屏；
- **不接受**把 §1 的 C 痛点表塞进首屏：首屏只放钩子+定义，痛点表是下一条（§1）；
- **不接受**把口号当作新语言标准或“替代 C”的暗示；B 的 `modern` 修饰 `way`，不修饰 C。

## 3 验收

- `README.md` 顶部：`# Ct — C with Traits 编译器` 之后、`## 目录` 之前，出现 B + 定义句；
- 首屏无实现摘要词；
- `README.en.md` 暂不同步；中文定稿后整篇重译；
- `ct-compat` 行仍在；
- `wc -l README.md` ≤ 300；
- `python3 test/docs/check-docs.py` OK。

## 4 不做

- 不改 §1 痛点表（下一条）；
- 不改 Hello/§3/§8 已修事实；
- 不新增版本、不打 tag、不 push。
