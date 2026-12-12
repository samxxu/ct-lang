# OO 前置红单（B6）

> 在 OO 门禁全绿前修复；不混入 OO 语义批。

## 当前 6 条

| # | 对象 | 报告 | 处理 |
| --- | --- | --- | --- |
| 1 | `ct_AmalgamTrim` | fields 16 > pinned 15 | 源名改 `AmalgamTrim`；字段容量单独决定 |
| 2 | `Parser` | methods 17 > pinned 14 | 方法容量/拆分决定 |
| 3 | `LowerSession` | methods 160 > pinned 159 | 方法容量/拆分决定 |
| 4 | `PkgInstall` | methods 16 > pinned 15 | 方法容量/拆分决定 |
| 5 | `ct_OwnDecl` | new type 17 > 12 | 它是 host facade，合并到 `OwnHost`；不保留 `OwnDecl` 类型，17>12 随类型删除消失 |
| 6 | `ct_OwnType` | new type 13 > 12 | REF-3c companion 新增；并入 companion 或拆方法，不抬 pin |

**决定：B6b 三条容量红在 S7 前修复；分别立案，采用结构拆分/companion，不接受 baseline 放宽。**

**决定：`AmalgamTrim` 的 fields 16>15 采取“移一个字段到 companion”；不删字段、不抬 pin。**

## 命名

- `ct_AmalgamTrim` → `AmalgamTrim`；
- `ct_OwnDecl` → 合并到 `OwnHost`，不保留 `OwnDecl`；
- `Parser` / `LowerSession` / `PkgInstall` 已是 PascalCase，不因本项改名。

## 顺序

1. 命名两项先做（不改变行为）；
2. 六条容量/拆分逐条 DDR；
3. 每项单独提交、单独 `type_cap_report --check`；
4. 六条全绿后才接 OO 门禁。

## 验收

```sh
python3 tools/type_cap_report.py --check
# 0 violations
```

不得用 `--write-baseline` 掩盖。
