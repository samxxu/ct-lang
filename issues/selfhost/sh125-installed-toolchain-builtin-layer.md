# SH-125 · 安装版 `ct` 找不到内置层；`CT_CORE_DIR` 只认路径拼写作 `lib/core`

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（安装 / 内置层查找） |
| 定性 | 安装缺口 + 路径判定缺陷 |
| 严重度 | **High**（安装版无法构建任何用到 `String` / `Vec` / `Map` 的程序） |
| 锚点 | `b8fa37e6`（2026-11-29） |
| 状态 | open |
| 负责人 | DEV（实现）；REV（复核）；REQ（验收） |
| 依据 | 所有者 2026-11-29 要求把本地源码装到系统目录时实测发现 |

## 1 现象（2026-11-29 实测，`ct v1.2.0`）

### 1.1 `install.sh` 只装二进制，不装内置层

```console
$ cd /Users/samxx/dsh-ws/ct-lang && CT_SOURCE_DIR=. ./install.sh
==> installed /Users/samxx/.local/bin/ct (ct v1.2.0) and /Users/samxx/.local/bin/ctc
```

安装目录里只有 `ct` 与 `ctc`。随后在仓库外构建任意使用 `String` 的样例：

```console
$ cd /tmp && ct build /path/examples/01_greeter/greeter.ct -o hello
/path/examples/01_greeter/greeter.ct:20:1: error: no method 'print' for type 'String'
```

原因：内置层 `lib/core` 未随安装落地；`find_builtin()` 的五步查找
（`CT_CORE_DIR` → 旧 `CT_STD_DIR` → `./lib/core` → 输入的同级 `../lib/core` → 旧拼写回退，
`selfhost/ct-ast/frontend/module/Module.h.ct` `find_builtin()`）**都不覆盖"安装目录相对路径"**。
仓库内能构建，是因为 `./lib/core` 命中第 3 步。

### 1.2 `CT_CORE_DIR` 指向的目录必须**叫 `lib/core`**

把同一份 `lib/core` 复制到 `~/.local/share/ct/core` 并显式设置 `CT_CORE_DIR`：

```console
$ CT_CORE_DIR=$HOME/.local/share/ct/core ct build …/greeter.ct -o g
/Users/samxx/.local/share/ct/core/Vec.h.ct:78:1: error: 'Map' is a built-in type and cannot be redeclared
/Users/samxx/.local/share/ct/core/Vec.h.ct:88:1: error: a pub method needs a pub struct in a .h.ct unit
/Users/samxx/.local/share/ct/core/Vec.h.ct:115:17: error: use of an undeclared variable
```

同一批文件放到 `~/.local/share/ct/lib/core`（路径末两段仍是 `lib/core`）后，**同样的命令成功**：

```console
$ CT_CORE_DIR=$HOME/.local/share/ct/lib/core ct build …/greeter.ct -o g && ./g
Hello, I'm Tom, age 36
Hello Jerry, I'm Tom
```

说明内置层的"这是内建层、允许声明 `Map` /`Vec`"判定**依赖路径拼写**，而不是"`CT_CORE_DIR` 指向的树就是内置层"
这一语义。`find_builtin()` 的注释写明"`CT_CORE_DIR` is authoritative"，与此行为矛盾。

## 2 影响

- 用户按 README 快速开始 `curl … | sh` 安装后，**只能编译不需要内置层的程序**；`String` / `Vec` / `Map` /
  `Option` / `Result` / `Box` 全部不可用，而这几乎是所有真实程序；
- 文档 `docs/dist.md` 的产物自检只验 `ct -v` 与两个样例的冒烟，**未覆盖"安装后脱离源码树构建"**，因此门禁抓不到；
- 用户只能靠"保留源码 checkout + 手动 `CT_CORE_DIR=<repo>/lib/core`"绕过，与"安装到系统目录"的目标冲突。

## 3 要求（待 ARCH 定口径，DEV 实施）

> **§3.1 已修复（2026-11-29，`22225b26`）**：`install.sh` 现在把 `lib/core` 装到
> `<prefix 的上级>/share/ct/lib/core`，编译器载荷放 `<…>/libexec/ct/`，并在 `$prefix/ct`
> 生成启动器（`CT_CORE_DIR` 未设时指向随装的内置层，用户显式设置优先；按 `$0` 分派
> `ct` / `ctc`，`ctc -v` 仍打印 `ctc v…`）。`check-install.sh` 新增断言 F：在**仓库外**
> 用安装后的 `ct` 构建 `examples/01_greeter` 并校验输出；自检 `check-install: OK`。
> **§3.2（路径拼写判定）仍开放**，见下表第 3 条。

1. ~~**安装侧**：`install.sh` 安装内置层…~~ **已完成 `22225b26`**；
2. **查找侧**：把"是否内置层"的判定从**路径拼写**改为**是否由 `CT_CORE_DIR` / 安装清单给出**，
   使目录名不含 `lib/core` 时行为一致；
3. **判据**：在临时目录（仓库外）用 `PATH` 里的 `ct` 构建 `examples/01_greeter` 与 `examples/52_box_new`
   成功并输出一致；`install.sh` 的安装后自检包含这两步（`01_greeter` 已由断言 F 覆盖，`52_box_new` 待补）；
4. **回归**：`check-install.sh` 增加"仓库外构建"用例（**已完成**）；`check-seed` / `check-ast` 不受影响。

## 4 现状绕过（2026-11-29 起不再需要）

`install.sh` 已自带内置层与启动器；只有**手工拷贝二进制**（不经 `install.sh`）时才需要：

```bash
mkdir -p "$HOME/.local/share/ct/lib" && cp -R lib/core "$HOME/.local/share/ct/lib/core"
export CT_CORE_DIR="$HOME/.local/share/ct/lib/core"
```

注意 `CT_CORE_DIR` 指向的目录**必须以 `lib/core` 结尾**（§1.2 未修的缺陷）。

## 5 排期（REQ 2026-11-29，两步，可分开提交）

| 步 | 内容 | 前置 | 执行方 | 状态 | 是否阻塞 v1.2.0 tag |
| --- | --- | --- | --- | --- | --- |
| F1 | **dist 打包带内置层**：`selfhost/make-dist.sh` 的 tarball 增加 `lib/core`，`ct` 改为**按自身位置解析路径的启动器**，解压到任意目录即可用（不依赖 cwd、不依赖 `CT_CORE_DIR`） | §3.1 已修复（`22225b26`）；无其它前置 | DEV | **已完成**（2026-11-29；REV verified，见 §9） | **是**——D1 重出 dist 必须产出可用产物（已解除） |
| F2 | **`find_builtin()` 判定改权威来源**：不再以「路径末段是否为 `lib/core`」判定内置层，改以 `CT_CORE_DIR`（或安装清单/启动器给出的路径）为权威 | 无；可与 F1 并行（文件集不重叠：`backend/…/Module.h.ct` vs `selfhost/make-dist.sh`） | DEV；ARCH 先定判定优先级 | **仍 open**（排 tag 后技术债批，见 §9.7） | 否——排 tag 后技术债批 |

**F1 判据**（必须全过）

1. `bash selfhost/make-dist.sh` 产出的 `ct-linux-x64.tar.gz` 内含 `ct`、`ctc`、`lib/core/**`；
2. 解压到临时目录，在**没有源码树、`CT_CORE_DIR` 与 `CT_STD_DIR` 都 unset** 的环境里：
   `./ct -v` == `ct v1.2.0`，`./ctc -v` == `ctc v1.2.0`，
   `./ct build <greeter.ct> -o g && ./g` 输出两行 hello；
3. `lib/core/**` 随包落地且完整：`tar -tzf` 里该目录的文件数与仓库
   `find lib/core -type f | wc -l` 相等（当前 **11**：8 个 `.h.ct` + `ct.pkg` + 2 个 README）；
4. `sha256sum -c` 通过；`docs/dist.md` 的产物内容与自检段同步（属 REQ/EDITOR 落，不占 DEV）；
5. 若 QEMU 冒烟资产可用，沿用既有冒烟；不可用则记 `UNVERIFIED`，不阻塞。

**F2 判据**

1. 把 `lib/core` 复制到**不以 `lib/core` 结尾**的目录（如 `~/.local/share/ct/core`），设 `CT_CORE_DIR` 后
   `ct build examples/01_greeter/greeter.ct` 成功；
2. `CT_CORE_DIR` 指向不存在目录仍是硬错（现有 §1 行为不变）；
3. 回归：`check-ast` fixpoint、`check-seed` 两轮、`CT_C_BOUNDARY=allow` goldens 25/25、`check-warnings` 0；
4. 若 F2 与 F1 的启动器重复设定路径，以 F2 的权威优先，启动器退化为兜底。

> **顺序约束**：F1 必须在 **D1（从最终源码重出 dist）之前**；F2 与 1.2 收口无关，不进 tag。

## 6 不做

- 不在本 issue 改 `lib/core` 的 `ct.pkg`（D-032 的内部层 allow 口径不变）；
- 不改已发布命名契约、不改 C ABI、不 bump 版本；
- 不把 `dist/` 入 git。

## 7 关联

- `install.sh`、`selfhost/check-install.sh`
- [Module.h.ct `find_builtin()`](../../selfhost/ct-ast/frontend/module/Module.h.ct)（五步查找）
- [dist.md](../../docs/dist.md) §1（产物自检口径）、[DOC-87](../docs/doc-87-lib-core-rename.md)（`lib/core` 迁移）

## 8 容器验证记录（REQ 2026-11-29）

环境：`podman 6.2.0` + `localhost/ct-ci:24.04`（Ubuntu 24.04、gcc 13.3.0、GNU tar 1.35），
源码以 `:ro` 挂入，全部在容器内构建与运行。

| # | 场景 | 结果 |
| --- | --- | --- |
| V1 | `CT_SOURCE_DIR=/src sh /src/install.sh --prefix /opt/bin`（本地树） | ✅ `ct v1.2.0` / `ctc v1.2.0`；`/w`（无关目录）里 `ct build 01_greeter` 输出两行 hello；层落在 `/opt/share/ct/lib/core` |
| V2 | 归档分支：与 GitHub 同构的 `ct-lang-main/` 顶层目录 + 桩 `curl` 喂本地 tar.gz（固定版 `install.sh`） | ✅ 走了 `downloading → extracted to …/src/ct-lang-main → installed`；`ct`/`ctc` 版本正确，仓库外构建通过 |
| V3 | 真实 `github.com/samxxu/ct-lang` 直装（容器内 `curl` 下载 main.tar.gz） | ⚠️ 下载/解包/构建/安装链路 ✅，但取到的是 **push 前的旧 `install.sh`**（本地领先 `origin/main`），因此旧脚本不装内置层——需 **D2 推送后复跑**这一条 |
| V4 | 容器内依赖 | `ct-ci` 镜像**无 `curl`/`wget`**；`install.sh` 在无这两个工具时会明确报错并提示 `CT_SOURCE_DIR`。容器化使用需先装 `curl` 或 `wget` + `ca-certificates` |
| V5 | 相对 prefix：`cd /w5 && … --prefix relbin`（脚本内部会 `cd` 到源码树） | ✅ 解析为 `/w5/relbin`，启动器内嵌 `/w5/share/ct/lib/core`；从 `/` 与 `/far` 调用均正常——`0a0dda53` 修掉了「按源码树 cwd 解析相对 prefix」的缺陷 |

**结论**：路径处理在容器内无问题（V1、V2、V5 覆盖「本地树」「归档带版本后缀目录」「相对 prefix」三种形态）；
真实 GitHub 直装的**组合验证**（固定脚本 + 真实下载）要等 D2 推送后用同一条命令复跑。

**回归防线**：`.github/workflows/ci.yml` 的 `ubuntu-gcc` 作业新增 `installer acceptance (SH-125)` 步骤，
直接跑 `selfhost/check-install.sh`（`0a0dda53`）；它覆盖「干净 `git archive` → 全新 prefix → 仓库外构建
`lib/core` 程序」这条链，上述路径缺陷若回归，CI 会红。

## 9 处置：F1 已完成（EDITOR 落库，2026-11-29）

> 依据 [SH-125 F1 独立复核](../../docs/reviews/2026-11-29-sh125-f1-rev.md) §8：**F1 verified**、
> **F2 仍 open**（报告 §6.5）、阻断性未过项 0。状态字段**保持 `open`**：F1 只是本 issue
> 两步中的一步，F2（内置层判定改权威来源）尚未实现，不得因 F1 变绿把本条目置 `verified`。
> 本段只补台账与边界表述，未改源码 / seed / 版本，未 push、未打 tag；verified 的判定出自
> 上述报告，非 EDITOR 自判。

### 9.1 提交（红 → 修 → 复核）

| 角色 | sha | 内容 | 核对 |
| --- | --- | --- | --- |
| 红（test，DEV 分支） | `04ae7eae` | `p83_dist.sh` 内容断言改为「ct/ctc + 仓库 `lib/core` 文件集逐文件比对」；新增 `selfhost/check-dist-install.sh`；`ci.yml` 接线 | 基线 `1fdbf4fe` 上两个脚本 `--require` 均为硬失败（REV §2.2） |
| 修（feat，DEV 分支） | `e81ac9b6` | `make-dist.sh` 显式文件列表把 `lib/core/**` 打进 tarball，并给分发包 `ct` 链入仅出包生效的 `/proc/self/exe` 启动片段；同步 `docs/dist.md` | 与 main 上的 `8c35ccd8` 同一改动 |
| 红（main，可达） | `58a3f9e9` | 同 `04ae7eae` | 是 `8c35ccd8` 的父提交，`baseline 1fdbf4fe` 为其祖先（REV §2.1） |
| 修（main，REV 复核对象） | `8c35ccd8` | 同 `e81ac9b6`（`feat(dist)`） | `git rev-list --parents -n1 8c35ccd8` → `58a3f9e9`（REV §2.1，T-7） |
| 复核 | `81ddcd2f` | `docs(review): SH-125 F1 产物自带内置层复核通过` | REV 报告 §2–§8 |

DEV 分支 `issue/sh125`（`04ae7eae`→`e81ac9b6`）与 `main` 上的 `58a3f9e9`→`8c35ccd8`
**只差 SH-124 的两份文档**（`git diff --stat` 仅 `docs/reviews/2026-11-29-sh124-rev.md`
与 `issues/selfhost/sh124-ct-accepts-struct-cast.md`），F1 相关树逐字节相同；验收以 main
上可达的 `58a3f9e9` / `8c35ccd8` 为准。`8c35ccd8` 正文写「父提交 `04ae7eae`」是 rebase 前
的等价 test 提交（REV §6.1）；提交链本身正确，不回改历史，收口记录按本节实际父提交记。

### 9.2 F1 五条判据（issue §5，逐条）

| # | 判据 | 结果 | 证据 |
| --- | --- | --- | --- |
| F1-1 | tarball 内含 `ct`、`ctc`、`lib/core/**` | 通过 | `tar -tzf` 共 **13** 行（REV §3.2；本工作树自建产物同样 13 行，见 §9.3） |
| F1-2 | 解压到临时目录、`CT_CORE_DIR`/`CT_STD_DIR` unset、仓库外：`./ct -v`、`./ctc -v`、`./ct build greeter.ct` 两行 hello | 通过 | `check-dist-install: OK (version 1.2.0 …)` 10 项全 ok；`p83_dist: OK`（REV §3.3）；移动目录 / 外部符号链接另测（REV §3.4，§9.4） |
| F1-3 | `lib/core/**` 完整：tar 内文件数 = 仓库 `find lib/core -type f \| wc -l`（当前 **11**） | 通过 | 11 = 8 个 `.h.ct` + `ct.pkg` + 2 个 README；`check-dist-install` 的计数与逐文件比对两项均 ok（REV §3.2） |
| F1-4 | `sha256sum -c` 通过；`docs/dist.md` 产物内容与自检段同步 | 通过 | `ct-linux-x64.tar.gz: OK`；`docs/dist.md` §1/§2/§4/§5 在 `8c35ccd8` 内同步（REV §3.2、§5.1） |
| F1-5 | QEMU 冒烟资产可用则沿用，不可用记 `UNVERIFIED` 不阻塞 | 按允许路径 | 本机无 QEMU 资产：`smoke: UNVERIFIED (see docs/dist.md …)`；产物执行改由 amd64 容器验证（REV §7） |

### 9.3 产物（13 项 / 11 个 `lib/core` 文件）

```console
$ tar -tzf ct-linux-x64.tar.gz | wc -l
13
$ tar -tzf ct-linux-x64.tar.gz
ct
ctc
lib/core/Box.h.ct
lib/core/Option.h.ct
lib/core/README.en.md
lib/core/README.md
lib/core/Result.h.ct
lib/core/Str.h.ct
lib/core/String.h.ct
lib/core/Vec.h.ct
lib/core/ct.pkg
lib/core/utf16/U16Str.h.ct
lib/core/utf16/U16String.h.ct
```

- 13 = `ct` + `ctc`（指向 `ct` 的符号链接）+ 11 个 `lib/core/**`；tar 无目录项，解包时建目录，
  与 [make-dist.sh 的显式文件列表](../../selfhost/make-dist.sh#L152)一致；
- 模式：`ct` 0755、`ctc` 0777 符号链接、`lib/core/**` 0644，解包后 `ct` 可执行；
- `sha256sum -c` 通过。REV 两次出包的摘要为 `9c5b8c63…`（macOS + zig 交叉）与 `51bd7eb5…`
  （amd64 原生），本工作树自建为 `66d95abb…`；三者不同是预期的（`docs/dist.md` §5 未承诺
  bit-for-bit 可复现），发布以当次 `.sha256` 为准，**不把任一摘要当固定契约**。

### 9.4 静态 ELF、`CT_CORE_DIR` 优先、移动解压

```console
$ file -b ct
ELF 64-bit LSB executable, x86-64, version 1 (SYSV), statically linked, with debug_info, not stripped
# Linux amd64 容器内（REV §3.5）：
$ ldd ct
	not a dynamic executable
```

- **静态性**：`file` 与 `ldd` 均为静态（REV §3.5；本工作树 macOS 侧 `file` 同样报
  `statically linked`，本机无 `ldd`）。脚本标签的宽窄见 §9.5；
- **移动解压**：把解包目录 `mv` 到含空格的新路径后，从仓库外 cwd、从解包目录内、从 `/`、
  经解包目录外的 `ct`/`ctc` 符号链接调用，`ct -v`/`ctc -v`/`build`+运行全部通过；启动片段
  用 `/proc/self/exe` 解析，`strings` 未见 `/Users/…`、工作树或构建目录绝对路径（REV §3.4）；
- **显式 `CT_CORE_DIR` 优先**：把随包层复制到 `alt/lib/core` 并改坏，显式设置后构建失败指向
  **显式设置的那份**（`alt/lib/core/String.h.ct:586:1: error: …`），说明随包层不覆盖显式设置；
  指向不存在目录仍是硬错（`ctc: CT_CORE_DIR points to a missing directory: …`，REV §4.1）；
- **单独复制 `ct`、无相邻 `lib/core`**：退回 `find_builtin()` 的旧查找；cwd 下有 `./lib/core`
  时恢复（REV §4.3）。

### 9.5 边界：`check-dist-install` 的 “static ELF” 标签只断言 ELF 形状

[`selfhost/check-dist-install.sh:139`](../../selfhost/check-dist-install.sh#L139) 打印
`ok unpacked ct is a static ELF 64-bit x86-64`，但 `case` 实际只匹配 `ELF 64-bit … x86-64`，
**不要求 `statically linked`**；[`p83_dist.sh`](../../test/ast/p83_dist.sh#L94) 也只查 ELF 形状
（其标签写 `ELF 64-bit x86-64 (…)`，不声称 static）。本次 F1 的静态性由 `file` + `ldd` 独立
确认（§9.4），**F1 判据满足**；把这两处标签/断言收紧为真正的静态检查属后续改动，不在本轮
落库范围（未改源码）。在此之前，「门禁绿」不等于「静态性已由门禁断言」。

### 9.6 门禁（REV 独立复跑 + 本次落库实跑）

REV 报告 §5（`issue/sh125rev` @ `8c35ccd8`）：

```console
$ bash selfhost/check-all.sh
check-all: OK (8 hard gates green)
# L0 4/0；pkg 165/0；AST 1794 passed / 0 failed / 7 skipped；warnings 630 ok / 0 failed；
# semantics 24 assertions；docs OK（3971 links / 489 files）；goldens 25/25；
# seed 73 .c + 75 .h 两轮逐字节、hand-edit 负例变红
$ bash tools/check.sh g1 / g5 / g6 / g8
g1: OK (76 card(s), 76 ledger row(s)；12 active cards)
g5: OK (91 criteria)
g6: OK (331 issues; open=1 verified=313 rejected=13 deferred=2 superseded=2)
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

7 个 skip 与 F1 相关的只有 p83 dist（本机无 QEMU 资产、无 `dist/`）：REV 在 amd64 容器内用
`--require` 单独跑通，**有效覆盖 1795 pass / 0 fail**，不是回归（REV §5.2）。`g6` 的
`open=1` 就是本条目——F2 未修，符合预期。

本次 EDITOR 落库实跑（本工作树 `issue/sh125edit` @ `81ddcd2f` + 本文件改动，2026-11-29）：

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3982 relative links in 490 files, 2091 fragment(s) in 871 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 24 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 122/122 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 632 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 76 card(s), 76 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6
g6: OK (331 issues; open=1 verified=313 rejected=13 deferred=2 superseded=2)
$ bash tools/check.sh g8
g8: OK (PN-2 version coherence; 9 legacy offsets)
```

`g6` 仍是 `open=1`（本条目），表示 F1 的完成没有被记成整条 verified——与 §9.7 一致。
（`g8` 只为确认版本/台账一致性而顺手复跑，不在本轮任务门禁清单内。）

### 9.7 F2 仍 open（排 tag 后技术债批）

- §1.2 的路径拼写判定未动：[`Parser.h.ct:3183`](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L3183)
  仍用 `strstr(path, "lib/core/")` 判定容器名可否重声明，
  [`Module.h.ct:1513`](../../selfhost/ct-ast/frontend/module/Module.h.ct#L1513) 仍用
  `strstr(path, "lib/core/Box.h.ct")` 判定 builtin Box 的 cycle 边；
- F2 判据 1 仍未过：`CT_CORE_DIR` 指向不以 `lib/core` 结尾的目录时，REV 实测仍报 `Vec`/`Drop`
  等重声明错误（REV §6.5）；F2 判据 4（F2 权威优先、F1 启动器退化为兜底）尚无实现；
- **`CT_STD_DIR` 优先级留 F2**：随包启动片段只在 `CT_CORE_DIR` unset 时导出，旧键
  `CT_STD_DIR` 会被间接压过——设 `CT_STD_DIR` 指向改坏的 `lib/core`、不设 `CT_CORE_DIR` 时
  构建仍按随包层成功，只打印 `ctc: warning: CT_STD_DIR is deprecated; use CT_CORE_DIR`，
  `rc=0`（REV §4.2）。F1 判据只要求两键都 unset，`docs/dist.md` 也只承诺「显式
  `CT_CORE_DIR` 优先」，故不阻断 F1；旧键与随包层/权威源的先后顺序由 F2 定
  **权威查找顺序**时一并裁定，本 issue 不在 F1 段预设；
- 因此本条目 `status` 保持 `open`；F2 完成并由 REV 复核后，才可整体置 `verified`
  （或按 REQ 决定把 F2 拆成独立条目）。

### 9.8 未覆盖（EDITOR 落库边界）

本次落库只实跑 `check-docs` / `g1` / `g6` / `g8`（见 §9.6），`check-all`/`check-ast`/
`check-seed`/`check-goldens`/容器内 dist 复跑的计数与逐字节证据引用 REV 报告 §2–§5，未在
落库会话重跑；未在 Linux/x86-64 容器内复跑 `check-dist-install.sh` 与 `p83_dist.sh`
（本机 macOS arm64，脚本按设计返回 77）。
未改源码 / seed / 版本，未 push、未打 tag。REV 报告 §6.2（红证 baseline 早一个 docs-only
提交）与 §6.4（`docs/dist.en.md` 未同步）为非阻断观察，本段不代改：前者按 §9.1 记实际
父提交，后者留发版前同步。
