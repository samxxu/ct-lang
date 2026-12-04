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
