---
id: SH-216
title: "内存模型七要素测试矩阵余缺（M0 REQ-5 落表后的差格）"
status: verified
area: selfhost
severity: P2
opened: 2026-12-16
confirmed-by: REQ（M0 定标 REQ-5）
---

| 项 | 值 |
| --- | --- |
| 模块 | `test/memory` / 内存模型 |
| 严重度 | P2 |
| 状态 | **verified** |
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

## 处置（DEV，2026-12-24）

- 负例（`test/errors/`，走既有负例驱动 `run.sh`）新增 5 组（`.ct` + `.expected-err`）：
  - `value_shallow_assign.ct` / `value_shallow_decl.ct` / `value_shallow_return.ct`
    —— §2 含 owning `String` 字段的按值 struct 不得整结构拷贝（E-LANG-001 三个位点：赋值 / 声明初始化 / 返回）
  - `str_field_decl.ct` —— §7.1 `Str` 不得作 struct 字段
  - `ptr_assign_int.ct` —— §8.1 裸指针不接受整数字面量赋值
- 正例索引：`borrow` 行补 `62_borrow_handback`、`64_borrow_return_field`
  （均为实存、由 check-ast 语料执行的 borrow 夹具）；`own` 行原「负例差 1」与实列 2 条不符，改为满。
- `test/memory/README.md`：5 行「缺口」列改为满；缺口处置段重写（`Rc`/`Arc`/`Weak` 仍待 M2/2.0 落地补齐）。
- 矩阵计数（卡面验收脚本）：值 2/3、`own` 4/2、`Str` 3/2、裸指针 2/2、`borrow` 3/2（`Rc`/`Arc`/`Weak` 豁免）。

验证：

```console
$ sh test/errors/run.sh <ct>
test/errors: 41 active, 26 retired (of 67 pairs)
test/errors: OK
```

- `python3 test/docs/check-docs.py` OK；`bash tools/check.sh g6` OK；完整 `check-all` 由 CI 全量验证。

- 补（2026-12-24 晚，因 CI 红）：`ptr_assign_int.ct` 的期望诊断含 `assignment:`，命中
  SH-118 `p118/fp-all` 的 B 词表（负例不是 legal 语料）→ `test/ast/p118_skip.tsv` 增一行
  （with reason）。补后 `sh test/ast/p118_fp_all.sh <ct>` →
  `OK p118/fp (0 B diagnostics; checked 1757 legal .ct, skipped 48, corpus 1805)`。
  教训：test-only 变更当时未跑完整 `check-all`，51348c886 的 CI ubuntu-clang-smoke 即因此红。

## 复核（checker-sh216 / REV，2026-12-27）—— 通过，verified

复核对象：main HEAD `352a4e39b`（代码 HEAD `1b2db3cd4`；其后的 `a38eeb719`、`352a4e39b` 仅 `*.md` 文档变更）。

- **矩阵计数**：卡面验收脚本实跑 → 值 2/3、`own` 4/2、`Str` 3/2、裸指针 2/2、`borrow` 3/2；`Rc` 0/0、`Arc`/`Weak` 0/0（按 §13 豁免）。除豁免项外每要素正 ≥2、负 ≥2。README 索引的 14 个 `test/ast/*/prog.ct` 正例、6 个 `test/ast/errors/*.ct` 负例、5 个 `test/errors/*.ct` 负例全部实存。
- **负例驱动**：`sh test/errors/run.sh <seed-ct>` → `41 active, 26 retired (of 67 pairs)` + `OK`；`sh test/errors/selftest.sh` → OK。5 个新负例均在 active（不在 `retired.tsv`），逐个直接编译 rc=1 且诊断含各自 pinned 文本。
- **P118 skip**：`test/ast/p118_skip.tsv:55` 有 `test/errors/ptr_assign_int.ct` 行并写明原因；`sh test/ast/p118_fp_all.sh <ct>` → `OK p118/fp (0 B diagnostics; checked 1758 legal .ct, skipped 48, corpus 1806)`。
- **CI**：`gh run view 52042930985`（代码 HEAD `1b2db3cd4`，含 `acfe159c4`）conclusion `success`，`macos-clang` / `ubuntu-gcc` / `ubuntu-clang-smoke` 三 job success；日志 `check-all: OK (19 hard gates green)`、`test/errors: 41 active, 26 retired (of 67 pairs)`。
- **补正**：复核前卡面状态仍写 open（DEV 收口时未置 verified）；本次仅改本卡状态并追加本节，未改源码/其他卡。

**结论**：矩阵缺口（值/`Str`/裸指针/`borrow`）已补齐、负例由既有驱动判定为 active、P118 与 `check-all` 均绿，SH-216 置 **verified**。
