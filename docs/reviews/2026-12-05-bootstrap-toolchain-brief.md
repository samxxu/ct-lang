# 简报：bootstrap C 评审工具链安装

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-05 |
| 对象 | macOS arm64 / Homebrew 7.0.19；评审报告 [2026-12-05-bootstrap-c-quality-review.md](2026-12-05-bootstrap-c-quality-review.md) |
| 结论 | **Yes，值得装；但不要对 `valgrind`/`perf` 直接 `brew install`。** 这两者在 macOS 上不可用或不可靠，用 Podman/Linux 或 macOS 替代品 |

## 1. 当前实际情况

本机已安装 LLVM，但工具不在 `PATH`：

```text
/opt/homebrew/opt/llvm/bin/clang-tidy
/opt/homebrew/opt/llvm/bin/scan-build
/opt/homebrew/opt/llvm/bin/run-clang-tidy
```

所以 `clang-tidy`、`scan-build` 不需要再装，只需要加 PATH。

`brew info valgrind` 明确要求 **linux**：

```text
valgrind 3.28.0 ... requirements: [linux]
```

`perf` 没有 Homebrew formula；它是 Linux `perf_event_open` 工具，macOS 原生不可用。

## 2. 推荐安装

```sh
# 必装：独立静态分析器
brew install cppcheck

# 可选：生成 compile_commands.json，给 clang-tidy 用
brew install bear

# 可选：host 侧计时/对比（perf 的 macOS 替代之一）
brew install hyperfine

# 可选：体积归因（没有也不影响，size/nm 已够用）
brew install bloaty
```

LLVM 已装，确认：

```sh
brew install llvm          # 已安装则跳过
export PATH="$(brew --prefix llvm)/bin:$PATH"
clang-tidy --version
scan-build --version
```

建议把 `export PATH=...` 写进 shell profile，否则每次都要手动加。

## 3. 不要直接装

```sh
# 不要：
brew install valgrind
brew install perf
```

原因：

- `valgrind` 的 Homebrew formula 只支持 Linux；macOS arm64 没有可用原生构建；
- `perf` 不是 macOS 工具；即使找到同名 formula，也不等价于 Linux `perf stat`，不能测 `perf_event_open`。

## 4. 替代方案

### valgrind：用 Podman 跑 Linux 构建

```sh
podman run --rm --platform linux/arm64 \
  -v "$PWD:/src:ro" -w /tmp \
  ubuntu:24.04 bash -lc '
    set -eu
    apt-get update
    apt-get install -y gcc valgrind
    cp -R /src /tmp/ct
    cd /tmp/ct
    cc -std=c99 -g -O0 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ct
    valgrind --leak-check=full --show-leak-kinds=all \
             --errors-for-leak-kinds=definite,indirect \
             --error-exitcode=99 \
             /tmp/ct -v
  '
```

注意：

- 容器里重新编译的是 **Linux** 二进制；不能拿 macOS 的 `ct` 进去跑 valgrind；
- 首次拉 Ubuntu + apt 需要网络；
- 完整 155k 行编译器在 valgrind 下很慢，先跑 `-v` / 单个样例，再做全量。

### perf：Linux VM / Podman + 特权

```sh
podman run --rm --privileged --platform linux/arm64 \
  -v "$PWD:/src:ro" -w /tmp \
  ubuntu:24.04 bash -lc '
    apt-get update
    apt-get install -y linux-perf gcc
    cp -R /src /tmp/ct && cd /tmp/ct
    cc -std=c99 -O2 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ct
    perf stat -d /tmp/ct -v
  '
```

`--privileged` 也不保证容器里能访问 host 的 PMU；如果 `perf stat` 报 `permission`/`not supported`，就把它当“本环境不可用”，不要伪造数据。

macOS 替代：

```sh
hyperfine --warmup 3 './.temp/bootstrap-review/ct-base -v'
/usr/bin/time -l ./.temp/bootstrap-review/ct-base compile examples/72_u16_strings/prog.ct -o /tmp/x.c
xcrun xctrace list templates       # Instruments，图形化
```

## 5. 安装后建议跑的 commands

### cppcheck

```sh
cppcheck --enable=warning,style,performance,portability \
  --inconclusive --std=c99 --language=c \
  -I bootstrap/ct-ast bootstrap/ct-ast \
  2> .temp/bootstrap-review/cppcheck.log
```

### scan-build

```sh
export PATH="$(brew --prefix llvm)/bin:$PATH"
scan-build --status-bugs -o .temp/bootstrap-review/scan-build \
  cc -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o .temp/bootstrap-review/ct-scan
```

### clang-tidy

先生成 compile database：

```sh
export PATH="$(brew --prefix llvm)/bin:$PATH"
bear --output .temp/bootstrap-review/compile_commands.json -- \
  cc -std=c99 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o .temp/bootstrap-review/ct-bear

run-clang-tidy -p .temp/bootstrap-review/compile_commands.json \
  -checks='-*,bugprone-*,clang-analyzer-*,cert-*,performance-*' \
  'bootstrap/ct-ast/.*\.c$'
```

`clang-tidy` 对 15.5 万行会很慢；先跑 `Driver.c`/`Parser.c`/`Pkg.c`/`EmitExpr.c`，再全量。

## 6. 这些工具分别补什么

| 工具 | 补的能力 | 对本次评审的价值 |
| --- | --- | --- |
| `cppcheck` | 独立于 Clang 的可移植性/资源/风格检查 | 交叉验证 `clang --analyze`，减少单分析器盲区 |
| `clang-tidy` | bugprone、cert、performance、analyzer | 补充 UAF/null/整数/API 误用 |
| `scan-build` | 路径敏感的 Clang analyzer HTML 报告 | 把现有 `clang --analyze` 结果可视化、可复查 |
| `valgrind` | Linux 下的泄漏/越界/未初始化 | 补 macOS ASan 不能做 LeakSanitizer 的空白 |
| `perf` | Linux 硬件/软件事件、周期/指令 | 补运行质量维度；macOS 上只能用替代方案 |
| `hyperfine` | host 侧 wall-time 对比 | 编译时间/样例运行时间的快速回归 |
| `bloaty` | 二进制 section/符号体积归因 | 补 `.text` 增长来源；`size/nm` 不够时用 |

## 7. 结论

- **应该装** `cppcheck`、`bear`、`hyperfine`（可选 `bloaty`）；
- `clang-tidy`/`scan-build` 已经在 `/opt/homebrew/opt/llvm/bin`，只需 PATH；
- **不要 brew 装** `valgrind`/`perf`；用 Podman/Linux 或 macOS 替代；
- 装完后建议重新跑一次 `cppcheck` + `scan-build` + 代表样例 valgrind，再把新结果并入评审报告；
- 本简报只给安装/使用方案，不修改任何源码。

## 8. 2026-12-05 实测补充

### 8.1 已安装 / 缺失

| 工具 | 状态 |
| --- | --- |
| `cppcheck` | ✅ `/opt/homebrew/bin/cppcheck`（2.22.0） |
| `bear` | ✅ 4.3.0 |
| `hyperfine` | ✅ 2.0.0 |
| `bloaty` | ✅ 1.1 |
| `clang-tidy` / `scan-build` | ✅ 在 `/opt/homebrew/opt/llvm/bin`，但不在 PATH |
| `qemu-system-arm` | ✅ QEMU 11.1.3 |
| `renode` | ✅ 1.17.0 |
| `arm-none-eabi-gcc` | ✅ |
| `openocd` / `st-flash` / `picotool` / `probe-rs` | ✅ |
| `valgrind` | ❌ macOS 无原生支持 |
| `perf` | ❌ macOS 无原生支持 |
| Podman machine | ⚠️ CLI 有，VM/socket 未启动；agent 沙箱内无法创建 lockfile |

### 8.2 Podman：先启动 machine，再拉镜像

在**普通终端**（不是 agent 沙箱）执行：

```sh
podman machine list
podman machine start          # 已有 machine
# 只有 list 为空时才需要：
# podman machine init

podman pull docker.io/library/ubuntu:24.04
podman images
```

当前 agent 内 `podman images` 失败是 socket 未连上，不是没有镜像；启动 machine 后再看。valgrind/perf 容器需要这个 Ubuntu 镜像，并额外 `apt-get install valgrind`（或 `linux-perf`）。

### 8.3 更多可用的模拟硬件

**不需要买板**，QEMU 当前支持：

```sh
qemu-system-arm -M help | grep -E 'b-l475e|microbit|mps2|netduino|lm3s'

# Cortex-M3（现有测试）
qemu-system-arm -M lm3s6965evb ...

# Cortex-M4 / STM32L4 Discovery
qemu-system-arm -M b-l475e-iot01a ...

# Cortex-M0 / nRF51
qemu-system-arm -M microbit ...

# Cortex-M3/M4 MPS2
qemu-system-arm -M mps2-an385 ...
qemu-system-arm -M mps2-an386 ...
```

Renode 已有 STM32F4 Discovery 模型；运行方式：

```sh
# 普通终端（host 模式）
CT_C_BOUNDARY=allow RENODE_MODE=host \
  bash test/baremetal-renode/run.sh ./.temp/bootstrap-review/ct-base

# 或 Podman（先 podman machine start）
CT_C_BOUNDARY=allow RENODE_MODE=podman RENODE_ALLOW_SLOW=1 \
  bash test/baremetal-renode/run.sh ./.temp/bootstrap-review/ct-base
```

agent 内 host 模式会被 sandbox 的 JIT/user-dir 权限挡住；这是环境限制，不是固件失败。

### 8.4 真实硬件（需要购买，不是 brew 能装）

| 板卡 | 用途 | 工具链 |
| --- | --- | --- |
| STM32F4 Discovery / Nucleo-F407 | Cortex-M4、UART/GPIO/ISR/DMA | `brew install arm-none-eabi-gcc open-ocd stlink`，`openocd -f board/stm32f4discovery.cfg` / `st-flash` |
| nRF52840 DK | Cortex-M4 + BLE | `probe-rs`（已装）/ `openocd` |
| Raspberry Pi Pico (RP2040) | Cortex-M0+ | `picotool`（已装）/ `openocd` |
| ESP32 DevKit | Wi-Fi/BLE | `python3 -m pip install --user esptool` + `esptool.py` |
| STM32L475 IoT Node | QEMU 有模型，也可买实物 | 同上 |

真实板不是本次评审的必要条件；先用 QEMU/Renode 过 pre-pilot，再买一块 STM32F4 或 Pico 做真实 UART/GPIO/ISR 验证即可。

### 8.5 ASan leak detection 替代

macOS ASan 不支持 LeakSanitizer；可选：

1. **Linux 容器 + ASan**（推荐）：容器内重新编译 Linux 版 `ct`，`ASAN_OPTIONS=detect_leaks=1`；
2. **Linux 容器 + valgrind**：`--leak-check=full`；
3. macOS `leaks --atExit -- ./.temp/bootstrap-review/ct-base -v`：能跑，但当前系统提示 “not debuggable”，结果只能作弱证据；
4. macOS Instruments / `MallocStackLogging`：图形化，适合交互排查，不适合 CI。

容器命令：

```sh
podman run --rm --platform linux/arm64 \
  -v "$PWD:/src:ro" -w /tmp ubuntu:24.04 bash -lc '
    set -eu
    apt-get update
    apt-get install -y gcc valgrind
    cp -R /src /tmp/ct && cd /tmp/ct
    cc -std=c99 -D_DEFAULT_SOURCE -g -O0 -fsanitize=address \
       -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ct-asan
    ASAN_OPTIONS=detect_leaks=1 /tmp/ct-asan -v
  '
```

### 8.6 全量 check-ast / fuzz

初轮报告按“风险驱动 + 时间预算”抽样，未跑全量；不是不能跑，是为了先交付高置信发现。已在本轮启动：

```sh
bash selfhost/check-ast.sh
bash test/fuzz/run.sh
```

两者都在后台运行；完成后会把结果补进主报告。


## 9. QEMU 命令里的 `...` 是什么

**`...` 是占位符，不是命令的一部分。** 你直接复制带 `...` 的整行，shell 会把 `...` 当成额外参数，QEMU 因此失败。

`-M` 只是选机器；它不代表固件/内核已经就绪。当前仓库里**真正跑通**的是 Cortex-M3 `lm3s6965evb`，完整命令在：

```sh
# 仓库内最稳的跑法（自动生成 C、链接 startup/board、跑 QEMU）
CT_C_BOUNDARY=allow bash test/baremetal-qemu/run.sh ./.temp/bootstrap-review/ct-base
```

它等价于：

```sh
# 1) 生成 freestanding C
CT_C_BOUNDARY=allow ./.temp/bootstrap-review/ct-base build   --freestanding --emit-c test/baremetal-qemu/prog.ct   -o .temp/bootstrap-review/embedded/qemu-c

# 2) 链接 Cortex-M3 镜像
arm-none-eabi-gcc -mcpu=cortex-m3 -mthumb -ffreestanding -nostdlib -O1   -Wall -Wextra -I test/baremetal-qemu -T test/baremetal-qemu/link.ld   test/baremetal-qemu/startup.c test/baremetal-qemu/board.c   .temp/bootstrap-review/embedded/qemu-c/prog.c   -o .temp/bootstrap-review/embedded/qemu.elf

# 3) 运行
qemu-system-arm -M lm3s6965evb -display none -monitor none -serial stdio   -semihosting-config enable=on,target=native   -kernel .temp/bootstrap-review/embedded/qemu.elf
```

其他机器：

- `qemu-system-arm -M b-l475e-iot01a` 只是选 STM32L4 Discovery 模型；需要**为它的内存布局**构建镜像（linker/startup 不同），当前仓库没有对应夹具，不能直接拿 Cortex-M3 的 `qemu.elf` 跑；
- `microbit` 是 nRF51 模型，需要 micro:bit 固件/loader 约定；
- `mps2-an385/an386` 是 MPS2 模型，也需要对应 linker/startup。

所以正确说法是：**这些 machine 模型都在，但不是“装个包就能跑”；每一块板要有匹配的 startup/linker/外设。** 没有 `...`，也没有“通用一条命令”。

## 10. Linux 容器构建的两个 warning

你贴的 Ubuntu 构建日志里还有：

```text
lstat implicit declaration
snprintf '%s' may be truncated
```

它们来自 bootstrap C，不是 QEMU：

- `lstat`：`-std=c99` 下 glibc 不暴露声明；构建时加 `-D_DEFAULT_SOURCE`（或 `-D_POSIX_C_SOURCE=200809L`，或 `-std=gnu99`）；
- `snprintf`：`StmtMatch.h.ct:988` 的 `char lit[64]` 接收最长 159 字节的 `cview`，会截断诊断文本；不是越界，但应放大缓冲或显式截断。

这两条已写入主报告 P2-8/P2-9。

## 11. QEMU `TMPDIR` 根因（2026-12-05 复现）

用户环境里 `test/baremetal-qemu/run.sh` 报 `qemu exited 1`，但手动命令通过。已定位到 **`TMPDIR` 未设置**：

```sh
env -u TMPDIR CT_C_BOUNDARY=allow bash test/baremetal-qemu/run.sh ./.temp/bootstrap-review/ct-base
# qemu exited 134:
# qemu_memfd_alloc() ... failed to allocate shared memory: No such file or directory

TMPDIR=/tmp CT_C_BOUNDARY=allow bash test/baremetal-qemu/run.sh ./.temp/bootstrap-review/ct-base
# OK baremetal-qemu
```

macOS QEMU 11.1.3 需要 `TMPDIR` 指向可写临时目录；run.sh 只在 `mktemp` 时用了 `${TMPDIR:-/tmp}`，但没有给 QEMU 进程设置 TMPDIR，所以 QEMU 的 memfd 分配失败。

修复命令：

```sh
export TMPDIR=/tmp
CT_C_BOUNDARY=allow bash test/baremetal-qemu/run.sh ./.temp/bootstrap-review/ct-base
```

长期修复（测试脚本改动，需确认）：

```sh
# 在 test/baremetal-qemu/run.sh 开头加：
: "${TMPDIR:=/tmp}"
export TMPDIR
```

或运行前：

```sh
TMPDIR=/tmp CT_C_BOUNDARY=allow bash test/baremetal-qemu/run.sh ...
```

这不是固件/QEMU machine 问题；`lm3s6965evb` 和 `qemu.elf` 都正常。

## 12. QEMU 真实根因：固定 `timeout 10` 太短

用户环境实测：

```text
直接 qemu                    -> boot ok / tick=3
timeout 60 qemu              -> boot ok / tick=3
run.sh（timeout 10）          -> qemu exited 1
debug-10（timeout 10）        -> qemu exited 1
debug-no-timeout             -> qemu_rc=0
```

同一份 `fw.elf`（sha256 相同）在 `timeout 60` 下通过，在 `timeout 10` 下失败；不是 ELF、QEMU 版本或 TMPDIR。

原因：`run.sh` 固定 `timeout 10`；在这台机器上 QEMU 的启动/首次运行超过 10 秒，收到 SIGTERM 后退出（脚本看到 `qemu exited 1`，不是 124）。我本地机器启动更快，所以 10 秒能过，造成“我这边通过、你那边失败”的差异。

最终修复（已落 `test/baremetal-qemu/run.sh`）：

```sh
qemu_timeout=${QEMU_TIMEOUT:-0}   # 默认不套外部 timeout
if [ "$qemu_timeout" -gt 0 ]; then
    timeout "$qemu_timeout" "$qemu" ...
else
    "$qemu" ...
fi
```

原因进一步缩小：**直接 QEMU、timeout 60 在交互 shell 都能过，但脚本里的 timeout+QEMU 组合仍返回 `qemu exited 1` 且 stderr 为空**；因此默认改为直接运行，`QEMU_TIMEOUT=<seconds>` 才启用本地 watchdog。CI 自身有 job timeout 兜底。

失败时现在会保留 `$work` 并打印最多 20 行 `qemu.err`，不再只留一句 `FAIL`。
