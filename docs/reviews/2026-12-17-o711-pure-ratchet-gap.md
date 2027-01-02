# REV 复核：O7.11「`pure` → 0」判据已被 3 条新标签突破且无门禁守护（2026-12-17）

> 中文 · REV 席位复核记录（master-schedule §5.1「12-18～24 REV 复核窗：O7.0 证据」）
> 本文只**登记事实与判据冲突**，不改源码、不改 tag、不改门禁——处置归 REQ/REV 裁定。

## 1 复核对象与判据

[O7.11 卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) 的目标行逐字为：

> tagged **只保留 `ffi`/`entry`/`callback`/`test`，且 `pure` → 0**

同文件状态行亦记「`pure` 0；118 tagged 全 ffi/entry/callback」。
master-schedule 当前阶段行写「REF-3c O7.0–O7.11 全部完成（2026-12-11，**0 legacy / pure 0**）」。

## 2 复核结果：判据当前不成立

在 HEAD 上实测标签分布：

```console
$ grep -rn "ct-free:" selfhost/ct-ast --include=*.ct | grep -o "ct-free: *[a-z]*" | sort | uniq -c
  78 ct-free: callback
  34 ct-free: ffi
  31 ct-free: entry
   3 ct-free: pure        <-- 判据要求 0
   3 ct-free: factory
```

三条 `pure` 的位置与引入提交：

| 位置 | 内容 | 引入提交 | 日期 |
| --- | --- | --- | --- |
| `tir/TGraph.h.ct:144` | `DFS over caller-provided colour arrays; recursion` | `cecde107e` | 2026-12-14 |
| `grammar/ParseUnit.h.ct:98` | `character-class predicate for #c-name scanning` | `cecde107e` | 2026-12-14 |
| `grammar/Parser.h.ct:4545` | `bounds predicate shared by every parse_pat_arg write site` | `ffb88b4de` | 2026-12-11 |

**O7.11 交付于 2026-12-11**。两条由 `cecde107e`（SH-193，12-14）新增，
一条由 `ffb88b4de`（SH-168，12-11 同日）新增——即**判据达成后又被突破**，
不是 O7.11 当时的遗漏。

## 3 为什么没有门禁拦住

`tools/gates/free_fn_check.py:40` 把 `pure` 列为**合法类别**：

```python
CATEGORIES = ("pure", "factory", "ffi", "entry", "test", "callback")
```

即门禁只判「不新增未标自由函数」，**不判类别分布**。因此：

- `bash tools/check.sh g1` 当前**绿**（`130 tagged exception(s)`，不分类）；
- 「tagged 只保留 ffi/entry/callback/test」这条 O7.11 判据**没有任何机械门禁守着**，
  只能靠人工读源码。

这正是 SH-193 教训的同型问题：「判据写下来了，但没有东西守着它」。

## 4 附带发现：SH-193 的标签选择无依据记录

`cecde107e` 打了 10 条 `ct-free:` 标签用于清 g1 红。
[SH-193 卡](../../issues/selfhost/sh193-g1-residual-closeout.md) 记了「10 条标签」的构成，
但**全卡未出现 `pure` 一词**——即其中 2 条选了 `pure` 的理由**没有记录**。

O7.11 的判据明确排除 `pure`，SH-193 却采用了它。这个选择当时是否被审过，无从得知。

## 5 待 REQ/REV 裁定

1. **`pure` 判据是否仍然有效？** 若有效 → 这 3 条应改为 `ffi`/`entry`/`callback` 之一，
   或把函数方法化；若已废 → O7.11 卡与 master-schedule 的「pure 0」表述须改写，
   不得让文档继续声称一个不成立的数字（§6.7 V-6 精神：不一致即缺陷）。
2. **是否给 `free_fn_check.py` 加类别判据？** 加则同类问题从此可拦，
   代价是该门禁从「数量」收紧到「数量 + 类别」，须走门禁变更（带负例）。
3. **SH-193 的标签选择**是否需要补记依据？清红时选 `pure` 而非其他类别，
   影响的是「这个函数为什么必须自由」的可审计性。

## 6 未覆盖声明

- 本复核**只查类别分布**，未逐条评估这 3 个函数是否**确实**应当自由（`pure` 在语义上
  可能正是恰当的分类——问题在于 O7.11 的判据不允许它，两者是否矛盾需 REQ 判）；
- 未检查历史提交 `bed998899` 时的 38 条 `pure` 是如何归零的（O7.11 当时的归零动作
  本复核未复现）；
- 未运行 `--ratchet` 模式或 `type_level_check` 的类别口径。

- 复核：REV（2026-12-17，本会话席位；单会话偏离见 `AGENTS.md` 0.3）
