---
id: sh165-printf-format
head: 7912917b6
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, lib/**
---

# battle/sh165-printf-format — 运行时格式串怎么禁

## 争点

SH-165：`Str.printf(...)` 把**接收者的运行时字节**当格式串传给 `vfprintf`。

**本席已构造复现**（不是理论问题）：

```ct
Str s = Str::from_char_str("SECRET=%p%p%p");
s.printf();
```

```console
$ ./bin2
SECRET=0x400000000x99abb9d00x102960a11
```

**三个内存地址被泄露**（栈地址 `0x99abb9d0`、PIE 基址 `0x102960a1`）。`%n` 可写内存。

## 根因

`lib/core/Str.h.ct:180` 的实现把 `self->ptr` 交给 `ct_str_emit`：

```ct
pub void printf(...) {
    va_list ap;
    va_start(ap, self);
    ct_str_emit(self->ptr, self->len, ap, 0);
    va_end(ap);
}
```

`lib/core/Str.shim.h:145-160`：

```c
if (n >= CT_STR_EMIT_STACK_CAP) {
    (void)fwrite(fmt, 1, (size_t)n, stdout);   /* 长串：当数据写，安全 */
} else {
    char view[n + 1];
    for (i = 0; i < n; i++) view[i] = fmt[i];
    view[n] = 0;
    (void)vfprintf(stdout, view, ap);          /* 短串：当格式串，可被利用 */
}
```

**阈值 `CT_STR_EMIT_STACK_CAP = 32768`**——几乎一切字符串都走 `vfprintf` 分支。

**注意这个不对称本身**：长串反而安全。说明作者知道「运行时字节不该当格式串」，
只是短串为了支持 `%` 才这么做的。

`Str.h.ct:178` 的注释也写明这是**有意的设计**：

> This is the only path that interprets `%`; `print` / `println` stay data-only.

## 调用点：全仓 1 处，且已是字面量

```console
$ for d in lib selfhost test; do grep -rn "\.printf(" "$d"; done
test/modules/map_unit_varargs/main.ct:10:    "type %d %d\n".printf(4, 5);   <-- 字面量接收者
```

**影响面极小**，这是选择修法的重要前提。

## 三个候选

| # | 做法 | 形状 |
| --- | --- | --- |
| **A** | 只接受编译期字符串字面量（编译器检查） | `"..."` literal only；接收者非字面量即硬错 |
| **B** | 拆两个 API：`printf`（只收字面量）+ `printf_raw`（显式、需审计） | 双 API，`_raw` 承担风险 |
| **C** | `ct_str_emit` 一律当数据处理，`%` 不再被解释 | 改行为，`.printf` 变成 `.print` |

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 调用点数量与形态 | 三目录全扫 |
| J-2 | 「只收字面量」能不能在编译器实现 | 查 Ct 是否已有「要求字面量」的检查先例（如 `fmt` 相关诊断） |
| J-3 | 拆双 API 的代价 | `.printf` 的新语义与既有 1 处调用点的关系 |
| J-4 | 若采 C，`%` 的解释能力是否还有使用场景 | 查是否有需要运行时格式化的地方 |
| J-5 | 与 SH-194（方法体 libc 棘轮）的边界 | `.printf` 是否属于 libc 直接调用 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不改任何代码**，只裁定形状。
- **单会话偏离**：三席同源，不得宣称独立复核。
