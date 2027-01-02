# `ct lint` P1 规则注册表 schema（冻结）

| 项 | 值 |
| --- | --- |
| 状态 | **冻结 v1**（2027-01-03，SH231-P1-SCHEMA） |
| 卡 | [SH-231 `ct lint` P1](../../issues/selfhost/sh231-ct-lint-p1.md) |
| 数据文件 | `tools/gates/ct_lint_rules.tsv` |
| 消费端 | Python 门禁 `tools/gates/ct_lint_rules_check.py`；Ct 子命令 `ct lint --rules`（`selfhost/ct-ast/lint/Lint.h.ct`） |
| 夹具 | `test/ast/sh231_lint_schema.sh`（接 `selfhost/check-ast.sh` gate 8） |

本文件是规则注册表的唯一 schema 事实源。规则定义只落数据文件，Python 门禁与
`ct lint` 各自读取同一份 TSV；任何一端不得在代码里另立规则表。改动 schema（列增删、
枚举扩张、ID 规则）必须走新决定并同步本文件、验证脚本与夹具，不得静默改列。

## 1 文件与编码

- 路径：`tools/gates/ct_lint_rules.tsv`；UTF-8，LF 换行。
- 注释行：以 `#` 开头（整行忽略）；空行忽略。
- 数据行：固定 **8 列**，TAB（`\t`）分隔，列序不可变；字段内不得含 TAB 或换行。
- 第一条数据行是 `CT-STYLE-001`；P1 固定九条 `CT-STYLE-001`…`CT-STYLE-009`。

## 2 列定义（schema v1）

| # | 列 | 约束 |
| --- | --- | --- |
| 1 | `rule_id` | 匹配 `^CT-STYLE-[0-9]{3}$`，全表唯一；P1 必须有 001–009 |
| 2 | `severity` | `error` \| `warn` \| `info` |
| 3 | `category` | P1 冻结八类：`libc-direct`、`manual-memory`、`dispatch-chain`、`container-shape`、`function-shape`、`naming`、`callback-style`、`synthetic-cast` |
| 4 | `signal` | 既有门禁信号名，逗号分隔；无对应写 `-`。P1 允许：`libc_ratchet`、`dogfood_adt`、`free_fn_check`、`check_naming` |
| 5 | `title` | 非空短标题，无 `TBD`/`TODO` 占位 |
| 6 | `message` | 非空诊断文案（人读报告与 JSON 的 `message`），无占位 |
| 7 | `fix_hint` | 非空修复建议（人读报告的 `→ 建议` 与 JSON 的 `fix_hint`），无占位 |
| 8 | `autofix` | `yes` \| `no`（P1 全为 `no`；P3 `--fix` 再启用 `yes`） |

## 3 P1 九条规则（ID ↔ 类别 ↔ 信号）

| ID | category | signal | 内容 |
| --- | --- | --- | --- |
| `CT-STYLE-001` | libc-direct | libc_ratchet | `strcmp`/`strlen` 直调 |
| `CT-STYLE-002` | libc-direct | libc_ratchet | `snprintf` 文本构造 |
| `CT-STYLE-003` | manual-memory | libc_ratchet | `malloc`/`free` 手工内存 |
| `CT-STYLE-004` | dispatch-chain | dogfood_adt | ≥3 分支 tag/kind if-else 链 |
| `CT-STYLE-005` | container-shape | libc_ratchet | 并行数组 / 手工 `realloc` 扩容 |
| `CT-STYLE-006` | function-shape | free_fn_check | 首参本包类型指针的自由函数 |
| `CT-STYLE-007` | naming | check_naming | `ct_` 小写前缀 / `xxx_new` 命名族 |
| `CT-STYLE-008` | callback-style | - | `void *env` 回调风格 |
| `CT-STYLE-009` | synthetic-cast | dogfood_adt | `match ((Enum){ .tag = ... })` 合成 cast |

## 4 双端读取契约

- **Python 门禁**：`python3 tools/gates/ct_lint_rules_check.py [--root R]` 校验本 schema
  与 P1 编号；`--selftest` 覆盖缺列、重复 ID、非法 severity/category/autofix、空字段、
  占位文案、非法 ID、未知 signal、缺 P1 编号与缺文件十类负例。g1 内调用。
- **Ct 端**：`ct lint --rules [--registry PATH]` 从默认路径 `tools/gates/ct_lint_rules.tsv`
  读取并校验每行恰为 8 列；输出 `rule_id<TAB>severity<TAB>autofix` 九行与汇总
  `lint: N rules (schema v1)`。缺文件返回 2、行畸形或空表返回 1、无参数返回 2。
- 两端只共享本数据文件，不共享实现；任一端新增读取逻辑时必须遵守本节列序。

## 5 与后续片的关系

本片只冻结 schema 与模块/子命令骨架；九条规则的 AST 检测、双格式输出、压制注释
（`/* ct-style: allow CT-STYLE-NNN -- <理由≥8字符> */`）与 `--ratchet`/`--write-baseline`
由后续队列片实现，均复用本文件与 `lint/` 模块，不新增注册表。
