# MEM-OWN M2 收口报告

- 日期：2026-12-20
- 状态：**REV PASS（2026-12-20 第四轮）**
- 依据：[memory-model-roadmap](memory-model-roadmap.md) §1 M2；[master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) §5.2
- 复核：[2026-12-20-m2-rev4.md](../reviews/2026-12-20-m2-rev4.md)；修复历程见
  [rev](../reviews/2026-12-20-m2-rev.md) / [rev2](../reviews/2026-12-21-m2-rev2.md) /
  [rev3](../reviews/2026-12-20-m2-rev3.md)

## 交付

| 项 | 证据 |
| --- | --- |
| LANG-72 `?` owning payload over-retain | `test/ast/lang72_try_owning.sh` 全 ok（A1/host/field/deep/A5；`field live=1/after=0`）；修复前 `.temp/m2/ct-c13` 红证 `field live=2/after=1`；LANG-72 verified |
| `Rc<T>` 布局别名（M2） | `test/ast/lang67_rc_alias.sh` → `lang67/rc-alias: 10 passed, 0 failed`；`Rc<T>`/`core::Rc<T>` 同 `Box<T>` 布局/符号；`sizeof(Rc<T>)` 首次使用；`Arc`/`Weak` 1.x 报 E-LANG-005 |
| RC 分类 | [memory-model](../memory-model.md) §1 表/§4.5/§4.6：`Box`/`Rc` 非原子，`Arc`/`Weak` 仅 2.0 目标语义；1.x 未实现项不当作可用 |
| OOM 语义 | `sh test/memory/sh155_oom/run.sh` → all 7 core constructors abort with live String count 0；SH-155 verified；memory-model §5 契约表 |

## 复跑

```console
$ bash test/ast/lang67_rc_alias.sh .temp/m2/rev4-ct
lang67/rc-alias: 10 passed, 0 failed
$ bash test/ast/lang72_try_owning.sh .temp/m2/rev4-ct
field ok=0 refs=1 live=1
field after=0
ok   field: no leak after release
ok   A5: ASan/UBSan clean
$ sh test/memory/sh155_oom/run.sh .temp/m2/rev4-ct
sh155oom: OK
$ bash tools/check.sh g1
census: matches the recorded table (128 rows)
$ python3 tools/gates/libc_ratchet_check.py .
libc-ratchet: OK (131 units, Mode 3; strcmp=1447 strlen=394 memcpy=90 memcmp=28 snprintf=269 malloc=66 realloc=95 free=536 void *=486)
$ bash selfhost/check-all.sh
check-all: OK (16 hard gates green)
```

## 结论

M2 的当前窗口交付项已完成并经 REV 第四轮复核 PASS：LANG-72（A1–A5，含字段宿主与深链）、Rc 别名、RC 分类口径、OOM 语义与注入夹具均已落并复跑通过；完整 `check-all` 16 硬门禁绿。`Arc`/`Weak` 按用户裁定留在 2.0；LANG-73 迁移窗口不变。

## 补记（2026-12-20，LANG-72 门禁接入）

- `test/ast/lang72_try_owning.sh` 已接入 `selfhost/check-ast.sh`（A1/A2/A4/A5）。
- 复跑 `bash selfhost/check-ast.sh`：`1909 passed, 0 failed, 6 skipped`，含 `LANG-72 try owning payload`。
- 提交：`c7e6d0f47`。
