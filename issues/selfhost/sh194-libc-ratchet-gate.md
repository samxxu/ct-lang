# SH-194 · 方法体 libc 直调棘轮门禁（ratchet，零源码改动）

| 项 | 值 |
| --- | --- |
| 模块 | tools/gates（新门禁） |
| 严重度 | P2（防回潮棘轮；纯门禁、零源码改动、不阻塞在途） |
| 状态 | **open** |
| 窗口 | **12-17～12-19（提前，USER 2026-12-16 批准；原 01-22～01-24 作废）**（与 SH-177 同 `tools/` 线窗；[D-095](../../docs/decisions/D-095.md)） |
| 锚点 | `17deab1cd`，2026-12-13 |
| 来源 | 独立狗粮化分析报告建议二（[D-095](../../docs/decisions/D-095.md) 采纳） |

## 现状（口径修正 2026-12-14：**基线采用 Mode 3 干净口径**）

verbatim `grep -F` 口径有 **206 个误报**（90 个 `*_free(` 方法名被计入 `free(`、16 个 `vsnprintf(` 计入 `snprintf`、68 处注释/字符串）——**棘轮口径定为 Mode 3**：剥离注释与字符串字面量后按 `\b<sym>\s*\(` 计数（[SH-208](sh208-gate-metric-hygiene.md) 落实剥离器）。

Mode 3 基线（`68c345c71`，2026-12-14 狗粮化评审 Direction J）：`strcmp` 1,442、`strlen` 391、`memcpy` 89、`memcmp` 21、`snprintf` 269、`malloc` 66、`realloc` 94、`free(` 541、`void *` 486；98 文件逐文件 pin 表见 [2026-12-14 狗粮化评审](../../docs/reviews/2026-12-14-selfhost-dogfooding-review.md) §J。旧 verbatim 数字（§3.8.1/2026-12-13）仅作历史对照，不作 pin。

## 门禁设计

- 口径：**Mode 3**（剥离注释/字符串 + `\b<sym>\s*\(`），`selfhost/ct-ast/**/*.ct` 逐文件 pin、只降不升（与 `free_fn_check` 同模式）；
- 防钻空：`malloc` 自身在钉面内，"堆分配替代栈缓冲"的绕行会抬高 `malloc` 计数被本门禁直接拦截；`dogfood_metrics.py` 的 fixed_buf 绕行原路（DG-08）由 SH-208 修复；
- 例外：`.m.ct` shim 层与 `ct-free: ffi` 标签段豁免；
- 落点：`tools/gates/libc_ratchet_check.py` + `tools/gates/libc-ratchet-baseline.tsv`；接 `tools/check.sh`；
- selftest 带 5 个负例夹具。

## 验收

- 门禁上线当日全绿（基线 = 上线时点实测）；人为注入一个新 `snprintf` → 红；
- `check-all` 绿；口径脚本与计数说明落 `docs/design/` 或门禁 docstring。

## 处置（DEV，2026-12-16）

**红证** `9048b1eba`（baseline `2ae50ca8a`）：夹具首条即红
`tools/gates/libc_ratchet_check.py does not exist`，rc=1。

**实现**：

| 落点 | 内容 |
| --- | --- |
| `tools/gates/libc_ratchet_check.py` | Mode 3 计数（复用 SH-208 的 `strip_comments_and_literals`）+ 逐文件 pin + `--report` / `--write-baseline` / `--selftest` |
| `tools/gates/libc-ratchet-baseline.tsv` | 129 个 `.ct` 单元逐文件 pin（`.m.ct` 豁免） |
| `tools/check.sh` | 新增 `libc-ratchet` 子命令（selftest + 真实树）；**不新增门禁编号**（挂 g1 的「不新增自由函数债」族），`run_gate` 计数仍 11 |

**Mode 3 基线（上线时点实测，129 单元）**：

```console
$ python3 tools/gates/libc_ratchet_check.py .
libc-ratchet: OK (129 units, Mode 3; strcmp=1447 strlen=394 memcpy=90 memcmp=28
snprintf=269 malloc=66 realloc=95 free=542 void *=486)
```

`void *` 486 与评审 Direction J 的 `68c345c71` 基线**逐字一致**，其余因 12-14 后的
代码演进小幅上浮（strcmp 1442→1447 等），按「基线 = 上线时点实测」口径重钉。

**绿证**：

```console
$ bash test/gates/sh194_libc_ratchet.sh; echo rc=$?
ok   libc ratchet green on the real tree: libc-ratchet: OK (129 units, Mode 3; ...)
ok   Mode 3 counts only the real call (demo/Demo.h.ct strcmp=1)
ok   an injected strcmp turns the gate red (… strcmp 3 > pinned 1 (only-down))
ok   --write-baseline refuses to raise a count
ok   wired into tools/check.sh
sh194_libc_ratchet: OK
rc=0
$ python3 tools/gates/libc_ratchet_check.py --selftest
libc_ratchet selftest: ok (6 cases)
```

**口径说明**：`--write-baseline` 允许为新单元建行（一次性 onboard / 拆单元搬代码），
但任何**已有行**的上升都被拒——新债拦截在 `check()`，所以 onboard 能力不开口子。
