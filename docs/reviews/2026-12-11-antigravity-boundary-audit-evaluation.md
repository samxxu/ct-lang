# Antigravity 边界安全审计评估（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity Prompt 2：C 边界 / FFI / ABI / 运行时安全 |
| 结论 | 大部分成立；新增 1 个 P0、3 个 P1；其余合并或按契约处理 |
| 性质 | 只读评估；不改代码、不 bump |

## 1 新立案

| ID | 发现 | 级别 | Issue |
| --- | --- | --- | --- |
| B-1 | 文件名未转义进入 `#line`，可注入任意 C/constructor | **Critical** | [SH-164](../../issues/selfhost/sh164-line-filename-injection.md) |
| B-2 | `Str.printf`/`String.printf` 把运行时数据当格式串 | **High** | [SH-165](../../issues/selfhost/sh165-runtime-format-string.md) |
| B-3 | `CharStr.fill`/`copy_from` 无容量参数，可栈越界 | **High** | [SH-166](../../issues/selfhost/sh166-charstr-capacity-oob.md) |
| B-4 | `.m.ct`/`.shim.h` 宏造成 ABI 静默错位；`ABI_HASH` 只哈希名字 | **High** | [SH-167](../../issues/selfhost/sh167-mct-macro-abi-hash.md) |

## 2 合并到已有 issue

| 本报告 | 合并到 | 补充 |
| --- | --- | --- |
| strict 边界空白/宏/`__attribute__`/隐式调用 | [SH-158](../../issues/selfhost/sh158-c-boundary-whitespace-bypass.md) | 补 `__attribute__((constructor))`、bare prototype、implicit call |
| `--lib` const/String/Box/vtable/fn-ptr/self-containment | [SH-161](../../issues/selfhost/sh161-lib-abi-surface-leak.md) | 补 `size_t` 自包含、archive 符号 |
| `CT_C_BOUNDARY` / 父 pkg | [SH-163](../../issues/selfhost/sh163-c-boundary-env-override.md) | 补 `CT_CORE_DIR`、`c-boundary-wrap.sh` 进程级 allow |

## 3 不新立案

| 项 | 原因 |
| --- | --- |
| B-form `<Trait>Obj` NULL/UAF | D-055：`from_*` 只借用、调用方保证 `self` 存活；NULL 是违约/UB，属硬化 |
| `Str` 悬垂 UAF | 无 borrow checker 的已知边界；归 [LANG-62](../../issues/lang/lang-62-lifetime-diagnostics.md) |
| callback `void *` 类型混淆 | C ABI 回调契约，Ct 不承诺 C 侧类型安全 |
| TOCTOU `ct_product_open` | 报告未复现，unconfirmed |
| 网络包管理 | 未运行，静态审计 |
| ASan 不可用 | 环境限制，不据此否定 PoC |

## 4 影响

- 文件名可触发构建期代码执行；
- 内置 `printf` 可被运行时数据控制格式；
- `CharStr` 低层 API 可栈越界；
- `.m.ct` 宏可让 `.abi.h` 与实际 `.o` 签名不一致；
- `ABI_HASH` 不能检测签名变化。

## 5 处置

1. SH-164 P0；
2. SH-165/166/167 P1；
3. SH-158/161/163 补项；
4. SH-157 seed、CI-20 仍为 P0/P1；
5. B-form/Str/callback 只做硬化或文档。

## 6 结论

> 这份报告最关键的贡献是 **文件名 → `#line` 注入**。
> 其余多数是已有 SH-158/161/163 的扩展；契约项不重复立案。
