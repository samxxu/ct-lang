# SH-181 · SH-158 strict 边界误拒内部测试 helper

| 项 | 值 |
| --- | --- |
| 模块 | grammar / C boundary / tests |
| 严重度 | **P1** |
| 状态 | **open** |
| 锚点 | `v1.7.11`，2026-12-12 |
| 触发 | 条件式（[D-091](../../docs/decisions/D-091.md)：有编译器行为变化才 bump）；处置待 REV 裁决 2 |
| 窗口 | **余项夹具修复 12-17～12-19（test-only 并行线，USER 2026-12-16 批准提前）**；主卡 status 归 REV/REQ 裁定，不因夹具先行而变更 |
| 来源 | S1-03/S1-05 基线复现 |

## 现象

默认 strict `check-ast`（不带 `CT_C_BOUNDARY=allow`）有 6 项失败，均可在干净 HEAD 复现：

```text
1887 passed / 6 failed / 7 skipped
p64_freestanding / lang32/r2 / lang32/t
lang37/format / lang43/payload / PH-72-R1 maxcalls
```

代表：

```console
$ test/ast/lang37_format.sh <ct-ast>
FAIL lang37: format build: f.ct:3:1: error: a strict C boundary forbids a call to
undeclared function 'ct_str_stdout'; declare it in <base>.shim.h or map it in .m.ct
```

`ct_str_stdout()` 是 `lib/core/Str.shim.h` 的 internal helper，测试夹具直接调用它来捕获 stdout；SH-158 的 allow-list 把这类调用当未声明函数拒绝。

## 影响

- 默认 `check-ast` 不能 0 failed，S1-05 无法按默认口径验收；
- 不是 S1-03 引入：干净 `bf721e7b2` 同样失败；
- 不修则每次 S1/S2 只能以 `CT_C_BOUNDARY=allow` 跑门禁，削弱 SH-158 的保护。

## 修复方向

1. 测试夹具改用公开 API（如 `Str::println()`）或显式 `.m.ct` 映射，不直接调 internal helper；
2. 或为测试提供受控的 shim 声明路径，不放开 strict allow-list；
3. 逐项复跑 6 个失败，确认是夹具问题还是 SH-158 规则误伤；
4. 以默认 `check-ast` 0 failed 为验收。

## 验收

```sh
bash selfhost/check-ast.sh
# 1893 passed / 0 failed / 7 skipped
```

且 `check-oo-view` 六项仍全 0。

## 处置（DEV，2026-12-12）

**根因不是 SH-158 allow-list 误伤，而是运行环境的 `TMPDIR` 位于仓内。**
6 个夹具都把生成的 `.ct` 写进 `${TMPDIR}`；`test/c-boundary-wrap.sh` 只对
“仓外”的临时副本走 `CT_HARNESS_TEMP_ALLOW`，仓内的临时文件被当成仓内语料，
历史 C helper 才被 strict 拒绝。

逐项复核（当前 seed 编译器 + `test/make-ct-ast-wrapper.sh`，`CT_HARNESS_TEMP_ALLOW=1`）：

| 夹具 | `TMPDIR` 在仓外 | `TMPDIR` 在仓内 |
| --- | --- | --- |
| `p64_freestanding` | 0（OK p64free） | 1（`malloc` 被拒） |
| `lang32/r2` | 0（20 checks） | 1（`ct_str_stdout` 被拒） |
| `lang32/t` | 0（23 checks） | 1（`ct_str_stdout` 被拒） |
| `lang37/format` | 0（4 checks） | 1（`ct_str_stdout` 被拒） |
| `lang43/payload` | 0（8 checks） | 1（`malloc` 被拒） |
| `PH-72-R1 maxcalls` | 0（OK p72） | 1（原型被拒） |

全量默认 strict（`TMPDIR` 在仓外）：

```console
$ TMPDIR=/tmp/ctlang-s105 bash selfhost/check-ast.sh
== summary: 1895 passed, 0 failed, 6 skipped ==
# exit 0（1895 = 护栏前 1894 + 本护栏自己的 1 条断言）
```

**修复**（`a018502c4`）：新增 `selfhost/tmp-outside.sh`，`check-ast.sh` 在构建前
检查 `TMPDIR` / `CT_SHORT_TMP`，仓内或不存在即退出 2 并说明原因；
`test/ast/sh181_tmp_outside.sh` 的 3 条负例/正例接入门禁。**夹具不改**：
`ct_str_stdout()` 是 `print_to` 字节级捕获的测试意图，改成公开 API 会丢掉该覆盖。

**状态**：留给 REV/REQ。按本处置，本条目不是编译器缺陷；建议 REV 按
“在文档化环境下不可复现”处置（而不是 `verified` 6 项红），护栏作为测试卫生修复
随本条关闭。DEV 不改 `status`。

## 处置（2026-12-12，GLM 记录）

- USER 2026-12-12 初裁：若属行为修复，按 [D-091](../../docs/decisions/D-091.md) 发 `v1.7.12`。
- DEV 判定表（上表）显示文档化环境下 6 红不复现 → [D-091](../../docs/decisions/D-091.md) §5 已改为**条件式版本动作**：
  REV/REQ 若按“不可复现 + 测试卫生护栏”处置，则不 bump、护栏随本条收口；若后续仍有行为变化面，才走 v1.7.12。
- 本条 `status` 保持 `open`，由 REV/REQ 裁定后更新；DEV 未改 `status`。
- EDITOR 复签 S1（`judge-p39-2`，2026-12-12）：确认本条不阻塞 S1/S2；`status` 保持 `open`，待 REQ 裁定（建议按非缺陷 `rejected`，guard 记为测试卫生修复、不 bump）。

## 裁决回链（2026-12-15，USER 裁定，DEV 记录）

REV 窗裁决 2 呈 USER，裁定取**护栏路径**（「接受你的建议」）：不 bump、不占版本
号；`selfhost/tmp-outside.sh` 护栏维持已入库形态（`a018502c4`），余下 6 个夹具的
公开 API/受控 shim 修复留在 DEV 队列（S7-02 批 2 前的空隙执行，纯测试卫生，
随批不单独占号）。行为修复路线（动 SH-158 规则面）否决。见
[rev-review-window](../../docs/planning/rev-review-window-2026-12.md) 裁决表行 2、
[D-091](../../docs/decisions/D-091.md) §5。

## 护栏批执行记录（DEV，2026-12-15，`4dd4ebc68`，不占号）

- **盘点改判**：原方向 1「修 6 个夹具」已无真实受害对象——当前树上
  r2/p64 等以仓内 TMPDIR 单跑实测绿（夹具自带 shim/声明演化后不再触
  boundary 拒绝），旧误红**自然消解**；剩余暴露面是 wrapper 通道本身。
- **执行**：`test/c-boundary-wrap.sh` 咽喉点加临时根守卫（仓内 → rc=2
  + 与 check-ast 入口同款指引；纯 bash 内置实现——首版 `sh` 子进程被
  PH-83-S83b read-only 的 PATH shim 抓出，fork-free 后复验）；夹具
  `sh181_tmp_outside.sh` 扩至 5 检（拒绝必红 + 仓外不受扰对照）；
  check-ast 构建后二段注册（带真二进制）。
- **证据**：red rc=1（"strict C boundary forbids '#include'" 误导形态，
  baseline `be79a0328`）→ 修复后 rc=2 清晰拒绝；全量默认 strict
  check-ast **1898 passed / 0 failed / 6 skipped**。
- **状态口径**：按 2026-12-12 DEV 处置与本次执行，本条具备「文档化环境
  不可复现 + 测试卫生护栏（双入口）」的收口条件，转 verified/rejected
  归 REV/REQ 裁定（5.4 分权，DEV 不动 status）。
