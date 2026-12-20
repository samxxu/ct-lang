# MEM-OWN M2 收口报告

- 日期：2026-12-20
- 状态：**DEV 提前交付，待 REV**
- 依据：[memory-model-roadmap](memory-model-roadmap.md) §1 M2；[master-schedule](master-schedule.md) §5.2

## 交付

| 项 | 证据 |
| --- | --- |
| LANG-72 `?` owning payload over-retain | `lang72_try_owning.sh` 通过；LANG-72 verified（v1.7.18） |
| `Rc<T>` 布局别名（M2） | `test/ast/lang67_rc_alias.sh` → `lang67/rc-alias: 8 passed, 0 failed`；`Rc<T>`/`core::Rc<T>` 同 `Box<T>` 布局/符号；`Arc`/`Weak` 1.x 报 E-LANG-005 |
| RC 分类 | [memory-model](../memory-model.md) §1 表/§4.5/§4.6：`Box`/`Rc` 非原子，`Arc`/`Weak` 仅 2.0 目标语义；1.x 未实现项不当作可用 |
| OOM 语义 | `sh test/memory/sh155_oom/run.sh` → all 7 core constructors abort with live String count 0；SH-155 verified；memory-model §5 契约表 |

## 复跑

```console
$ bash test/ast/lang67_rc_alias.sh .temp/m2/ct-c9
lang67/rc-alias: 8 passed, 0 failed
$ bash test/ast/lang72_try_owning.sh .temp/m2/ct-c9
error payload held once (refs=1)
nothing leaks after release (live=0)
$ sh test/memory/sh155_oom/run.sh .temp/m2/ct-c9
sh155oom: OK
```

## 结论

M2 的当前窗口交付项已提前完成：LANG-72、Rc 别名、RC 分类口径、OOM 语义与注入夹具均已落并复跑通过。`Arc`/`Weak` 按用户裁定留在 2.0。待 REV 复核后按 roadmap 收口；LANG-73 迁移窗口不变。
