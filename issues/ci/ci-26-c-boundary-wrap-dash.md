# CI-26 · c-boundary-wrap.sh 用 bash 专有 `exec -a`，Ubuntu /bin/sh=dash 失败

| 项 | 值 |
| --- | --- |
| 模块 | test / CI |
| 严重度 | **P1**（ubuntu-clang-smoke 的 p86/errors + sh181 guard 红） |
| 状态 | **open** |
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
