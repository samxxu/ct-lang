# 变更日志 / Changelog

> 本文件记录已打 tag 的版本；中文为准，命令与标识符保持原样。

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
