# ABI 所有权/错误路径夹具计划

| 项 | 值 |
| --- | --- |
| 状态 | 方案（2026-12-10），待 A1 实现 |
| 依据 | [D-055](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-055.md) D5–D7 · [D-080](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-080.md) |
| 目标 | 证明 ABI wrapper 不隐藏所有权；构造/析构由作者配对；错误路径不清理 |
| 门禁 | `check-abi-quality.sh`，A1 接入 |

## 1 D-055 的既有契约

- A wrapper：`struct T *ct_T_m(struct T *self, ...)`；
- wrapper **不分配、不 retain、不 release** receiver；`self` 是借用；
- B `ct_StepObj_from_T`：只分配 wrapper，不 retain `self`；失败返回 `0`；
- `ct_StepObj_free`：只释放 wrapper，不释放底层；`free(0)` no-op；
- 构造/析构由作者用 `ABI static new/free` 提供，不自动合成；
- 错误只能由返回值/out/哨兵表达。

## 2 夹具 A：单实现

`test/ast/abi_owner/a/`

- `Counter` 有 `ABI static new` / `ABI static free` / `live()` / `step(n)`；
- C consumer：
  1. `new` 后 live=1；
  2. 调 `ct_Counter_step` 多次；
  3. 每次后 live 仍=1；
  4. `free` 后 live=0；
- 静态检查生成 `.abi.c`：
  - wrapper body 不含 `retain`/`release`/`free` 作用于 receiver；
  - 不含隐藏 `malloc`。

## 3 夹具 B：两实现分派

`test/ast/abi_owner/b/`

- `Counter` / `Other` 两个 impl，B 分派；
- `ct_StepObj_from_Counter`：
  - wrapper 分配成功；
  - **不 retain** `Counter`；
  - 失败返回 `0`（静态检查 `if (!obj) return 0;`）；
- `ct_StepObj_step` 调底层，不释放；
- `ct_StepObj_free`：
  - 只释放 wrapper；
  - 不调用 `Counter_free`；
  - `free(0)` no-op；
- consumer：
  1. `Counter_new` live=1；
  2. `StepObj_from` 后 live=1；
  3. 调 `StepObj_step` 后 live=1；
  4. `StepObj_free` 后 live=1（底层仍在）；
  5. 直接调 `Counter_step` 仍可；
  6. `Counter_free` 后 live=0。

## 4 夹具 C：错误路径

`test/ast/abi_owner/err/`

- ABI 方法返回错误码 / `out` 参数；
- wrapper 必须原样传递返回值；
- 不得在错误分支 release receiver / free 输出；
- consumer 检查：
  - 错误码不变；
  - receiver live 不变；
  - 输出指针未被 wrapper 释放。

## 5 夹具 D：构造失败

- `ABI static new` 失败返回 `NULL`；
- consumer 检查 `NULL` 后不调用 wrapper；
- 不在 wrapper 里补 `NULL` 检查（D-055：NULL 是调用方违约）；
- B `StepObj_from` 失败返回 `0`；
- 分配失败注入暂不做（避免编译器 `malloc` 绑定），先静态检查失败分支。

## 6 静态检查

对生成的 `.abi.c`：

- A wrapper 不含 `retain`/`release`/`free` 作用于 receiver；
- B `from` 不含 `retain`；
- B `free` 不含底层 `free`；
- `free(0)` 有 guard；
- 错误分支无隐藏 cleanup；
- `ct_StepObj` 布局只在 `.abi.c`。

## 7 运行时检查

- live counter / allocation counter；
- ASan + LSan；
- `leaks --atExit`；
- C consumer 编译/运行；
- GCC + Clang。

## 8 验收

- A/B/C/D 全部 fixture 通过；
- 静态 grep 无隐藏 retain/release/free；
- live counter 断言；
- 无泄漏/无 UB；
- 新 fixture 失败即红；
- 不手改 `.abi.c`。

## 9 排期

| 阶段 | 日期 | 交付 |
| --- | --- | --- |
| A1a | 12-22～24 | A/B fixture + live counter |
| A1b | 12-25～31 | C/D 错误路径/构造失败 |
| A2 | 2027-01-05～09 | GCC/Clang + consumer + 静态检查 |
| A3 | 01-12～16 | 接 `check-abi-quality.sh` |

## 10 不做什么

- 不要求 wrapper retain/release receiver；
- 不自动合成构造/析构；
- 不把 NULL receiver 变成定义行为；
- 不引入 errno/异常；
- 不手改 `.abi.c`。
