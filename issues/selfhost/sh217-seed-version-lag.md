---
id: SH-217
title: "v1.8.1 的种子版本元数据滞后：bootstrap/ct-ast/main.c 仍是 1.8.0"
status: verified
area: selfhost
severity: P2
opened: 2026-12-17
confirmed-by: DEV（SH-205 重签种子时发现）
---

# SH-217 · `v1.8.1` 种子版本元数据滞后（`main.c` 仍是 `1.8.0`）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / bootstrap seed |
| 严重度 | **P2**（版本元数据错误；不影响编译正确性，但 `ct --version` 与实际发布不符） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 599cd21f5（check-seed 版本同步断言 + 负例；该时点种子/源码均为 1.8.2）、e84c8c6c2（SH-205 批次 v1.8.2 种子重签）；REV 复核窗签收挂账。
| 窗口 | 随 SH-205 批次（12-17～24 源码线空窗，D-28） |
| 锚点 | `58371c11a`（v1.8.1 提交） |

## 现象

```console
$ git show 58371c11a:bootstrap/ct-ast/main.c | grep 'CTC_VERSION "'
#define CTC_VERSION "1.8.0"      <- 种子

$ git show 58371c11a:selfhost/ct-ast/main.ct | grep 'define CTC_VERSION'
#define CTC_VERSION "1.8.1"      <- 源码
```

即 `v1.8.1` 提交里的**种子与源码版本号不一致**。用该种子构建出的编译器，
`ct --version` 会报告 `1.8.0`。

## 根因

SH-202 把 `CTC_VERSION` 从 `1.8.0` 改到 `1.8.1` 并重签了种子，但**重签用的 emitter
仍是 `1.8.0` 的冻结种子**——`gen-seed.sh` 默认以 `bootstrap/` 现有种子作 emitter，
它产出的 banner（`#define CTC_VERSION`）因此仍是旧版本。

正确做法是**两步自举**（`CT_BOOTSTRAP_CT`）：先用旧种子编出**新版本源码**得到
`v1.8.1` 编译器，再用它重签种子。SH-205 本轮重签时用两步自举，`main.c` 随即变为
`1.8.1`，`check-seed` 通过。

## 为什么 `check-seed` 当时是绿的

`check-seed` 校验的是「种子重建产物与种子逐字节一致」，而两者**都来自同一个 1.8.0
emitter**，所以自洽——它抓不到「种子落后于源码」这一层。这是本条的价值所在：
**`check-seed` 的绿不蕴含种子版本与源码同步**。

## 修复方向

随 SH-205 的种子重签一并修正（该重签已用两步自举，`main.c` 已变为 `1.8.1`）。
本条作为**过程缺陷登记**，记录「重签必须两步自举」这一判据。

## 验收

- `bootstrap/ct-ast/main.c` 的 `CTC_VERSION` 等于 `selfhost/ct-ast/main.ct` 的
  `CTC_VERSION`；
- 用种子构建的 `ct --version` 输出与 `CTC_VERSION` 相同；
- `check-seed` 两轮逐字节绿。

## 建议（交 REQ/REV）

`check-seed` 增加一条断言：**种子内的 `CTC_VERSION` 必须等于源码的 `CTC_VERSION`**
——这正是本轮 251 处失败时才会暴露的差异，但当前门禁只比对字节一致，不比对源码版本。

## 处置（DEV，2026-12-17）

- 当前种子与源码一致：`bootstrap/ct-ast/main.c` 的 `CTC_VERSION` 为 `1.8.2`，
  `selfhost/ct-ast/main.ct` 也是 `1.8.2`；种子二进制 `-v` 输出 `ct v1.8.2`。
  （本轮 SH-203 重签用的是两步自举，已修正历史滞后。）
- **门禁补齐（本提交）**：`selfhost/check-seed.sh` 新增两条断言：
  1. 种子的 `CTC_VERSION` 必须等于源码的 `CTC_VERSION`；
  2. 种子二进制 `-v` 的版本必须等于源码版本。
  另加一条负例（把种子 `main.c` 的版本改成 `0.0.0` 必须被拒绝），
  证明断言可红。
- **过程规则**：重签必须用两步自举（`CT_BOOTSTRAP_CT=... gen-seed.sh`）；
  `check-seed` 的字节一致性绿**不再等于**种子版本与源码同步（已补断言）。
- 验证：`check-seed` 全绿（128 .c + 130 .h，两轮逐字节；新断言 `ok`）。
