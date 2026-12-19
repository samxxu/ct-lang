# test/hardware/p1-size — REQ-HW-020 P1 / A7 代码体积对比

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**同一个程序，Ct 生成的目标文件与手写 C 的体积关系，有数字可查。**

A7 判据是「代码体积与手写 C 对比」。比较整个 ELF 会测到载体而不是编译器，
所以两份源码各自编成**独立 `.o`**，只比它们自己的 `text`。

## 实测结果（2026-12-19，`-Os`，Cortex-M4；P1 放大负载）

```console
ok   size on record: Ct=126B hand=170B
ok   ratio: 74/100 of hand-written C
p1size: OK                                                          rc=0
```

用 5 状态机 + `mix`/`advance` 两个函数放大到非平凡对象；Ct 生成对象比手写 C 小，
说明这个规模下没有可观测的体积膨胀。此前的 77B/77B 小样本留作历史对照。

## 不证明什么

- **周期数、ISR 延迟**（A7 的另一半）——需要 cycle-accurate 模型或真板；
- **上限判据在本次规模仍未触发**：脚本设了「超过手写 2 倍即红」；126B 的程序
  没有膨胀到 2 倍，故它仍是回归哨兵而不是性能预算。

## 运行

```sh
sh test/hardware/p1-size/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

四道检查：emit → 两份各自编成 `.o` → **两边引用同一组载体函数**（防漂移）→
体积记录与比较。

## ⚠ 两个如实登记的局限

### 1 防漂移检查是真的，已实测

把 `prog_hand.c` 里的 `uart_putu` 去掉后：

```console
FAIL p1size: the hand-written object does not reference uart_putu
  ...
  the two sources have drifted; the comparison is meaningless
```

两份源码必须保持同一个程序，否则比值没有意义——这条守得住。

### 2 「超过 2 倍即红」在放大后的用例上仍未触发

77B 时 `Ct` 与 `hand` 始终同尺寸；P1 放大到 126B/170B 后仍未达到 2 倍。
上限判据的**算术**单独验证过可触发（250B vs 100B → `FAIL: more than 2x`），
但**在完整用例里够不到**。

如果将来出现真实的 2x 膨胀，这条判据会红；当前它仍只是回归保护，不是性能预算。

## 口径说明

| 项 | 值 |
| --- | --- |
| 编译选项 | `-mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard -Os` |
| 比较对象 | 各自 `-c` 编出的 `.o` 的 `text`，不含载体 |
| 载体 | `test/baremetal-renode`（`board.c`/`clock.c` 等纯 C） |
