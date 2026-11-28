# DOC-104 · 用户文档重刷（导航、索引、专题）

| 项 | 值 |
| --- | --- |
| 模块 | docs（用户文档） |
| 定性 | 文档刷新（导航 / 索引 / 专题） |
| 严重度 | **Medium** |
| 锚点 | `40bd04df`（2026-11-28） |
| 依据 | 所有者 2026-11-28 要求“其他各类给用户的文档也要重新更新”；结构扫描见 DOC-105 |
| 状态 | open |
| 负责人 | DEV（写作）；EDITOR（编排/签收）；REQ（主张与验收） |
| 处置证据 | 待交付；交付后登记提交与门禁末行 |
| tag 前置 | **否**（所有者 2026-11-28 选 C：仅 DOC-101/103 阻塞 tag） |
| blocked-by | 与 DOC-101/102/103 文件集不重叠，可并行 |

## 范围

不在本 issue：`README.md`、`README.en.md`、`docs/tutorial.md`（已由 DOC-101/102 覆盖）、
`docs/language-spec.md`（DOC-103）。

本 issue 覆盖：

| 组 | 文档 | 要求 |
| --- | --- | --- |
| 导航 | `docs/README.md` | 修正 tutorial 的入口描述（不再以“核心范式 C 互操作”作为首章）；补 1.2 新特性入口；文档表按“第一次使用 / 查语法 / 迁移 / 内部”分组 |
| 索引 | `examples/README.md` | 补 `70_const_key_fold`、`71_iface_subscript` 行；与矩阵 27 行一致 |
| 术语 | `docs/glossary.md` | 补/校准 `index`、接口值下标、常量键折叠、包根 `c-boundary`、`leaks` 键 |
| 专题 | `guide-for-c-programmers.md` | 保留 C-first 定位；只检查每个 C 块后是否有对应 Ct 块与“C 对照”标签 |
| 专题 | `memory-guide.md` | 保留指针层定位与“新代码先读 guide”声明；不重排为入门 |
| 专题 | `idioms.md` / `patterns.md` | 已值优先；补 1.2 新特性的惯用写法入口（I1/I2/`println`） |
| 专题 | `package-guide.md` | 补 `c-boundary` / `leaks` 包清单键与 D-032 包根覆盖子树口径 |
| 专题 | `dist.md` | 校准 1.2.0 版本串与产物 sha 占位说明（sha 以最终 dist 为准） |
| 专题 | `diagnostics/codes.md` | 与实现码表保持一致；不新增未接入的码 |

## 要求

1. 每份文档先按 DOC-105 的 IA 检查表过一遍（TOC、顶层 `##`、断号、长度、围栏 `ct`/`c`）；
2. 只改事实、链接与定位声明，不重写技术判据；
3. 跨文档链接必须可解析；示例索引与特性矩阵不得出现 `README —` / 缺行；
4. 1.2 新特性必须在“导航/术语/索引”三处至少各有一个入口。

## 验收

- `python3 test/docs/check-docs.py` + `--selftest` OK；
- `python3 tools/check-feature-matrix.py` OK；
- `examples/README` 行数与 `examples/*/` 目录一致；矩阵无缺行；
- glossary 的新术语能在 spec 找到对应章节；
- `package-guide` / `dist` 的 1.2 口径与 `D-032`、卡 §7 一致。

## 不做

- 不改 `README.md`/`README.en.md`/`tutorial.md`/`language-spec.md`（各自 issue 覆盖）；
- 不改代码、测试、seed、`AGENTS.md`、版本号；不 push、不打 tag。

## 关联

- [DOC-101](doc-101-readme-first-impression.md)、[DOC-102](doc-102-tutorial-entry-structure.md)、
  [DOC-103](doc-103-spec-generation-and-coverage.md)、[DOC-105](doc-105-docs-structure-scan.md)
