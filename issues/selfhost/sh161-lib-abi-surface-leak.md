# SH-161 · `ct build --lib` ABI 面泄漏

| 项 | 值 |
| --- | --- |
| 模块 | build / ABI |
| 严重度 | **High** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | GATE-SEC 01-17～21（2026-12-16 D-19/D-24 同步；起点微调待 REV 裁决 5，dispatch §2） |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-7 |

## 现象

`--lib` 可将以下写进 `.abi.h`/archive：

- `const struct Secret`（未前向声明）；
- `String *` / `Box<int> *`；
- `const struct lib_Greeter_vtbl *`；
- `int (*)(struct Secret)`；
- `.h.ct` 的 shim 符号；
- 未契约的 `pub` 函数/方法/bridge。

`-fvisibility=hidden` 对静态 `.a` 内的全局符号无效；`nonroot` 打印 `error:` 后仍 `rc=0`。

## 修复

- 统一 `build_checks_lib_scan` 与 `bca_type_reason` 的 qualifier-stripping 递归校验；
- 拒绝 `_vtbl`/`_iface`/`String`/`Box_`/by-value struct；
- 所有 unit 的 shim 一律拒绝 `--lib`；
- archive 只导出 `.abi.h` 声明的符号；
- `nonroot` 必须非零退出。

## 验收

- 5 类类型负例全红；
- shim 符号负例红；
- `nm -g` 与 `.abi.h` 精确一致；
- C consumer 正例；
- `.abi.c` 不泄漏私有布局。

## 补充（2026-12-11）

- `.abi.h` 缺 `size_t`/stdint 自包含；
- archive 可导出未契约的 `pub`/method/bridge；
- `ABI_HASH` 全签名问题归 SH-167。

## 补充（2026-12-11）

- `.abi.h` 未 include `<stdint.h>`/`<stddef.h>`，`size_t`/`uint32_t` 不可独立编译；
- `const struct Item *` 未前向声明；
- `enum E;` 在 `-Wpedantic` 下非法；
- archive 的 131 个内部/vtable/bridge 符号仍可从 `.a` 链接；
- 多 archive `--whole-archive`/`.so` 会重复定义 core 符号。

## 与 D-038 契约冲突（2026-12-21，DEV 记录）

本卡两条要求在实测中与已签收契约相冲突，实施前须 REQ/ARCH 重裁：

1. **archive 只导出 `.abi.h` 声明的符号** —— `docs/package-guide.md:254` 与 D-038 §2.5 已签收相反结论：「`nm -g` 面 ⊋ 导出面，只有 `.abi.h` 的声明是 ABI」；`test/modules/p39_lib/expected.internal`（120 行）与 p39 r5 按此固定。按本卡改会让 p39 r5/r6 与 lib_contract 基线整体失效。
2. **拒绝私有类型出现在导出签名** —— 既有 p39 夹具 `test/modules/p39_lib/lib.h.ct` 的 `struct Point` 为私有类型且经 `point_x(struct Point *)` 导出，r3/r4/r5 依赖它；实现后三探针即红。opaque 指针导出是现行合法形态。

实测证据：`test/ast/sh161_lib_abi_surface.sh` 在 `baseline: 1713903ce` 上 3/6 通过（普通构建、`.abi.h` 独立编译、nonroot 非零退出）；nm 超集与私有类型拒绝两项失败。加入「私有类型必拒」后 p39 r3/r4/r5 变红，故已回退。

建议：本卡拆为 (a) nonroot 非零退出（已满足，补夹具即可）与 (b) 其余条款交由 REQ/ARCH 与 D-038 一并重裁；不擅自改 ABI 语义。

## 裁决与收口（2026-12-22）

**battle `sh161-abi-surface`（EDITOR 采 C）**：现行 ABI 定义不变——`.abi.h` 的声明是唯一 ABI，`nm -g` 面为超集（`docs/package-guide.md:254`、D-038 §2.5/`:37`/`:46`）。本卡的「`nm` 面 == 导出面」「拒绝私有类型导出」两项与已签收契约相反，作为**契约变更提案**登记，须 REQ/ARCH 出具 decision 并由用户签字后才能实施。

**本轮交付（C 的可执行部分）**：`test/ast/sh161_abi_header_selfcontained.sh`（`9d093237c`）断言：

1. `.abi.h` 在 `-std=c99 -pedantic-errors` 下**独立编译**通过；
2. 头内引用到的每个 `struct tag` 都**已在头内声明**（前向声明）；
3. 头内**不携带任何布局**（无字段声明）。

实测当前实现三项全部满足（`4/4` 通过），故该夹具作为**回归保护**而非红证。

**待裁决**：契约变更提案（`nm` 面收敛 / 私有类型导出规则）需 REQ/ARCH 的 decision；在此之前不改变 ABI 语义。

> **账实核查（2026-12-22）**：已完成 nonroot 非零退出（1713903ce 夹具覆盖）、`.abi.h` 自包含/前向声明/无布局回归夹具（777d515da、9d093237c）、ABI 面口径 battle 裁决（2967fa4d1）与 C 项交付记录（9fa1c500e）；未完成「5 类类型负例全红」「shim 符号负例红」「`nm -g` 与 `.abi.h` 精确一致」——后两项与已签收 D-038 契约相反，已按 battle 裁决登记为契约变更提案，待 REQ/ARCH decision 与用户签字后实施。
