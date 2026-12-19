# CI-25 · ubuntu-gcc check-warnings 两条 GCC 警告 + g7 失败路径不打印 FAIL

| 项 | 值 |
| --- | --- |
| 模块 | CI / selfhost / tools |
| 严重度 | **P1**（ci job 自 12-11 起 0 绿） |
| 状态 | **verified** |
| 窗口 | **12-18 立即**（D-44，优先于 S1b 续批） |
| 锚点 | `78643a610`，2026-12-18 |
| 来源 | D-44（USER："本地测试肯定是要通过的，另外 CI 测试不通过的话也要纠正"） |

## 现象

`ubuntu-gcc` 的 g7 `check-warnings.sh` 在 Linux GCC 12 上 **772 ok, 2 failed**；
macOS clang 772 ok 全绿（GCC 独有）：

1. `selfhost/ct-ast/grammar/StmtMatch.h.ct` 的字符字面量缓冲
   `char lit[64]` + `snprintf(lit, sizeof lit, "'%s'", cview)`，
   `cview[MAX_TEXT]` 最长 160 字节 → `-Wformat-truncation=`；
2. `test/ast/28_switch`：case 3 有意贯穿到 case 4（语言规范 §4.13 允许），
   生成 C 无 fallthrough 标记 → GCC `-Wimplicit-fallthrough=`。

`tools/check.sh g7` 失败时只 `tail -25` 日志，可能看不到 `  FAIL  ...` 行
（CI 日志因此无法定位）。

## 红证

baseline `78643a610`，Podman `gcc:12` 容器：

```console
$ podman run --rm -v "$PWD":/src -w /src -e CC=gcc gcc:12 bash selfhost/check-warnings.sh
check-warnings: 772 ok, 2 failed
  FAIL  ct-ast/StmtMatch.c: generated C warns: ... -Wformat-truncation=
  FAIL  28_switch: generated C warns: ... warning: this statement may fall through [-Wimplicit-fallthrough=]
```

## 修复方向

- `StmtMatch.h.ct`：把字面量缓冲扩到 `MAX_TEXT + 8`（或等效安全尺寸）；
- 发射器：case 末尾在可能贯穿时生成 `/* fallthrough */`（GCC 可识别），
  不引入 `-Wno-*` 全局豁免；
- `tools/check.sh` g7：失败路径先打印所有 `  FAIL` 行，再保留 tail；
- 验收：GCC 容器 check-warnings 774 ok 0 failed；CI 三 job 全绿。

## 处置（DEV，2026-12-18）

- `selfhost/ct-ast/grammar/StmtMatch.h.ct`：`char lit[64]` → `char lit[MAX_TEXT + 8]`
  （GCC `-Wformat-truncation`：`cview[MAX_TEXT]` 进 64 字节缓冲）；
- `selfhost/ct-ast/emit/EmitWriters.h.ct` 的 `em_node_case` 与
  `selfhost/ct-ast/emit/LirPrint.h.ct` 的 `LS_CASE`：case 最后语句不是
  break/return/continue/goto 时在 case 末尾发 `/* fallthrough */`（规范 §4.13
  允许 case 贯穿；不引入任何 `-Wno-*`）；
- `tools/check.sh` g7：失败路径先 `grep -E '^  FAIL'` 再 tail。

红证（baseline `0cc4e736f`，Podman `gcc:12`）：
```console
$ podman run --rm -v "$PWD":/src -w /src -e CC=gcc gcc:12 bash selfhost/check-warnings.sh
check-warnings: 772 ok, 2 failed
```

绿证（同一容器、修复后，种子已重签）：
```console
$ podman run ... gcc:12 bash selfhost/check-warnings.sh
check-warnings: 774 ok, 0 failed
```

g7 失败路径负例（归档副本叠加修复后的 `tools/check.sh`，把
`selfhost/check-warnings.sh` 换为打印 `  FAIL` 的失败脚本）：
```
  FAIL  synthetic-check: g7 failure path test
g7: FAIL: check-warnings.sh is red
```

版本动作：按 D-43 随 M1 批归置；status 保持 `open`，待 REV 复核。

**自举阴影对齐（CHECK-ALL gate 8 发现）**：LIR 路径最初还会在空 case 与
return 之后多发 `/* fallthrough */`，导致 `--ir=on` 的自举树与基线差行；
已把 `LS_RETBLOCK` 与空块（无语句/tail cleanup、无 terminator）按终止处理，
AST 与 LIR 的 128 个自举单元生成 C 重新逐字节一致。

**全量门禁**：`fe9a38717` + `b83dda44a` 后
`selfhost/check-all.sh` → **OK (15 hard gates green)**；最终 GCC 容器
`check-warnings: 774 ok, 0 failed`；自举 LIR/AST 树逐字节一致。

## CI 验收（DEV，2026-12-18）

run `50235653423`（HEAD `9c27adc18`）**三 job 全绿**：ubuntu-gcc ✅ /
macos-clang ✅ / ubuntu-clang-smoke ✅。这是自 12-11 `f98b96f29` 以来 ci
线首次全绿（D-44 归零目标达成）。status 保持 `open`，待 REV 复核转 verified。

## 根源治理（DEV，2026-12-18）

「本地绿、CI 红」反复出现的三条缺口各有对应动作：

1. **无机械拦截**：新增 `tools/linux-verify.sh`（Podman 跑 gcc:12 的
   check-warnings + ubuntu:24.04 的 dash wrapper）与 `tools/githooks/pre-push`
   （push 前跑 `--quick` 版）。安装：`bash tools/githooks/install.sh`；
   绕过：`git push --no-verify`（CI 会裁决）。`--quick` 约 10 秒，全量约 10 分钟。
2. **口径未固化**：`tools/linux-verify.sh` 的全量输出即「本地绿 = CI 绿」的证据，
   已接入 `tools/ci-preflight.sh` 的存在性校验（缺脚本即 CI 红）。
3. **断言写死**：`test/docs/check-docs.py` 的 gate-count 扫描扩到全部
   `.sh/.py/.yml`，并新增负例 `test/gates/ci26_gate_count_negative.sh`
   （写死错误计数必须红并点名文件），已接入 ci.yml。

验证：
```console
$ bash tools/linux-verify.sh
ok   c-boundary wrapper survives /bin/sh=dash (ubuntu:24.04)
ok   check-warnings under GCC (gcc:12): check-warnings: 774 ok, 0 failed
linux-verify: OK (2 check(s))
$ sh test/gates/ci26_gate_count_negative.sh
OK ci26/gate-count (control green; a spelled count is red and named)
```

**根治批 CI 验收**：run `50247190232`（`5ec87c0b1`）三 job 全绿
（ubuntu-gcc ✅ / macos-clang ✅ / ubuntu-clang-smoke ✅）。

### pre-push hook 受控验证（DEV，2026-12-18）

此前只有「手工调用返回 0」这一层证据。现做三档受控实验（临时克隆，
`core.hooksPath=tools/githooks`，远端为本地 bare 仓）：

| 树 | 期望 | 实测 |
| --- | --- | --- |
| 干净树 | 通过 | `rc=0`，`* [new branch] HEAD -> probe` |
| 把 `test/c-boundary-wrap.sh` 改为 `exit 1` | 拦下 | `rc=1`，`FAIL c-boundary wrapper fails under dash` + `pre-push: the runner dialect rejects this tree` + `failed to push some refs` |

坏树输出节选：
```console
$ git push origin HEAD:refs/heads/probe
FAIL c-boundary wrapper fails under dash
linux-verify: FAIL (0 passed, 1 failed)
pre-push: the runner dialect rejects this tree (above).
  Fix it, or push with --no-verify and accept that ci will be red.
error: failed to push some refs to '/tmp/hookproof-origin.git'
```

结论：hook 从「已安装」升级为「已实测能拦下 runner 口径不通过的树」。
| 坏树 + `git push --no-verify` | 绕过 | `rc=0`，`* [new branch] HEAD -> probe` |

（前两次尝试用 `--depth 1` 克隆，在 hook 之外的 `shallow update not allowed`
处被远端拒绝，测不到 bypass；改用完整克隆后三档全部成立。）

**清理批 CI 结论**：run `50257070704`（`9a3d125fd`）——ubuntu-gcc ✅、
macos-clang ✅；ubuntu-clang-smoke 由 `cancel-in-progress` 取消（并发策略，
非失败）。上一批 `50247190232` 三 job 全绿仍是最新一次完整绿证。

## 机械验收自翻（D-48 B，DEV，2026-12-19）

D-48 B 机械验收条件（门禁绿 + 证据全在卡/commit、无口径判断）满足：GCC
容器 `check-warnings` 774 ok/0 failed；run `50235653423`、`50247190232`
三 job 全绿，最新 run `50435288881` 三 job 全绿。状态由 open 翻 verified，
待 REV 周抽检。
