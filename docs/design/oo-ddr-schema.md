# DDR schema 与 join（S0-03）

## 1 TSV 列

在 `type-spec.tsv` 末尾追加：

| 列 | 值 |
| --- | --- |
| `ddr` | DDR 文件路径；排除行为 `-` |
| `ddr_signed` | `ARCH YYYY-MM-DD` 必填；`REV YYYY-MM-DD` 可选 |

## 2 路径

- 默认：`docs/design/ddr/<Type>.md`；
- row/DTO 允许一页多行，文件内用 `## <Type>` 分节；
- 一个 DDR 可覆盖多个类型，但每行必须能 join 到唯一 `## <Type>`；
- 38 行排除：34 `kind_after=deleted` + 4 `drop-phantom-row`，`ddr=-`、`ddr_signed=-`。

## 3 必填段

DDR 必须含 Playbook §4 的 17 项：

```text
类型 / 文件 / 分类 / 责任 / 不变量 / 状态归属 / 生命周期 /
依赖及注入 / 对外接口 / 变化点 / 模式 / 为什么是它 /
为什么不是更简单写法 / 为什么不是别的模式 / 结构后果 /
测试策略 / C 名映射
```

## 4 分类映射

| kind_after | DDR 分类 |
| --- | --- |
| host | object |
| session | session |
| row / dto_no_instance | row |
| value | value |
| type_with_static | namespace |
| other | ARCH 逐项定义；默认 `other` |

## 5 校验

`tools/check-oo-ddr.py --check`：

- 517 存活全覆盖；38 排除；
- `ddr` 存在且可读；
- `ddr_signed` 含 ARCH；
- 17 项非空；
- `owner != '-'`；`c_name != '-'`；
- 38 排除行没有 `ddr`；
- 3 条负例变红。

## 6 单写者

- schema/join：ARCH `lead`；
- checker：DEV `dev-v136`；
- 同一文件不允许两人同时写。
