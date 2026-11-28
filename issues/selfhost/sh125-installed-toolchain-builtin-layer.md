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

| 步 | 内容 | 前置 | 执行方 | 是否阻塞 v1.2.0 tag |
| --- | --- | --- | --- | --- |
| F1 | **dist 打包带内置层**：`selfhost/make-dist.sh` 的 tarball 增加 `lib/core`，`ct` 改为**按自身位置解析路径的启动器**，解压到任意目录即可用（不依赖 cwd、不依赖 `CT_CORE_DIR`） | §3.1 已修复（`22225b26`）；无其它前置 | DEV | **是**——D1 重出 dist 必须产出可用产物 |
| F2 | **`find_builtin()` 判定改权威来源**：不再以「路径末段是否为 `lib/core`」判定内置层，改以 `CT_CORE_DIR`（或安装清单/启动器给出的路径）为权威 | 无；可与 F1 并行（文件集不重叠：`backend/…/Module.h.ct` vs `selfhost/make-dist.sh`） | DEV；ARCH 先定判定优先级 | 否——排 tag 后技术债批 |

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
