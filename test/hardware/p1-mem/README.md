# test/hardware/p1-mem — REQ-HW-020 P1 / A5 内存冒烟

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**生产路径不触达堆分配器**，且静态占用有数字可查。

载体是 freestanding 的——`link.ld` 无 `_sbrk`、`startup.c` 无分配器——
所以「无堆分配」可以在**链接期**判定，比跑某一遍特定路径更强。

## 不证明什么

**栈高水位**（A5 的「高水位」项）未做：需要填栈后扫描水位线的机制，留给 P1 窗口。

## 运行

```sh
sh test/hardware/p1-mem/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

五道检查：emit → 交叉编译零警告 → **符号表可用且无未定义分配器** →
**源码不命名分配器** → 静态占用（text/data/bss）在预算内。

## 红绿实测（2026-12-17）

```console
$ sh test/hardware/p1-mem/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   the firmware cross-compiles with no warnings
ok   no allocator in the symbol table (27 symbols) nor in the source
ok   static footprint: text=1126 data=0 bss=12 total=1138
ok   .bss stays within the 8 KiB budget
p1mem: OK                                                            rc=0
```

红证（源码里加一个本地 `malloc` 并调用它）：

```console
FAIL p1mem: the firmware source names an allocator: malloc            rc=1
```

## ⚠ 一个有价值的踩坑：符号检查单独用是不够的

**首版只扫符号表，实测放过了真实的分配。**

| 步骤 | 现象 |
| --- | --- |
| 首版：源码加本地 `malloc` 并调用 | 检查报 `ok`（**漏检**），但 `text` 从 1126 涨到 1134 |
| 排查 | `arm-none-eabi-nm` 里**没有** `malloc` 符号 |
| 原因 | `-O1` 把静态 `malloc` **内联**了，符号表里不留痕迹 |

**结论**：`nm` 只能证明「有未定义的分配器引用」，证明不了「没有分配」——
内联分配器在符号上不可见。

**修法**：双判据。
1. **符号表**：必须有可用符号表（`< 5` 个符号即判红，防 strip 后空检通过）+
   无 `U malloc/calloc/realloc/free/_sbrk/...`；
2. **源码**：`prog.ct` 里不得出现 `malloc(` / `calloc(` / `realloc(` / `free(`。

第 2 条才是真正守得住的判据，因为它不受优化级别影响。

## 与 A5 验收的关系

A5 判据是「map 文件 + 高水位」。本用例给的是**链接期无分配器 + 静态占用数字**
（`text=1126 data=0 bss=12`），是可复跑的前半；高水位留给 P1。
