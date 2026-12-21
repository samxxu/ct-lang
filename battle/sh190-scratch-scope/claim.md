# 主张席（DEV）

采 **B**：scratch 池的语义问题在“只增不减”，单点改栈已实测无效（1881→1753 MB）。给池加 mark/reset，在 emit 阶段边界回收，再配合 2～3 个热点改栈。

## E1

```console
$ CT_SCRATCH_STATS=1 <ct> build --emit-c ...
scratch-stats: ... 256=335336 ... 4096=1338000 ... total=1729375
```

```console
$ lldb image lookup -a <ra2>
Summary: merge_source_to + 92 at AmalgamWriter.h.ct:1323
```

## E2

- `selfhost/ct-ast/source/Sh.h.ct:204`：`scratch_alloc` → `keep` 永久入池，只有 `scratch_free_all`（进程退出）回收。
- `selfhost/ct-ast/build/AmalgamWriter.h.ct:1254` 与 `:1255` 的 `prog_alloc`。
- **不利于己方**：我曾试过 load 阶段的 mark/reset，峰值无变化（1744 MB），说明阶段边界必须选在 emit 内部，而不是加载之后。

## E3

若采 B，需要在 emit 的每个产物边界（每个 `.c` 写完）插入 reset；风险是跨产物复用的 scratch 指针会失效。

## E4

A 要改约 40 个调用点，且已证明单点无效；B 是 3 处检查点 + 热点改栈。

## E5

反对席会说 B 有 use-after-free 风险。但池是“临时缓冲”语义，跨产物复用本就不该发生；可用夹具（同一轮多次 emit）验证。
