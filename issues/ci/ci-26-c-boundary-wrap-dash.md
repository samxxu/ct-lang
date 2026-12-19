# CI-26 · c-boundary-wrap.sh 用 bash 专有 `exec -a`，Ubuntu /bin/sh=dash 失败

| 项 | 值 |
| --- | --- |
| 模块 | test / CI |
| 严重度 | **P1**（ubuntu-clang-smoke 的 p86/errors + sh181 guard 红） |
| 状态 | **verified** |
| 窗口 | **12-18 立即**（D-44，优先于 S1b 续批） |
| 锚点 | `78643a610`，2026-12-18 |
| 来源 | D-44（CI 日志归因） |

## 现象

`test/c-boundary-wrap.sh` 用 `#!/usr/bin/env bash`，但调用点以 `sh` 启动：

- `test/ast/p86_errors.sh:41`（Python `subprocess.run(["sh", ...])`）与 `:57`；
- `test/ast/sh181_tmp_outside.sh:39` 与 `:51`。

macOS `/bin/sh` 是 bash，因此本地永远绿；Ubuntu `/bin/sh` 是 dash，在
`test/c-boundary-wrap.sh:92` 的 `exec -a` 处失败（dash 不支持）。

## 修复方向

- `c-boundary-wrap.sh` 在非 bash 下自举到 bash（`BASH_VERSION` 缺失时重执行
  `bash "$0" "$@"`），并/或把调用点显式改成 `bash`；
- 验收：dash 容器内 `sh test/c-boundary-wrap.sh` / `p86_errors.sh` /
  `sh181_tmp_outside.sh` 不再因 shell 方言失败；`ubuntu-clang-smoke` 的
  p86/errors + sh181 guard 转绿。

## 处置（DEV，2026-12-18）

- `test/c-boundary-wrap.sh`：`BASH_VERSION` 缺失时 `exec bash "$0" "$@"` 自举；
- `test/ast/p86_errors.sh` 的两个调用点与 `test/ast/sh181_tmp_outside.sh`
  的两个调用点改为显式 `bash`。

红证（baseline `0cc4e736f`，dash 调用旧 wrapper）：
```console
$ TMPDIR=/tmp CT_C_BOUNDARY=1 dash .temp/ci26old/test/c-boundary-wrap.sh /usr/bin/true
.temp/ci26old/test/c-boundary-wrap.sh: 92: exec: -a: not found
# rc=127
```

绿证：
```console
$ TMPDIR=/tmp CT_C_BOUNDARY=1 dash test/c-boundary-wrap.sh /usr/bin/true
# rc=0
$ podman run --rm -v "$PWD":/src -w /src ubuntu:24.04 \
    sh -c 'TMPDIR=/tmp CT_C_BOUNDARY=1 sh test/c-boundary-wrap.sh /bin/true test/ast/28_switch/prog.ct'
# /bin/sh -> dash; rc=0
$ sh test/ast/sh181_tmp_outside.sh <ct>   # OK (5 checks)
$ sh test/ast/p86_errors.sh <ct>          # 23 passed, 0 failed
```

版本动作：按 D-43 随 M1 批归置；status 保持 `open`，待 REV 复核。

**全量门禁**：`40d5946d3` 后 `selfhost/check-all.sh` → **OK (15 hard gates green)**。

## 追加（DEV，2026-12-18）：macos-clang g7 红——#line 绝对路径泄漏

CI run `50216032574` 的 macos-clang 在 governance gates 步骤红。根因不是 dash，
而是 SH-164 的 `#line` 注入路径未走 `stable_path()`：四个发射点里
`ShellWriter.h.ct:524`（raw block 后恢复）与 `DeclWriter.h.ct:2222/2243/2287`
（closure trampoline）直接发 `env.path`，把生成机的绝对仓库路径写进
`ct_runtime.c`；golden 在本地钉死该路径后，任何别的 checkout 路径都逐字节不同。

修复：四处统一改 `source::ScratchNs::stable_path(...)`；sh130 multi golden
重钉为相对形态。验收：同一编译器对相对/绝对输入产出逐字节一致；
`check-goldens-ast` 33/33、`check-emit-goldens` 4/4；种子重签 + check-seed
两轮逐字节；GCC 容器 check-warnings 774 ok/0 failed。

**D-45 第二尾巴（ci.yml L193）**：macos-clang 的 `bash test/gates/sh193_g1_negative.sh`
缺 `<repo-root>` 参数，脚本 `${1:?usage}` 直接失败。改为传 `$GITHUB_WORKSPACE`；
本地无参 rc=1、带 root rc=0 验证。

**全量门禁（stable_path + ci.yml 修复后）**：`657ce512a` 后
`selfhost/check-all.sh` → **OK (15 hard gates green)**；GCC 容器
check-warnings 774 ok/0 failed；goldens 33/33、emit 4/4；seed 两轮逐字节。

**D-45 尾巴三（ubuntu-gcc installer acceptance）**：run `50226884314` 里
`selfhost/check-install.sh` 的 E 段把硬门禁数写死为 10，且 grep 锚点
`^run_gate "` 与 check-docs.py 的计数口径不一致（实际 11）。改为按
check-docs.py 同款正则动态计数并断言两侧一致。本地 `check-install: OK`。

## CI 验收（DEV，2026-12-18）

同一 run `50235653423` 三 job 全绿；dash 与 installer acceptance 两尾巴均闭合。
status 保持 `open`，待 REV 复核转 verified。

## 机械验收自翻（D-48 B，DEV，2026-12-19）

D-48 B 机械验收条件（门禁绿 + 证据全在卡/commit、无口径判断）满足：dash
容器 wrapper / p86 / sh181 绿证已在卡内；run `50235653423` 三 job 全绿，
最新 run `50435288881` 三 job 全绿。状态由 open 翻 verified，待 REV 周抽检。
