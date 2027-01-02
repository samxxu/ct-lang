# 分发产物：`ct-linux-x64.tar.gz`

> 中文 · [English](dist.en.md) · 产物格式自 v0-PH-83 起 · **当前版本 1.5.0** · 契约 [§4.4](planning/ct-pkg-get-contract.md)、[D-014](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md) 第 6 条

每个 MINOR 发布一份 Linux x64 产物，供 `ct-pkg/index` 的 CI 与不装源码的用户钉版本使用。
产物**不入 git**（`dist/` 在 `.gitignore`）；发布时上传到 GitHub Release 的稳定 URL。

## 目录

- [1. 产物](#1-产物)
- [2. 构建](#2-构建)
- [3. 在非 Linux 主机上验证 Linux 二进制](#3-在非-linux-主机上验证-linux-二进制)
- [4. 验收（E83-6）](#4-验收e83-6)
- [5. 已知边界](#5-已知边界)
- [6. 已接受残余（安装器）](#6-已接受残余安装器)

## 1. 产物

```text
ct-linux-x64.tar.gz           # ct、ctc -> ct 符号链接、LICENSE、LICENSE.EXCEPTION、内置层 lib/core/**
ct-linux-x64.tar.gz.sha256    # `<hex>  ct-linux-x64.tar.gz`，sha256sum -c 可校验
```

`ct` 是自带的 Linux x86-64 静态 ELF；内置层（`Vec` / `Map` / `Str` / `String` / `Option` /
`Result` / `Box`）以 `lib/core/**` 随包落地，文件数与仓库 `find lib/core -type f | wc -l`
相等（当前 13）。`LICENSE`（GPL-3.0-or-later）与 `LICENSE.EXCEPTION`（输出例外）也随包放在
tarball 根目录，用户转发 `ct` 时不必再回仓库取许可文本（PKG-17/FR-22）。二进制启动时按**自身位置**（Linux 的 `/proc/self/exe`）解析同目录的
`lib/core`：`CT_CORE_DIR` 未设置时把它导出为内置层路径，显式设置仍优先；因此解压到任意目录
即可用，不依赖 cwd，也不需要源码树。`ctc` 是同一二进制的兼容符号链接，`ctc -v` 仍打印
`ctc v…`。

```console
$ tar -tzf dist/ct-linux-x64.tar.gz
ct
ctc
LICENSE
LICENSE.EXCEPTION
lib/core/Box.h.ct
lib/core/CharStr.m.ct
lib/core/Option.h.ct
lib/core/README.en.md
lib/core/README.md
lib/core/Result.h.ct
lib/core/Str.h.ct
lib/core/Str.shim.h
lib/core/String.h.ct
lib/core/Vec.h.ct
lib/core/ct.pkg
lib/core/utf16/U16Str.h.ct
lib/core/utf16/U16String.h.ct
$ mkdir -p /tmp/ct-dist && tar -xzf dist/ct-linux-x64.tar.gz -C /tmp/ct-dist
$ cd /tmp && env -u CT_CORE_DIR -u CT_STD_DIR /tmp/ct-dist/ct -v
ct v1.5.0
$ env -u CT_CORE_DIR -u CT_STD_DIR /tmp/ct-dist/ctc -v
ctc v1.5.0
```

版本串取 `selfhost/ct-ast/main.ct` 的 `CTC_VERSION`（当前 `1.5.0`），随发布版本变化；示例里的
`v1.5.0` 只是当前值，不是固定契约。**`.sha256` 的具体 hex 不写进文档**：每次发布由
`selfhost/make-dist.sh` 重新生成，以最终 `dist/ct-linux-x64.tar.gz.sha256` 与 Release 资产为准；
本文只给 `<hex>` 占位与校验方法，不复制会过期的摘要。

安装形态：`ct` 与 `lib/core` 是相邻的相对关系，把整个解压目录留在同一处（例如
`~/.local/share/ct/`，再把 `ct`/`ctc` 链到 `~/.local/bin`）即可；只复制 `ct` 一个文件时
找不到同目录的 `lib/core`，会退回旧行为（cwd 有 `lib/core` 才能解析内置层），不再保证开箱
即用。**不是**动态链接运行时：除构建程序时的 `cc` 外没有外部依赖。

稳定 URL（发布后）：

```text
https://github.com/samxxu/ct-lang/releases/download/v<MAJOR>.<MINOR>.<PATCH>/ct-linux-x64.tar.gz
https://github.com/samxxu/ct-lang/releases/download/v<MAJOR>.<MINOR>.<PATCH>/ct-linux-x64.tar.gz.sha256
```

index CI 钉版本时校验 sha256，再 `tar -xzf` 取 `ct`；不要 `curl | sh` 未校验的二进制。

### tag 与 release 分离

- **tag 只是指针**：推送 `vX.Y.Z` tag 会触发 build/preflight，但不等于要出 GitHub Release。
- **`v1.2.1` 与 `v1.2.2` 已出 Release**；其中 `v1.2.2` 是安装器升级修复的例外发布，后续 patch 默认只打 tag，不发版。stable URL 只有在对应 Release 存在时才可用。
- release workflow 的 `publish` job 由仓库变量 `PUBLISH_TAGS` 白名单控制（默认 `v1.2.1,v1.2.2`，逗号分隔多个）。不在名单的 tag 只跑构建与冒烟，`publish` 跳过，因此不会因签名密钥未配置而每次推 tag 都红。
- 需要给某个新版本发版时，把 tag 追加进 `PUBLISH_TAGS`（仓库 Settings → Variables），不靠改 workflow 硬编码。
- `v1.2.1` / `v1.2.2` 的发布流程本身不变：环境审批、拒绝重复发布、`SHA256SUMS` 上传均保留。

## 2. 构建

同一套冻结 seed（`bootstrap/ct-ast`）直接编译，只把目标换成 Linux x86-64：

```console
# Linux 主机（权威路径；优先静态链接，缺静态 libc 时回退到宿主 glibc）
$ bash selfhost/make-dist.sh

# macOS 主机：zig cc 交叉编译到 static musl
$ ZIG=/path/to/zig bash selfhost/make-dist.sh --cross /path/to/zig
```

`make-dist.sh` 打印 `linkage`：`static`（Linux 静态）/ `static musl`（zig 交叉）/ `dynamic (host glibc …)`。
**glibc 基线**：动态产物只能在构建机的 glibc 及以上运行；需要最大兼容性时用 zig 的 static musl。
产物名固定为 `ct-linux-x64.tar.gz`，版本取 `selfhost/ct-ast/main.ct` 的 `CTC_VERSION`。

分发版 `ct` 额外链入一个**只用于出包**的启动片段（由 `make-dist.sh` 生成）：它在 `main()`
之前读 `/proc/self/exe`，仅当 `CT_CORE_DIR` 未设置且同目录存在 `lib/core` 时才导出该路径。
片段不进入 `bootstrap/` seed，也不改变仓库内构建的查找顺序；`make-dist.sh` 的参数、产物名与
`.sha256` 格式都不变。

构建后 `make-dist.sh` 会做一次冒烟：在本机是 Linux 时直接跑 `./ct -v`；否则调用
`selfhost/run-linux-binary.sh`（见 §3）。两者都不可用时打印 `smoke: UNVERIFIED` 并**不**声称通过。

## 3. 在非 Linux 主机上验证 Linux 二进制

`selfhost/run-linux-binary.sh` 用 QEMU 启动一个最小 Linux（Alpine 内核 + 静态 busybox +
一次性 initramfs），把二进制放进去执行，转发 stdout 与退出码。资产不入 git，放在
`.temp/ph83/linux/`（或 `CT_LINUX_ASSETS` 指定的目录）：

```console
$ mkdir -p .temp/ph83/linux
$ curl -fsSL https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/netboot/vmlinuz-virt \
    -o .temp/ph83/linux/vmlinuz
$ curl -fsSL https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox \
    -o .temp/ph83/linux/busybox

$ sh selfhost/run-linux-binary.sh dist-ct/ct -v
ct v1.5.0
```

需要 `qemu-system-x86_64`、`cpio`、`gzip`；缺任一项时脚本退出 77（skip），不伪装成功。
这是本仓在 macOS 上验证 S83d 的路径：zig 交叉构建 + QEMU 启动 Linux 后跑 `ct -v`。

## 4. 验收（E83-6）

```console
$ sh test/ast/p83_dist.sh --require
ok   sha256sum -c accepts the artefact
ok   sha256 matches <hex>
ok   the tarball contains ct, ctc, 2 licences and 13 lib/core files
ok   unpacked ct is executable
ok   unpacked ctc is the ct symlink
ok   ELF 64-bit x86-64 (...)
ok   unpacked ct -v prints 'ct v1.5.0'
p83_dist: OK
```

`--require` 是收口/发布记录用的严格模式：产物缺失或无法在 Linux 上运行即失败。常规
`check-ast` 接线不带 `--require`，在没有 `dist/` 的 CI 上报 `skip`（77），不把“没产物”
记成通过。

安装面（解压后**仓库外**构建）另由 `selfhost/check-dist-install.sh` 覆盖。它要求 Linux
x86-64（CI 或 amd64 Linux 容器），在别处退出 77、不伪装通过：

```console
$ sh selfhost/check-dist-install.sh --require
ok   the tarball carries only ct, ctc, LICENSE, LICENSE.EXCEPTION and lib/core/**
ok   the tarball carries a non-empty LICENSE
ok   the tarball carries a non-empty LICENSE.EXCEPTION
ok   lib/core file count matches the repository (13)
ok   lib/core paths match the repository file for file
ok   sha256sum -c accepts the artefact
ok   sha256 matches <hex>
ok   unpacked ctc is the ct symlink
ok   unpacked ct is a static ELF 64-bit x86-64
ok   repo-external ./ct -v = 'ct v1.5.0' (CT_CORE_DIR/CT_STD_DIR unset)
ok   repo-external ./ctc -v = 'ctc v1.5.0' (CT_CORE_DIR/CT_STD_DIR unset)
ok   repo-external ./ct build greeter.ct succeeds
ok   repo-external ./g prints the two greeter lines
check-dist-install: OK (version 1.5.0, artefact dist/ct-linux-x64.tar.gz)
```

CI 的 `distribution artefact smoke` 步骤在出包后直接调用这个脚本（`--require`），
覆盖“解压到临时目录、环境变量 unset、cwd 在源码树外”的整条链。

## 5. 已知边界

| 项 | 现状 |
| --- | --- |
| 平台 | 只发 `linux-x64`（D-014 第 6 条最小产物）；macOS / Windows 产物不在 v0-PH-83 范围 |
| 内置层 | `lib/core/**` 随包；`ct` 只按自身位置找**同目录**的 `lib/core`，不做安装清单或多前缀搜索。显式 `CT_CORE_DIR` 指向目录**不要求**叫 `lib/core`（SH-125 F2：内置层身份由查找来源决定，与目录名无关）；指向不存在的目录仍是硬错 |
| 可复现 | 未做 bit-for-bit 复现：tar 的 mtime/uid 未归一，zig 版本也影响产物；发布以 `.sha256` 钉住当次产物 |
| 生成 C 确定性 | 同机 `--emit-c` 两次、路径归一后逐字节一致（[TEST-30](../issues/testing/test30-codegen-quality-gates.md) G3 硬门禁）；跨机只在发布时抽一台不同系统做记录性比对（`test/codegen-cross-os.tsv`），不阻断发布 |
| 吊销 | 没有签名/pin 基础设施（D-014 第 6 条）；只提供 sha256 + 稳定 URL |
| 上传 | 本卡不 push、不打 tag；产物在本地 `dist/` 生成并验证，上传由发布动作执行 |

## 6. 已接受残余（安装器）

完整威胁模型与 8 项结论见 [security/threat-model.md](security/threat-model.md) §2；
这里只登记与安装器/产物直接相关的项：

| 残余 | 状态 | 条件 |
| --- | --- | --- |
| 检查到 `rm`/写入之间的 TOCTOU | accepted | POSIX shell 无 `O_NOFOLLOW`；安装器已把窗口压到最小并用 `cd -P` 固定目录，不声称原子 |
| `$top` 为 symlink | fixed | 解析一次物理路径，G10 回归；仍受上面 TOCTOU 窗口约束 |
| `PATH` 继承 | accepted | 安装器按调用者 `PATH` 解析 `cc`/`tar`/`curl` 等；CI/提权安装用干净 `PATH` 或绝对路径 |
| post-link 注入 | accepted | 安装树在用户可写目录；能写它就已拥有该用户；输出目录在编译与归档间被替换属同一边界 |
| root 安装写穿 | accepted | 只从可信源码树安装；共享前缀父目录必须由 root 独占控制；安装器不是提权工具 |
