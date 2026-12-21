# SH-167 · `.m.ct` 宏 ABI 错位与 `ABI_HASH` 只哈希名字

| 项 | 值 |
| --- | --- |
| 模块 | build / ABI |
| 严重度 | **High** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | 01-21～22（master-schedule §5.2） |
| 来源 | [边界审计](../../docs/reviews/2026-12-11-antigravity-boundary-audit-evaluation.md) B-4 |

## 现象

`.m.ct`/`.shim.h`：

```c
#define float double
```

导致：

- `.abi.h` 声明 `float ct_lib_scale(float)`；
- `.o` 实际编译成 `double ct_lib_scale(double)`；
- consumer 调用约定错位；
- 无警告。

`ABI_HASH` 只哈希函数名：

```c
int api(int);
double api(const char*, long, double);
```

hash 相同，无法检测签名破坏。

## 修复

- `.m.ct`/`.shim.h` 禁止重定义 C 关键字/导出符号；
- `--lib` 编译一个 `#include ".abi.h"` 的验证 TU；
- `ABI_HASH` 纳入返回类型/参数类型/arity/qualifier；
- `nm` 与 `.abi.h` 交叉校验。

## 验收

- `#define float double` 负例被拒绝；
- 同名不同签名 → `ABI_HASH` 不同；
- consumer 正例；
- 不改变合法映射。

## 补充（2026-12-11）

- `{a, bc}` 与 `{ab, c}` 产生相同 `ABI_HASH`；
- 同名不同签名（`int calc(int,int)` vs `double calc(const char*)`）hash 相同；
- 需按 entry 分隔哈希 return/name/params。

## 处置（DEV，2026-12-21）

- `EmitHeader.write_abi_header` 的 FNV-1a 摘要改为按条目折叠：名字 → 返回类型 → 每个参数类型，字段间插入 `0x1f`/`0x1c` 分隔符，跨条目不串味（`{a,bc}` 与 `{ab,c}` 在类型序列上本就同签名，参数名不是 C ABI 的一部分，故不参与）。
- 关键字重定义项实测已由既有 `.shim.h` 校验拒绝（`#define double float` 构建非零退出）。
- 红证：`test/ast/sh167_abi_hash_sig.sh`（`baseline: fdc5a31ea`；同名不同签名与参数类型变化两项 hash 相同）。
- 绿灯：夹具 4/4；`check-seed` 两轮逐字节；`g1`；p39 `lib.expected.abi.h` 重签（`0x9a138d92`）；p88 `emitted_after` 重 pin 193407；`check-all` 16 硬门禁通过。
