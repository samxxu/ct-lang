# S0.5-01 TSV 数据修复报告（进行中）

> 2026-12-12；锚 `c7eebc1b8` 的冻结 TSV 之上做 S0.5-01。
> 目标：存活类型 `owner != '-'`、`c_name != '-'`。

## 1 已完成

`c_name='-'` 清零：7 个存活类型补 ABI 名（4 个 `not-a-type` phantom 保留 `-`）。

| 源名 | c_name | 依据 |
| --- | --- | --- |
| `BuiltinLayer` | `BuiltinLayer` | 现有 C `struct BuiltinLayer` |
| `CheckOpts` | `ct_CheckOpts` | 现有 C `struct ct_CheckOpts` |
| `Emitter` | `Emitter` | 现有 C `struct Emitter` |
| `ExprTypes` | `ct_ExprTypes` | 现有 C `struct ct_ExprTypes` |
| `Parser` | `Parser` | 现有 C `struct Parser` |

```text
$ python3 tools/check-oo-ddr.py --report
c_name_dash=0
```

## 2 owner 分类

`owner='-'` 已从 335 降到 125 行，按 kind：

| kind | 行数 | 判定规则 |
| --- | ---: | --- |
| host | 119 | 自身拥有（`owner=target`） |
| value | 15 | 自身拥有或工厂 |
| type_with_static | 8 | 自身拥有 |
| session | 7 | 自身拥有 |
| other | 5 | 逐行判 |
| row | 153 | 宿主（`struct X *owner`、同文件 host、或 review_note 明示） |
| dto_no_instance | 28 | 宿主（同上） |

149 行已按“自身拥有”填写（host/value/type_with_static/session）；其余 66 行已按 `struct X *owner`（5）、同文件唯一 host/session（60）、review_note 明示（1）填写；剩余 125 行 row/dto/other 需逐行定宿主。

## 3 已完成的可信宿主推断

```text
field `struct X *owner`       6 行（CNameTable -> Symbols 等）
同文件唯一 host/session       63 行（如 EmitName 13、ExprCoreNs 4）
review_note 明示              8 行
```

## 4 下一步

1. 已填 149 行自决 owner；
2. 剩余 125 行按 `file + kind` 生成候选宿主表，REV 复核后写入；
3. 全量跑 `check-oo-ddr.py --report` 得 `owner_dash=0`；
4. 更新 S0-01 冻结记录（TSV sha 由 `2aa8a31e…` 变为 `fd003b01…`，S0.5-01 变更属预期）。

**S0.5-01 未完成；c_name 已清零，owner 仍 125。**
