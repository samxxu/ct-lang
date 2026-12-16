---
id: SH-216
title: "内存模型七要素测试矩阵余缺（M0 REQ-5 落表后的差格）"
status: open
area: selfhost
severity: P2
opened: 2026-12-16
confirmed-by: REQ（M0 定标 REQ-5）
---

| 项 | 值 |
| --- | --- |
| 模块 | `test/memory` / 内存模型 |
| 严重度 | P2 |
| 状态 | **open** |
| 窗口 | 随 M1/M2 批间空隙清（本卡自带窗口；2026-12-16 battle `slot-pick-20261216` R2 登记） |
| 锚点 | M0 双签（2026-12-15/16），`02c03e5d3` |

> 2026-12-16：本卡原只有 front-matter `status:`/`severity:`，没有 `| 状态 |` 表格行，
> 台账与排期扫描器（扫表格行）会漏掉它——`g6` 报 open=50 而表格扫描只数到 49，差额即本卡。
> 补上表格行只为可枚举，不改判定；窗口仍是「随 M1/M2 批间空隙」，未占独立窗。

# SH-216 · 内存模型测试矩阵余缺

## 来源

M0 双签（2026-12-15/16）的 REQ-5 定标要求「新增 `test/memory/<element>/`，七要素
每格 ≥2 正 ≥2 负」。落表见 [`test/memory/README.md`](../../test/memory/README.md)。

## 现状

表已建，既有夹具已索引；**以下格子不足**：

| 要素 | 现正 / 现负 | 差 |
| --- | --- | --- |
| 值 | 2 / 0 | 负例 ×2 |
| `own` | 4 / 2 | 满 |
| `Str` | 3 / 1 | 负例 ×1 |
| 裸指针 / `unsafe` | 2 / 1 | 负例 ×1 |
| `borrow` | 1 / 2 | 正例 ×1 |
| `Rc` / `Arc` / `Weak` | 0 / 0 | **属 M2 / 2.0，落地时补**（规范 §13 豁免未实现项） |

## 处置

1. 值 / `Str` / 裸指针 / `borrow` 四格：按 `test/memory/<element>/` 补到 ≥2 正
   ≥2 负，负例可复用 `test/errors` 前缀诊断机制；
2. `Rc`/`Arc`/`Weak`：不为它们提前造假夹具——按规范 §13，落地（M2 / 2.0）时
   补齐；落地卡必须引用本卡；
3. 本卡不阻断 M1（M1 的四卡是 SH-156/153/155/165-166），随 M1/M2 批间空隙清。

## 验收

```console
$ python3 - <<'PY'
import pathlib, re
rows=[l for l in pathlib.Path('test/memory/README.md').read_text().splitlines() if l.startswith('| ') and '规范节' not in l and '---' not in l]
for r in rows:
    c=[x.strip() for x in r.strip('|').split('|')]
    print(c[0], '| 正:', len(re.findall(r'`[^`]+`', c[2])), '| 负:', len(re.findall(r'`[^`]+`', c[3])))
PY
```

每要素（`Rc`/`Arc`/`Weak` 除外）正 ≥2、负 ≥2。
