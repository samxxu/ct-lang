# SH-194 · 方法体 libc 直调棘轮门禁（ratchet，零源码改动）

| 项 | 值 |
| --- | --- |
| 模块 | tools/gates（新门禁） |
| 严重度 | P2（防回潮棘轮；纯门禁、零源码改动、不阻塞在途） |
| 状态 | **open** |
| 窗口 | **01-22～01-24**（与 SH-177 同 `tools/` 线窗；[D-095](../../docs/decisions/D-095.md)） |
| 锚点 | `17deab1cd`，2026-12-13 |
| 来源 | 独立狗粮化分析报告建议二（[D-095](../../docs/decisions/D-095.md) 采纳） |

## 现状（2026-12-13 实测，官方 grep 口径）

`snprintf` 294、`strcmp` 1,452、`strlen` 393、`memcpy` 91、`memcmp` 22、
`malloc` 99、`realloc` 128、`free(` 632、`void *` 606。
（注意：外部报告 `free(` 1,057 与官方口径 632 不符——**基线必须以本卡口径重测为准**。）

## 门禁设计

- 口径：`selfhost/ct-ast/**/*.ct` 中上述 libc 调用计数，逐文件 pin、只降不升（与 `free_fn_check` 同模式）；
- 例外：`.m.ct` shim 层与 `ct-free: ffi` 标签段豁免；
- 落点：`tools/gates/libc_ratchet_check.py` + `tools/gates/libc-ratchet-baseline.tsv`；接 `tools/check.sh`；
- selftest 带 5 个负例夹具。

## 验收

- 门禁上线当日全绿（基线 = 上线时点实测）；人为注入一个新 `snprintf` → 红；
- `check-all` 绿；口径脚本与计数说明落 `docs/design/` 或门禁 docstring。
