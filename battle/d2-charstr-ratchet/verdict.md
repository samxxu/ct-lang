---
id: d2-charstr-ratchet
head: 27335d28b
round: 1
---

# battle/d2-charstr-ratchet 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`）；`verify.json` 四条 E1 已 `--rerun` 复现。

## 1 逐条判定

| 判据 | 内容 | 判定 | 依据 |
| --- | --- | --- | --- |
| J-1 | 两种形参的实际增量 | **成立** | `char *` 285→286（P1）/ `void *` 0→4（P2） |
| J-2 | D2 收益是否相同 | **成立（都 10→7）** | `d2_build_realloc.sh` 实测 |
| J-3 | 登记例外的先例 | **成立** | `Symbols.type.ct` 的 `void *` 15→29 已在 libc-ratchet pin |
| J-4 | 对 seed/p88/type_cap 的影响 | **成立（两者同）** | slice ⑫ 分支实测 |

## 2 裁定

**P2 胜出，但附加一条让路规则：**

1. D2 的收敛 grower **一律用 `void *` 基址形参**（`void *rows`）：`char *` 基线**不得**为 D2 涨价；
   新增的 `void *` 按 `libc-ratchet-baseline.tsv` 的手工 pin 格式登记并在卡面写明理由
   （与 `Symbols.type.ct` 先例同形）。
2. 若某单元的 `void *` 已接近其「只降不升」意义的上限，允许该单元**改用类型化形参**，
   但只对**非 `char *`** 类型（`int *`、`struct X *` 等）——这些不属 SH-227 的域。
3. `char *` 棘轮本身不改口径（仍是只降不升、无例外）。

## 3 后续

- 关本 battle；slice ⑫（`AmalgamWriter`）按 `void *` 形参重做：build 域 `realloc` 10 → 7，
  `char *` 保持 285，`void *` 0 → 4 登记。
- SH-195 卡追加本规则一句：「D2 收敛的通用 grower 用 `void *` 基址；`char *` 基线不因 D2 变动」。
