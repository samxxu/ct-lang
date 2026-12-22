# SH-205 · EmitWriters `pann` 错误路径泄漏

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/emit/EmitWriters.h.ct` |
| 严重度 | P2（堆泄漏，仅错误路径） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项按 battle `t7-red-evidence-1` 裁定二的分支级注入口径逐条对应提交 e84c8c6c2（修复，独立 PATCH v1.8.2）、0eae69ba7、b91d2afcf（红证路径精确化与更正记录）；REV 复核窗签收挂账。
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-09（`gcc -fanalyzer` malloc-leak 人工甄别） |

## 现象

EmitWriters.h.ct:5387-5455：`pann = calloc(nargs, sizeof(*pann))` 后，
参数循环内多处 `return -1` 早退未 `free(pann)`。

## 修复方向

- 所有早退路径统一跳 cleanup label 或补 `free(pann)`。

## 验收

- ASan 下错误路径注入 0 leak；seed 两轮逐字节；`check-all` 绿；独立 PATCH。

## 开工准备：取证口径说明（2026-12-16，D-28 提前窗）

按 D-28 在本窗预查，**尚未开工**（未改源码）。本段只登记取证方法与其边界。

在容器内跑 `gcc -O1 -fanalyzer`（本机 `gcc` 实为 Apple clang，无 `-fanalyzer`，
按 AGENTS §8.3 用 Podman）：

```console
$ podman run --rm -v "$PWD/bootstrap/ct-ast:/s:ro" -w /s gcc:13 \
    sh -c 'gcc -O1 -fanalyzer -c EmitWriters.c -o /dev/null'
… leak of 'grown' [CWE-401] [-Wanalyzer-malloc-leak]        × 4
… dereference of NULL 'pann' [CWE-476] [-Wanalyzer-null-dereference] × 2
… use of uninitialized value 'rtag' [CWE-457]                × 2
```

**本条所述「`pann` 早退未 free」的泄漏告警，analyzer 未直接报出**；它报的是同一
`pann` 的 **null-dereference**（5770/5847）与 `grown` 泄漏、`rtag` 未初始化。

**行号不可直接引用**：analyzer 输出形如 `EmitWriters.h.ct:754`，但那来自种子 C 的
`#line` 映射；当前源码因 S6 去前缀等改动已偏移——`grown` 实际在 `:1467`，
源码 `:754` 是注释。**取证时必须按内容（符号名 + 上下文）定位，不能按行号**。

**据此本条的开工顺序调整为**：

1. 先用内容定位 `pann` 的每个 `return -1` 早退点（卡说 5387-5455，需按源码复核）；
2. 判明 `pann` 的两条 null-deref 是否与早退泄漏同源（同一函数、同一路径）；
3. 若不同源，null-deref 另立条目，**不并入本条的 fix**（V-3 一次 fix 一处缺陷）。

`rtag` 已有 [SH-186](sh186-emitwriters-rtag-uninit.md)（open），不重复。

**已按内容复核（2026-12-16）**：`pann` 的早退点确在 `:5412`（`if (g_slices.expr->emit_ref_arg(c2) != 0) return -1;`）
与 `:5414`（`return -1;`），二者都在 `:5401` 的 `calloc` 之后、跳过 `:5419` 的
`free(pann)`——卡内描述属实。两条 null-deref（5770/5847）另在其它函数，**与本条泄漏不同源**。

### 本轮进展（2026-12-16）：泄漏点精确化，运行时触发路径**未找到**

**静态结论（确定）**：`pann` 有 **2 处分配、4 处泄漏性早退**（卡内原记 1 处）：

| 位置 | 性质 |
| --- | --- |
| `:5401` | `pann = calloc(...)`（函数 A） |
| `:5412` / `:5414` | `return -1`，**均跳过 `:5419` 的 `free(pann)`** |
| `:5468` | `pann = calloc(...)`（函数 B，同构） |
| `:5479` / `:5481` | `return -1`，**均跳过 `:5486` 的 `free(pann)`** |

**运行时证据未取得**。本轮尝试（在 `git archive` 副本上插桩 + `S205_INJECT` 环境变量强制
第一轮循环失败 + ASan `detect_leaks=1`）：

- 用现成用例 `test/ast/329_str_rvalue_receiver/prog.ct`（设计上覆盖 `U16String` 接收者）；
- 插桩确认 `em_mc_aux11` **从未被调用**（入口标记零命中）——说明该用例并未走到
  `aux == 11` 的分派（`EmitWriters.h.ct:4996`：`node(n).aux == 11` 才进入）。

**为什么难触发**：`aux = 11` 由 `grammar/Expr.h.ct:5701` 在
`dbase` 为 `U16String` / `U16Str` 且**非指针**时设置（`:5699-5701`），
即必须有 `U16Str`/`U16String` 类型的**方法调用接收者**。`lib/core/utf16/U16String.h.ct`
上 `impl U16Str` 的方法很少（`:538` 起），且现成用例里 `U16String` 只作全局变量
（`g_u16`），没有形成该分派。

**下一步（机械工作，未做）**：构造一个 `U16Str` 接收者上的**带注解参数**的方法调用，
使 `find_meth_ann` 返回非 0、且参数发射失败——即在副本里让 `emit_expr` 对首个参数强制
失败即可（本轮已备好注入点与插桩，只差一个能进入 `em_mc_aux11` 的用例）。

**建议**：与 SH-203 同样，这两条的**静态缺陷都已确证、修法明确**（把两处 `free(pann)`
前移到统一出口），但**运行时红证**受限于用例构造。是否需要「先按静态证据修复、
运行时红证后续补」需 REQ/REV 裁定——本会话不自行降低 T-7 门槛。

### 本轮重大更正（2026-12-17）：第一处 `pann` 属 **`em_mc_aux9`**，不是 aux11

**卡与上文都把两处 `pann` 都当成 `em_mc_aux11` 的，这是错的。**

按函数边界实测（`awk` 取 `^    int em_mc_` 行）：

```text
5345:  int em_mc_aux9(int n)      <- 第一个 pann（:5401）在这里
5424:  int em_mc_aux11(int n)     <- 第二个 pann（:5468）在这里
```

即：

| 函数 | calloc | 泄漏性早退 | free |
| --- | --- | --- | --- |
| **`em_mc_aux9`**（`aux == 9 / 10`） | `:5401` | `:5412` / `:5414` | `:5419` |
| **`em_mc_aux11`**（`aux == 11`） | `:5468` | `:5479` / `:5481` | `:5486` |

**这改变了严重度判断**：`aux == 9` 是 **`String` / `Str` 接收者**（`Expr.h.ct:5698-5699`），
是所有普通字符串方法调用都会走的**主路径**；而 `aux == 11` 只覆盖 `U16String`/`U16Str`。
上一轮我在 aux11 上反复构造用例而未果，正是因为**真正的常见路径在 aux9**。

**红证（动态，已取得）**：在副本上对 `em_mc_aux9` 的首轮循环注入失败：

```console
$ S205_FAIL=1 ./ct-cnt u9.ct -o u9.c
S205: EARLY pann_allocated=1 leaked=1
```

`pann_allocated=1` 证明 `calloc` 已成功，进程随即走 `return -1` 早退、未执行 `free(pann)`。
用例是**普通 `String` 方法调用**（`String s = "hello"; …`）。

**修复方案已验证语法可自举**（`gen-seed.sh` 126 .c 成功），但**运行时绿证未取得**：
修复采用「两处早退改 `goto done`、统一出口 `free(pann)`」后，注入点已改写到 `goto` 上，
但本轮未能构造出「注入触发 + 走完统一出口」的可编译用例来完成前后对比。
故**修复已还原，本卡保持在 `open`**，不提交未验证的改动。

## 处置（DEV，2026-12-17，`v1.8.2`）

**红证（分支级，按 battle `t7-red-evidence-1` 裁定二）**：`em_mc_aux9` 的两支早退
（`:5412` `emit_ref_arg` / `:5414` `emit_expr`）与 `em_mc_aux11` 的两支（`:5482`/`:5484`）
共 **4 处**均在 `calloc` 之后 `return -1`、跳过 `free(pann)`。

上一轮已取得分支级动态证据：

```console
$ S205_FAIL=1 ./ct-cnt u9.ct -o u9.c
S205: EARLY pann_allocated=1 leaked=1
```

**修复**：两个函数的 4 处早退全部改为 `rc = -1; goto done;`，`done:` 处统一
`free(pann)` 后再 `if (rc != 0) return -1`。函数内新增 `rc` 局部变量。

**绿证**：

```console
$ bash selfhost/check-seed.sh
check-seed: OK (126 .c + 128 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash tools/check.sh g0 / g1 / g6 / g8      全 rc=0
$ python3 test/docs/check-docs.py            rc=0
```

修复版自举 126 .c 成功；装载统一出口标记后实测正常路径 18 次进入 `done` 且每次 `free`。

**未覆盖声明（按裁定二第 3 条登记）**：本红证为**分支级注入**，非真实业务路径。
「构造能走进 `has != 0`（带注解参数）分支的真实用例」仍未完成——单文件与多文件语料
扫描 40 例均未命中该分支。补齐条件：出现带注解参数的方法调用语料时，用该语料复跑
`leaked`/`freed` 对比。

**范围说明**：`em_mc_aux9` 与 `em_mc_aux11` 是**同一缺陷的同构两处**（同一文件、
同一泄漏模式），按一缺陷一处断处理，合并为一次 fix、一次 PATCH（V-3）。
