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
