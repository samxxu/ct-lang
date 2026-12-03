# LANG-47 · `Str.ptr` 改 `const char *`（CQ-11，ABI/源码契约变更）

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（`Str`/`String`）+ selfhost（emit/ABI 头）+ ct-pkg 产物 |
| 定性 | 类型契约与 ABI 变更；从根上消除 `cast-qual` / `discards-qualifiers` |
| 严重度 | **High（P1：源码兼容与产物重编）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-11；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.6**（代码生成批，放在 SH-130/131/132 之后） |
| 负责人 | LANG/ARCH（类型契约）；DEV（Str/String/emit）；VERIFY（golden/seed/ABI）；REV（迁移清单） |
| 依据 | `pub struct Str { char *ptr; int len; }`；只读视图却暴露可写 `char *`；语料出现 `cast-qual` 与 `discards-qualifiers` |
| 关联 | [SH-132](../selfhost/sh132-emitter-cleanup.md)（不承接本项）、[SH-130](../selfhost/sh130-single-file-emit-layout.md)、[TEST-30](../testing/test30-codegen-quality-gates.md) |

## 1 变更内容

1. `pub struct Str.ptr` 由 `char *` 改为 `const char *`；`len` 与布局不变（LP64 仍 16 字节）。
2. `String.ptr` 保持 `char *`（所有者需要写入/`free`）；`String` → `Str` 的视图转换显式收窄为 `const char *`。
3. 所有只读 `Str` 参数/返回值在生成 C 中同步为 `const`；C shim/`Str.shim.h` 与公开头同步。
4. 若存在通过 `Str` 写入的路径，必须拆成“只读 `Str`”与“可写所有者/显式可变视图”，不得在 `Str` 内保留可写后门。

## 2 ABI 与兼容性（必须写进发布说明）

- **结构布局**：`sizeof(Str)` 与字段偏移不变；调用约定不变。二进制布局本身不破坏。
- **源码/头文件契约**：函数签名出现 `const char *`，旧头文件编译的 TU 需**全量重编**；跨版本预编译产物**不保证兼容**（不得声称“旧 `.o` 可直接复用”）。
- **生成 C**：`struct Str`、函数原型、`String.as_str()` 等全部变化；`--emit-c` 两种形态与默认 `ct build` 的 golden 全部重过。
- **自举**：`gen-seed.sh` 重建 `bootstrap/ct-ast/*.c`，`check-seed.sh` 两轮字节一致。
- **ct-pkg/dist**：预编译库、dist 产物、包索引中的二进制需重建；旧包在重编前不得声称兼容。

## 3 迁移步骤

1. 改 `lib/core/Str.h.ct` 的 `ptr` 类型；`String.h.ct` 的 `as_str`/视图构造加显式收窄。
2. 审计所有假设 `Str.ptr` 可写的路径：`grep` 赋值、`memcpy`/`memset` 目标、C shim 写参数；逐条分类为“只读”“应走所有者”“需可变视图”。
3. 更新 `Str.shim.h`、C 边界契约与 `guide-for-c-programmers`/`c-shim-contract` 的 const 说明。
4. 重新生成 goldens 与 seed；`--emit-c` 默认多文件与 `=single` 两套都重过。
5. 发布说明标注：**源码级不兼容、需重编；布局未变**。

## 4 验收判据

- 生成 C 中 `struct Str` 的 `ptr` 为 `const char *`；`String.ptr` 仍为 `char *`。
- G1 扩展档 `-Wcast-qual` 与 `-Wdiscarded-qualifiers` 在 15 个语料上均为 **0**。
- `sizeof(struct Str)` 与字段偏移与改动前一致（LP64 16 字节）；有静态断言或等价检查。
- 全部 golden 重生成并经 REV 逐条签收；`check-goldens-ast`/`check-all` 绿。
- `check-seed.sh` 两轮字节一致；sanitizer 套件无新增报错。
- 迁移审计表：每条 `char *` 可写假设都有分类与处置，未分类为 0。
- `--emit-c` 默认多文件（`ct_runtime.c/.h`）与 `=single` 均可独立编译运行。

## 5 风险

- 这是**源码级破坏性变更**：用户代码若通过 `Str` 写字节会编译失败；必须在发布说明与迁移指南中明确。
- 与 SH-131 的 `ct_` 前缀、SH-130 的运行时拆文件同改 ABI 头，需按 `SH-130 → SH-131 → LANG-47` 顺序，避免三套头文件并存。
- 若发现大量写入路径依赖 `Str`，先停下来评估是否引入显式可变视图，不在本卡硬塞。

## 6 DEV 处置（进行中）

### 6.1 红证（实现前）

```
baseline: a319f6dc8b166e671f209c0f398a69c7907b5ed6
命令: TMPDIR=$PWD/.temp/tmp sh test/ast/lang47_str_const.sh .temp/bin/ct
退出码: 1（测试脚本内部 4 个失败）
```

```console
FAIL struct Str.ptr is not const char *: struct Str {
    char * ptr;
    int len;
};
ok   struct String.ptr stays char * (owner)
FAIL ct_str_view prototype is not const: struct Str ct_str_view(char *, int);
FAIL a Str literal still carries the writable (char *) cast
FAIL generated C warns under -Wcast-qual/-Wwrite-strings: .../str_lit.c:1296:43: warning: cast from 'const char *' to 'char *' drops const qualifier [-Wcast-qual]
     struct Str a = ((struct Str){ (char *)"hello", (int)(sizeof("hello") - 1) });
ok   layout is still 16 bytes (sizeof(Str)=16, sizeof(String)=16)
```

`struct String.ptr` 与 16 字节布局在基线上已正确，红的是 `Str.ptr` 的可写类型、
`ct_str_view` 的形参、字面量的 `(char *)` 写后门，以及由此产生的 `cast-qual`。
