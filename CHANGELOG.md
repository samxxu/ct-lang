# 变更日志 / Changelog

> 本文件记录已打 tag 的版本；中文为准，命令与标识符保持原样。

## v1.2.4（2026-12-02，质量门禁与文档批）

### 门禁与测试

- **TEST-28 / FR-03**：`test/security/run.sh` 从“只报告”转为第 9 道硬门禁；任一探针失败
  （含 EXPECTED-FAIL 仍复现）或套件缺失都会让 `check-all.sh` 非零。nightly 新增
  `perf-sec08` 作业，固定 12.5k / 25k / 50k 三档并记录中位与倍率。
- **TEST-29**：`perf-sec08` 的两个倍率上限由 2.5× 收紧到 2.2×；v1.2.3 基线上 t25/t12.5
  为 1.85–1.91×、t50/t25 为 1.90–2.00×（本地 10 轮），收紧后连续多轮绿。
- **TEST-30**：新增 `selfhost/check-codegen-quality.sh`、`test/codegen-baseline.tsv` 与
  3 个生成 C golden。G1-T1（`-std=c11 -Wall -Wextra -Wpedantic`）在 15 个语料上硬零；
  T2 扩展集按（语料、编译器、类别）ratchet；G3 同机两次发射路径归一后逐字节一致；
  G2/G4 记录基线。`check-all.sh` 以 `--soft` 接入，macOS CI 另跑一次硬门禁。

### 文档与发布

- **DOC-117**：`E-PARSE-020` 拆分出 `E-PARSE-023`（range bound 越界）；`E-LOWER-002`
  退役后不再被源码引用；码表总数与分域计数、中英文码集合由 `check-docs` 断言；
  `lang-21/24/37` 的旧状态表述改为历史记录；`tour` 计数订正为 18 簇 80 样；
  tutorial/guide 的 4 个重复 C 代码块收敛到 language-spec 单一来源。
- **PKG-17 / FR-22**：dist tarball 增加 `LICENSE` 与 `LICENSE.EXCEPTION`；
  `docs/dist.md` 的内置层计数订正为 13，`p83_dist.sh` 与 `check-dist-install.sh`
  断言两个许可文件存在且非空。

### 说明

- 本版本同步创建 GitHub Release（`PUBLISH_TAGS` 含 `v1.2.4`）。

## v1.2.3（2026-12-02，仅 tag，不出 GitHub Release）

### 破坏性变更

- **`ct get` 不再按名字解析外部包**：本构建删除了内置官方 pin 表。
  - 裸名（如 `ct get std`）一律硬错，诊断会提示改用 git URL、本地目录或显式索引行；
  - `<publisher>/<name>`（如 `ct get ct/std@0.20.0`）必须提供 `--index <file>` 或 `CT_INDEX`；
  - `ct update` 不再把旧 `std/std` 锁行自动迁移为 `ct/std`，改为明确诊断；
  - 可用替代：`ct get https://github.com/ct-pkg/std`、`ct get ./path-to-std`、
    `ct get --index <file> ct/std@0.20.0`。

### 修复

- LANG-48：ADT 构造 payload 接受字符串字面量（`Msg.Text("hi")`），与普通调用和声明初始化一致；
  `CT_BINDING_CONVERSION=0` 仍恢复旧的 `expected/got` 硬错。
- LANG-49：`U16String.from_utf8("abc")` 端到端可用；生成的 C 直接传 immortal `struct Str`，
  消除“`ct check` 绿、`ct build` 红”；`U16String x = "abc"` 仍硬错。

### 说明

- 本版本只打 tag，不创建 GitHub Release（`PUBLISH_TAGS` 不含 `v1.2.3`）。
