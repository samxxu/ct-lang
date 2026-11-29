# Windows 支持评估（2026-11-30）

| 项 | 值 |
| --- | --- |
| 基线 | `57c38562` |
| 日期 | 2026-11-30 |
| 席位 | REVIEW |
| 对象 | `ct` 编译器、内置层 `lib/core`、`std` 包、安装/分发、测试/CI |
| 结论 | **当前不支持 Windows**；按“MinGW 预览 → Beta → 生产级”三档，约 **4–6 / 12–16 / 18–24 人周**；若要求 MSVC/clang-cl 原生，再加 **4–6 人周**。**若首要目标是嵌入式硬件开发，先做 5–7 人周的 Windows-host/embedded 切片，而不是完整 Windows；但 strict 模式下 std 缺口是通用 Windows 的硬门槛。** |
| 说明 | 本轮是静态审计，没有 Windows 真机；估算按 1 名熟悉 C/构建的工程师计，误差约 ±30–50%。 |

## 0. 结论先行

Windows 不是“改几个路径分隔符”就能支持的项目。当前有三层阻塞：

1. **编译器宿主代码依赖 POSIX**：`stat` / `mkdir` / `realpath` / `getcwd` / `opendir` / `readdir` / `getpid` / `unlink`，集中在 `Module`、`ModuleBoundary`、`Cache`、`Pkg`、`PkgIndex`；
2. **CLI 用 `system()` 调 `cc`，且参数按 POSIX shell 单引号拼**：Windows `cmd.exe` 不认单引号，编译器路径、源文件路径、`-o` 都会坏；
3. **安装、包管理、std、测试体系都是 POSIX/shell 形态**：`install.sh` 生成 `#!/bin/sh` launcher，`ct get` 依赖 `git` + `timeout` + `umask` + `/dev/null`，std 的 `process`/`fs`/`net` 等是 POSIX 后端，CI 只有 Linux/macOS。

建议分档，不要一次性追“全平台完全对等”：

| 档 | 范围 | 估算（1 人） | 适合 |
| --- | --- | ---: | --- |
| **A 预览** | Windows 11 + MinGW-w64 + MSYS2/Git Bash；`ct` 能从 seed 构建；`ct build` hello / trait / ADT；不要求包管理器和完整 std | **4–6 人周** | 内部验证、早期用户 |
| **B Beta** | A + PowerShell 安装器 + `ct get` 基本可用 + `std` 的 fs/io/env/time/errno 最小 strict 集 + Windows CI smoke | **12–16 人周** | 公开 Beta |
| **C 生产级** | B + 完整 `check-all`/golden/安装/分发 + `std` 全面（含 process/net/wchar/locale）+ 文档/支持矩阵 | **18–24 人周** | 正式支持 |
| **D MSVC 原生**（可选） | 不依赖 MinGW，使用 MSVC/clang-cl；emitter 属性、C11、`lib.exe`、`/std` 参数 | **再加 4–6 人周** | 企业 Windows 环境 |

如果只要求“在 Windows 上编译 Ct 生成的 C”，不要求 `ct` 本身运行在 Windows，则可以先做 **2–4 人周** 的 target-only 验证；但它不解决 `ct get`、安装器和 std 的问题，不能当作“Windows 支持”交付。

## 1. 当前证据

### 1.1 编译器宿主直接 include POSIX 头

- [`selfhost/ct-ast/frontend/module/Module.h.ct`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L22-L23)：`<sys/stat.h>`、`<unistd.h>`；
- [`ModuleBoundary.h.ct`](../../selfhost/ct-ast/frontend/module/ModuleBoundary.h.ct#L12-L13)：同上；
- [`tool/cache/Cache.h.ct`](../../selfhost/ct-ast/tool/cache/Cache.h.ct#L19)：`<sys/stat.h>`；
- [`tool/pkg/Pkg.h.ct`](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct#L17-L19)：`<sys/stat.h>`、`<dirent.h>`、`<unistd.h>`；
- [`tool/pkg/PkgIndex.h.ct`](../../selfhost/ct-ast/tool/pkg/PkgIndex.h.ct#L12-L13)：`<sys/stat.h>`、`<dirent.h>`。

这些不是“只在测试里”的依赖；它们参与编译器的主路径：模块边界、include 根、缓存戳、包目录遍历。

### 1.2 关键 POSIX 调用

审计到的实际调用（不含 parser 里仅作为 C 类型白名单的 pthread 名称）：

| 调用 | 使用点 | Windows 对应 |
| --- | --- | --- |
| `stat` / `S_ISDIR` / `S_ISREG` | `Module.h.ct:2514`、`ModuleBoundary.h.ct:131`、`Cache.h.ct:88`、`Pkg.h.ct:628` | `_stat` / `GetFileAttributesW` |
| `mkdir` | `ModuleBoundary.h.ct:132`、`Cache.h.ct:206`、`Pkg.h.ct:1419/1495/3397` | `_mkdir` / `CreateDirectoryW` |
| `realpath` | `ModuleBoundary.h.ct:143`、`Module.h.ct` 的路径规范化 | `_fullpath` / `GetFullPathNameW` |
| `getcwd` | `Module.h.ct:1811` | `_getcwd` |
| `opendir` / `readdir` / `closedir` | `Pkg.h.ct:614/618/637/1422/...` | `FindFirstFileW` / `FindNextFileW` |
| `getpid` | `Pkg.h.ct:4478`（临时文件名） | `_getpid` / `GetCurrentProcessId` |
| `unlink` / `remove` / `rename` | `Pkg.h.ct` 临时文件提交 | `_unlink` / `MoveFileExW` |
| `access` | `Module.h.ct:2515`（shim 可读性） | `_access` |
| `setenv` / `HOME` | `Pkg.h.ct:1729/3354-3361` | `_putenv_s` / `USERPROFILE` |
| `strcasecmp` | 路径/名字比较 | `_stricmp` |
| `umask` | `Pkg.h.ct:1637/1651/1661`（git 临时文件） | 无直接对应，改用 ACL/临时目录 |

### 1.3 `system()` + 单引号：最硬的 CLI 阻塞

[`Module.h.ct:4620-4623`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4620-L4623) 明确写：

> 每个路径都用单引号包起来；`--cflags` / `--ldflags` 原样透传。

然后：

- [`Module.h.ct:4683`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4683) `st = system(cmd);`
- `ccpath` 默认取 `$CC` 或 `cc`（`Module.h.ct:4623-4625`）；
- `-std=c99`、`-I`、`-fvisibility=hidden`、`-o` 都是 POSIX 形态；
- `--lib` 还调用 `ar rcsD` / `ar rcs`（`Module.h.ct:4208-4245`）。

Windows `cmd.exe` **不把单引号当引号**；`system()` 还会经过 `cmd /c`。即使装了 MinGW，`'C:\path\main.c'` 也会被当成带引号的字面文件名。必须改成：

1. 平台抽象 `ct_spawn`（`CreateProcessW` 或 `_spawnvp`）；
2. Windows 参数用双引号 + 正确的 `CommandLineToArgvW` 转义；
3. 或者完全绕开 shell，直接构造 argv 调 `CreateProcess`。

这不是一行 `#ifdef`；它还影响 `Pkg` 的 `system("git ...")`。

### 1.4 包管理器是 shell 语义

[`Pkg.h.ct:1573`](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct#L1573)：

```c
return system("git --version >/dev/null 2>&1") == 0;
```

[`Pkg.h.ct:1631`](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct#L1631)：

```c
if (system("command -v timeout >/dev/null 2>&1") == 0) { ... }
```

后续 git 命令还使用：

- `umask 077`；
- `GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=true` 环境前缀；
- `>/dev/null`；
- 单引号路径；
- `HOME`、`CT_HOME`（`Pkg.h.ct:3354-3361`）。

这些在 `cmd.exe` 下全部不成立。包管理器要么重写为 argv 形式的 `CreateProcess`，要么先只支持在 MSYS2/Git Bash 中运行。

### 1.5 安装与分发

[`install.sh:154-171`](../../install.sh#L154-L171) 生成 `#!/bin/sh` launcher，使用 `ln -sf`、`chmod`、`install` 风格路径；Windows 没有 `/bin/sh`、默认没有 `ln -s` 权限。

[`docs/dist.md:159`](../../docs/dist.md#L159) 明确：

> 只发 `linux-x64`；macOS / Windows 产物不在 v0-PH-83 范围。

`.github/workflows/` 也只有 Ubuntu/macOS runner，没有 Windows：`ci.yml:17`、`release.yml:22`。

### 1.6 C 运行时/生成物

`lib/core/Str.shim.h` 的 `static ... __attribute__((unused))` 是 GCC/clang 扩展（[`Str.shim.h:60-65`](../../lib/core/Str.shim.h#L60-L65)）；MinGW 支持，MSVC 不支持。生成 C 的 `-fvisibility=hidden`、`ar rcsD`、`std=c99` 也都是 GNU/POSIX 工具链假设。

### 1.7 std 包

`std` 不是本仓代码，但它是 Windows 支持的一部分。按 [`docs/std-catalog.md`](../std-catalog.md)：

- 纯数据/算法模块（`str`、`utf8`、`num`、`math`、`search`、`arena`、`test`）相对可移植；
- POSIX 宿主模块（`fs`、`io`、`process`、`time`、`env`、`errno`、`locale`、`wchar`、`net`）需要 Windows 后端；
- `process` 的 `fork/exec/wait/signal` 语义在 Windows 上不是一一对应，必须重新定义。

### 1.8 测试与 CI

- 仓库有 **280 个 `.sh`、约 5 万行 shell**；
- 测试大量使用 `mktemp`（240 处）、`grep`（231）、`sed`（201）、`find`（33）、`timeout`（10）、`ln -s`、`chmod`；
- 现有 CI 没有 Windows job。

这决定“能编译”不等于“能验收”：`check-all` / golden / 安装 / 包管理都要在 Windows 上跑，或者明确划出 Windows 子集。

## 2. 工作分解

| # | 工作包 | 具体内容 | 估算 |
| --- | --- | ---: | ---: |
| W1 | **启动/seed 验证** | 在 Windows 11 + MinGW-w64 + MSYS2 下编译 `bootstrap/ct-ast`；跑通 `ct -v`；记录所有编译/链接错误 | 1–2 人周 |
| W2 | **编译器宿主可移植层** | 新 `platform` 小层：`stat/mkdir/realpath/getcwd/opendir/readdir/getpid/unlink/access/setenv/strcasecmp`；5 个文件改造；路径规范化和大小写/长路径策略 | 3–4 人周 |
| W3 | **命令行/工具链** | 用 `ct_spawn`/`CreateProcess` 替代 `system`；Windows 引号；`cc` 自动探测（`gcc`/`clang`/`cc`）；`.exe` 后缀；`-I/-o` 保持 MinGW 兼容；`ar`/`--lib` 的 Windows 路径 | 2–3 人周 |
| W4 | **C 运行时/生成物** | `__attribute__` 宏、`ssize_t`、`strdup`、文本模式 CRLF、`stdout` 二进制模式；MinGW 先通过，MSVC 另计 | 1–2 人周 |
| W5 | **包管理器** | `git` 调用 argv 化、`timeout`、`umask`、`/dev/null`、`HOME`/`USERPROFILE`、`CT_HOME`、临时文件 `getpid`、路径分隔符、`opendir` 遍历 | 2–3 人周 |
| W6 | **安装/分发** | `install.ps1`；zip/tar 产物；launcher `.cmd`/exe；`CT_CORE_DIR`；`PATH`；卸载/升级；`ct-linux-x64` 之外的 `ct-windows-x64.zip` | 2–3 人周 |
| W7 | **std Windows 后端** | `fs`/`io`/`process`/`time`/`env`/`errno`/`locale`/`wchar`；`net`/`poll` 的 Winsock；`process` 语义重定义 | 6–9 人周 |
| W8 | **CI/测试** | Windows runner（先 MSYS2），安装 MinGW/git；`check-all` 子集 → 全量；CRLF/路径/大小写/`.exe` 归一；golden、安装验收 | 3–5 人周 |
| W9 | **文档/发布** | 支持矩阵、已知限制、PowerShell 快速开始、Windows 产物、版本/Issue/ADR | 1–2 人周 |

这些工作包有重叠：W2/W3/W5 共用 `platform` 层；W4/W7 可以并行；W8 从 W1 后就可以开始 smoke。

## 3. 推荐路线

### 阶段 A：MinGW 预览（4–6 人周）

目标：

```text
Windows 11 + MinGW-w64 + MSYS2/Git Bash
  → 从 bootstrap seed 构建 ct.exe
  → ct build examples/01_greeter
  → ct build examples/53_match_adt
  → ct build 零 import "Hello, Ct!".println()
```

明确不做：PowerShell 安装器、`ct get`、完整 std、Windows 全量 CI。

验收：

- `ct -v`；
- 3 个纯 Ct 样例 + 1 个 `String` 样例；
- 生成 C 用 MinGW gcc 编译、运行；
- 记录 `ct build` 的 cc 原始命令行和退出码；
- Windows 与 Linux 的差异清单（CRLF、路径、`.exe`）。

### 阶段 B：Beta（12–16 人周）

在 A 上增加：

- `install.ps1` + `.cmd` launcher；
- `ct get ct/std` + `ct build` 的项目内 lock/include root；
- std 的 `fs`、`io`、`time`、`env`、`errno`、`testing`；
- Windows CI smoke（GitHub Actions `windows-latest` + MSYS2）；
- 基础文档/已知限制。

### 阶段 C：生产级（18–24 人周）

- std `process` / `net` / `poll` / `locale` / `wchar`；
- `check-all` 全量或明确 Windows 子集；
- golden / 安装验收 / 分发；
- MSVC 作为可选 D（+4–6 周）。

## 4. 关键风险

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| `system()` + 单引号 | 所有 `ct build` 在 Windows 上失败 | 先做 `ct_spawn`，不要试图靠 `cmd` 兼容单引号 |
| POSIX 头（`unistd/dirent/sys/stat`） | 编译器自身无法用 MSVC 编译 | MinGW 先走；MSVC 另立 portability header |
| 包管理器 shell 语义 | `ct get` 全坏 | argv 化 + `git.exe` + 自己的超时；或 Beta 前只支持 MSYS2 |
| std process/net 语义 | Windows 不是 POSIX | 重定义 API，不要假装 `fork` 可用 |
| 测试 CRLF/路径 | golden 大量误报 | 测试前统一 LF / 路径归一；`_setmode` |
| MSVC `__attribute__` | 生成 C 不能编译 | MinGW 先；MSVC 用宏/`__declspec` 或接受不支持 |
| 无 Windows CI | 未知回归 | 阶段 A 就加 windows runner，不等功能齐全 |

## 5. 硬件开发场景的优先级修正

“C 硬件开发主要在 Windows”这个判断**大方向对，但不能一概而论**；要拆成“宿主平台”和“目标工具链”两件事。

### 5.1 宿主平台：Windows 确实很重要

在 MCU / 消费电子 / PCBA 这类硬件开发里，Windows 宿主占比很高：

- 厂商 IDE 与调试链多为 Windows-first：Keil MDK、IAR EWARM、STM32CubeProgrammer、部分 Renesas/TI/NXP 工具；
- 原理图/PCB 与实验室工具：Altium 是 Windows-only；逻辑分析仪、烧录器、串口工具的配套软件也常是 Windows；
- 深圳的中小硬件团队、方案公司、供应链现场，Windows 笔记本 + 厂商 IDE 是常见工作台。

**但没有公开的深圳细分统计**，不能把“常见”写成“几乎全是”。嵌入式 Linux/BSP、Yocto/Buildroot、网络/存储/机器人/车载团队大量使用 Linux；CI 和量产构建服务器通常是 Linux。KiCad 等 EDA 也跨平台。更准确的说法是：

> **Windows 是 MCU/厂商 IDE 的主要宿主；Linux 是嵌入式 Linux/BSP 与 CI 的主要宿主；深圳中小硬件团队 Windows 占比高，但大团队/系统团队是混合环境。**

### 5.2 对 Ct 的含义：Windows 宿主 ≠ 完整 Windows std

硬件开发者对 Ct 的第一需求通常不是 `ct get`/`std::net`，而是：

1. `ct.exe` 能在 Windows 上跑；
2. `ct compile hello.ct -o hello.c` 产出可读 C；
3. 把 C 放进 Keil/IAR/STM32Cube/ESP-IDF 或 `arm-none-eabi-gcc` 工程；
4. 生成 C 不依赖 POSIX/hosted libc，能进 `--freestanding`/裸机工程；
5. 调试、烧录、探针仍由厂商 IDE 负责，Ct 不接管。

这比“把整个 std 的 POSIX 后端搬到 Windows”小得多。**如果目标是硬件开发，应该先做 Windows-host/embedded 切片，而不是先做 18–24 人周的完整 Windows。**

### 5.3 建议的嵌入式 Windows 切片

| 步 | 内容 | 估算 |
| --- | --- | ---: |
| E0 | Windows + MinGW-w64 构建 `ct.exe`；`ct compile` 输出 C；`arm-none-eabi-gcc` 编译运行一个 hello/trait 样例 | **5–7 人周** |
| E1 | Keil MDK（AC6/Clang）与 IAR 的 C99/扩展兼容矩阵；不要求 `ct build` 直接调厂商 linker，先用 `ct compile` + IDE 工程 | **+2–3 人周** |
| E2 | `--freestanding`/裸机样例、启动文件/linker、无 libc/POSIX 假设；复用 `test/baremetal-qemu` / `test/baremetal-renode` 的探针 | **+2–4 人周** |
| E3 | Windows 安装器/PowerShell 快速开始；仅覆盖 `ct compile` + 样例，不承诺 `ct get`/std | **+1–2 人周** |

**合计：嵌入式 Windows 预览约 8–12 人周**；如果只支持 `arm-none-eabi-gcc` + `ct compile`，可压到 **5–7 人周**。完整 Windows（包管理、std、net、全量 CI）是 **18–24 人周**。

### 5.4 厂商工具链的具体风险

- **Keil AC6** 基于 Clang，通常能接受 C99 与多数 GNU `__attribute__`；AC5 更旧，需实测；
- **IAR ICCARM** 的 C99/扩展支持与 `__attribute__` 子集不同，不能假设与 GCC 等价；
- 生成 C 的 `_Atomic` 是 C11；老 AC5/IAR 可能不支持，原子特性需要降级或显式报错；
- 裸机没有 `fwrite`/`stdout`/`malloc` 的宿主语义，`print`/`String` 需要 retarget 或明确不支持；
- `ct build` 当前调宿主 `cc` 并拼 POSIX 参数；嵌入式应先走 `ct compile`，不要把“能在 Windows 上 `ct build` PC 程序”误当成“能直接生成 Keil 工程”。

### 5.5 优先级建议

如果资源有限，按这个顺序：

1. **Windows 宿主 + `ct compile` + `arm-none-eabi-gcc`**（5–7 周）；
2. **Keil/IAR 兼容矩阵 + 裸机样例**（+4–7 周）；
3. **Windows 安装器/文档**（+1–2 周）；
4. **再考虑** `ct get`、完整 std、`net`、全量 Windows CI（剩余 8–12 周）。

**结论：** 对“C 硬件开发”这个市场，Windows 优先级确实应高于通用桌面；但正确的第一刀是 **Windows 宿主 + 嵌入式 C 输出**，不是先把整个 POSIX std 搬到 Windows。深圳的 Windows 占比高这个方向成立，但不应作为“所有硬件开发都在 Windows”的绝对判断。

## 6. strict 模式下的 std 缺口：不是体验问题，是可用性问题

这一点比“多写几个 `#ifdef`”更关键。Ct 的 strict C 边界规定 `.ct` / `.h.ct` 不能直接
`#include`，C 互操作必须走 `<base>.shim.h` 或 `.m.ct`。所以 std 在 Windows 上缺失时，用户不是
“少一个便利库”，而是**每个项目都要自己重写一层平台 shim**。

### 6.1 没有 std 时，一个普通 Windows 项目要自己写什么

| 能力 | 没有 std 的后果 | strict 下必须补的东西 | 量级 |
| --- | --- | --- | ---: |
| 文件读写 | 不能 `#include <stdio.h>` 直接用；要自己封装 | `.shim.h` + `.m.ct` + 错误码映射 | 50–150 行 |
| 目录/`stat` | 路径遍历、存在性、mtime 全无 | `FindFirstFileW` / `_stat` shim | 100–200 行 |
| 环境变量/参数 | `HOME`/`PATH` 读取无标准入口 | `GetEnvironmentVariableW` + UTF-8 转换 | 50–100 行 |
| 时间/计时 | `clock_gettime` 不可用 | `QueryPerformanceCounter` / `GetSystemTimePreciseAsFileTime` | 50–100 行 |
| 进程/spawn | 没有 `fork`；`system` 语义不同 | `CreateProcessW` + 等待/退出码 + 引号 | 100–200 行 |
| socket | Winsock 初始化、关闭、错误码都不同 | `WSAStartup` / `closesocket` / `WSAGetLastError` | 200+ 行 |
| Unicode 路径 | Windows 路径是 UTF-16；`char *` 会坏 | `wchar_t` ↔ UTF-8 + `U16Str`/`Wchar` | 100+ 行 |

这些 shim 本身是合法的 strict 写法，不是“必须关 strict”。但每个项目都重写一遍，正是标准库应该
消除的成本。`--c-boundary=allow` 可以作为逃生口，不应作为 Windows 的默认开发方式。

### 6.2 哪些 std 模块是 strict 通用项目的门槛

| 模块 | 对 strict 通用项目 | Windows 后端难度 |
| --- | --- | --- |
| `std::fs` | **必须**：文件/目录/存在性/元数据 | 中（`_stat`/`FindFirstFileW`/UTF-16） |
| `std::io` | **必须**：文件/标准流/管道 | 中（CRT fd vs HANDLE） |
| `std::env` | **必须**：环境变量/路径 | 低 |
| `std::time` | **必须**：时钟/定时 | 低–中 |
| `std::errno` | **必须**：错误码 | 低（`GetLastError` 映射） |
| `std::wchar` / `std::locale` | 高（中文路径/区域） | 中 |
| `std::process` | 高（构建工具/子进程） | 高（`fork` 无对应） |
| `std::net` | 中–高（服务/客户端） | 高（Winsock） |
| `std::poll` / `select` | 随 net | 高 |
| `std::str`/`utf8`/`num`/`math`/`search`/`arena`/`test` | 低（大多可移植） | 低 |

对硬件开发，`fs/io/env/time/errno` 仍然需要（工程文件、日志、构建脚本）；`process/net` 可以后置。
但“Windows 上能跑 hello”与“Windows 上能写一个真实工具”之间，差的就是这组最小 std。

### 6.3 估算修正

原报告的 `std` Windows 后端 4–6 周，是“API 骨架 + 常用模块能编译”的量级；按 strict 可用性
（fs/io/env/time/errno + wchar/locale + 基本 process）更保守地估：

- **最小 strict 集**（fs/io/env/time/errno）：**3–4 人周**；
- **加上 wchar/locale/process/net/poll**：**再 3–5 人周**；
- `std` Windows 总计约 **6–9 人周**；
- 因此 Beta 从 10–14 上调到 **12–16 人周**，生产级从 16–22 上调到 **18–24 人周**。

这不是估算膨胀，而是把“strict 模式下 std 是基础设施”算进去；如果只做编译器宿主和 `ct compile`，
可以维持 5–7 人周的嵌入式切片，但那不覆盖通用 Windows 工具开发。

### 6.4 建议的交付顺序

1. **先交 `std::fs` / `std::io` / `std::env` / `std::time` / `std::errno` 的 Windows 后端**，
   这是 Beta 的门槛；
2. 再加 `std::wchar` / `std::locale`，解决中文路径；
3. `std::process` 用 `CreateProcessW` 重新定义语义，不伪装 POSIX `fork`；
4. `std::net` / `poll` 放最后；
5. 在文档里提供“最小 shim 模板”，让厂商 SDK 类无法标准化的 API 仍有统一写法。

**结论：** 对 strict 模式，std 缺失确实会让“很多都要走 shim”从个别需求变成普遍成本。Windows 支持
不能只算编译器移植；**最小 strict std 集是通用 Windows 的硬门槛**，也是 Beta 与“能跑 demo”的分界线。

## 7. 结论

- **当前 Windows 支持度：0（未支持）**；代码、安装、CI、分发都没有 Windows 路径。
- **最小可用预览**：约 **4–6 人周**（MinGW + Git Bash，功能子集）。
- **公开 Beta**：约 **12–16 人周**（含最小 strict std 集）。
- **生产级全量**：约 **18–24 人周**（约 4.5–6 人月）；MSVC 原生再加 **4–6 人周**。
- 最优先顺序：**W1 启动 → W2/W3 编译器宿主与 spawn → W5 包管理 → W6 安装 → W7 std（最小 strict 集为 Beta 门槛）→ W8 CI**。
- 不建议先做 MSVC：POSIX 宿主 + emitter 属性 + 工具链参数会同时放大成本；MinGW 能先验证语言/生成物，再决定是否值得为 MSVC 付 4–6 周。
