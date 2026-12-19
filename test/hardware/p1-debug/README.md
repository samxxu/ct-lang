# test/hardware/p1-debug — REQ-HW-020 P1 / A8 调试冒烟与变量观察

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**GDB 能断在 `main`，而且源码映射指回 `.ct` 文件。**

A8 问的是「断点、变量观察、源码映射可接受」。三者里最锋利的是映射——
如果 `break main` 落在生成的 C 上而不是开发者写的 `.ct`，调试器对这门语言就是废的。
所以本用例断言两件事，不是一件：

1. GDB 能 attach 并停在 `main`；
2. 报告的位置**是 `prog.ct`，不是生成的 C**。

## P1 追加：Ct 层变量观察

在 `-O1` 下 `struct Machine` 的字段会被优化掉（实测 `ticks = <optimized out>`），
所以同一份 `.ct` 再以 `-O0 -g` 构建一次，在 `uart_putu` 断点处回溯到 `main`
后读取 `m.phase` / `m.ticks`；判据是 `phase=0, ticks=3`，不是只看断点命中。

## 运行

```sh
sh test/hardware/p1-debug/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

五道检查：emitted C 带 `#line` → `-g` 构建 → **Renode GDB server + GDB attach 并命中
断点** → **映射命名 `prog.ct`** → **`-O0` 下读取 Ct struct 字段**。

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-debug/run.sh <ct-ast>
ok   the emitted C carries #line back to prog.ct
ok   the firmware builds with -g
ok   GDB attached to Renode's server and resolved the breakpoint
ok   source mapping points at the .ct source: Line 17 of "test/hardware/p1-debug/prog.ct"
ok   GDB observed the Ct struct fields (phase=0, ticks=3 at -O0)
p1dbg: OK                                                            rc=0
```

GDB 原始输出：

```console
Breakpoint 1 at 0x800040c: file test/hardware/p1-debug/prog.ct, line 17.
Breakpoint 1, main () at test/hardware/p1-debug/prog.ct:17
pc             0x800040c           0x800040c <main>
```

## 红证

把 `#line` 检查改成永不匹配的哨兵：

```console
FAIL p1dbg: the emitted C carries no #line back to the .ct source          rc=1
```

——`#line` 是映射的前提，丢了它调试器只会看到生成的 C。

## 实现注意：Renode 是 linux/arm64

`.temp/renode-linux/renode` 是 **aarch64** 二进制（`file` 可查），
在 macOS 上不能直接执行，必须 `podman run --platform linux/arm64`。

同一容器里装 `gdb-multiarch` 并连 Renode 的 `StartGdbServer 3333`。
`--platform` 写错（如 `linux/amd64`）会报 `/renode/renode: not found`——不是缺文件，
是架构不匹配。
