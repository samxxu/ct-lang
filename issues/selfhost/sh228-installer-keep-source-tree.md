---
id: SH-228
title: "安装器保留源码树：share/ct/src/<ref> + 出处 manifest"
status: open
area: selfhost
severity: P3
opened: 2026-12-24
confirmed-by: USER（2026-12-24 指令"可以，那就这样安排吧。请落库"）
---

# SH-228 · 安装器保留源码树

## 背景（USER 2026-12-24 提出）

v1.9.0 安装后 Next steps 指引用户 `git clone` 才能跑 examples，而源码 tarball 其实
刚被下载、验签、解包过，装完即删（install.sh:97 `trap 'rm -rf "$work"'`）。USER 裁定：
**源码应保留在本地**——首跑体验（examples/tutorial 即装即跑）+ 出处审计
（验签 tarball 的摘要落地本机 = 已装二进制的 provenance 凭证）。

量级实测（v1.9.0 git archive）：全树 66M（docs 21M + test 15M + bootstrap 9.4M +
selfhost 5.9M + issues 4.2M + battle 3.9M + examples 2.3M + 其余零头）。

## 设计（2026-12-24 定稿）

| 决策点 | 方案 |
|---|---|
| 位置 | `$(dirname prefix)/share/ct/src/<ref>/`——与已装 `lib/core` 同根（XDG share）；**不进 `~/.ct`**（那是包存储 `$CT_HOME/pkg/...`，语义不同） |
| 覆盖 | `CT_SRC_DIR` 环境变量重定向；`--no-src` / `CT_NO_SRC=1` 退出阀 |
| 默认行为 | 安装成功后 `cp -R` 整树到目标 + 写 manifest；重装同版本覆盖（先删后拷），不同版本按目录并存 |
| 清理 | **不做自动清理**；手动 `rm -rf`（后续可加 `--prune-src`，不在本卡） |
| 保留范围 | **全树不裁剪**——裁剪省 ~25M 但制造第二种安装形态（双份测试），且破坏「本目录 = 验签 tarball 原样」的出处声明；瘦身 `--src-slim` 另议不入本卡 |
| manifest | `<src>/<ref>/.ct-install-manifest`：ref、验过的 tarball sha256、安装日期（UTC） |

## 版本漂移已消

启动器从不引用 src 目录（只设 `CT_CORE_DIR` 指向 lib/core 层）；src 按版本命名，
升级并存新目录，无混用面。源码目录是**纯人读产物**：examples/tutorial/审计。

## 实施

- [install.sh](../../install.sh) 新增 §5.5（约 30 行）：默认拷树 + manifest；
  `--no-src`/`CT_NO_SRC=1` 跳过并 say 提示；`CT_SRC_DIR` 覆盖目标
- Next steps 文案更新：examples 指向本地路径
  `ct build ~/.local/share/ct/src/v1.9.0/examples/01_greeter/greeter.ct -o /tmp/greeter`，
  删「get the sources first: git clone」段（该提示为 [SH-212](sh212-install-next-steps-stale-path.md)
  的绕行方案，本卡落地后不再需要）
- [check-install.sh](../../selfhost/check-install.sh) 加例（落地名 H-a..H-e）：
  - H-a：默认安装后 `share/ct/src/<ref>/examples/01_greeter` 存在，manifest 摘要与
    安装日志的 archive sha256 一致
  - H-b：`--no-src` 与 `CT_NO_SRC=1` 安装后 src 目录不存在
  - H-c：连装两个不同 ref 后两个版本目录并存；同版本重装替换（无陈旧文件）；
    `CT_SOURCE_DIR` 安装记 `tarball=local`
  - H-d：`CT_SRC_DIR` 重定向根目录
  - H-e：预置 `share/ct/src` 符号链接在破坏性写前被拒且目标不被写

## 验收

- A1：默认安装留存全树 + manifest 三字段齐全且摘要与日志一致
- A2：`--no-src` / `CT_NO_SRC=1` 不留 src（其余安装产物不受影响）
- A3：双版本并存 + 同版本重装覆盖（无重复目录）
- A4：check-install.sh 新例全绿 + 现有 G1～G10 不回归
- A5：Next steps / README 安装节文案同步

## 关联

[SH-125](sh125-installed-toolchain-builtin-layer.md)（安装验收先例，本卡测试挂同文件）·
[SH-212](sh212-install-next-steps-stale-path.md)（Next steps 不可执行缺陷——前案绕行，
本卡根治）·
SEC-24/F02a（tarball 验签链——manifest 摘要的来源）·
`~/.ct` 包存储（[PkgStore.type.ct](../../selfhost/ct-ast/pkg/PkgStore.type.ct)，
`CT_HOME` 语义，本卡不触碰）

## 红证（DEV，2026-12-24）

新增 `selfhost/check-install.sh` H 段（H-a 归档安装留存 + manifest 摘要对齐；
H-b `--no-src` / `CT_NO_SRC=1`；H-c 双 ref 并存 + 同版本重装替换 + `tarball=local`；
H-d `CT_SRC_DIR` 重定向；H-e 预置 `share/ct/src` 符号链接被拒且目标不被写）。

`baseline: 11c378acc`（旧安装器 + 新测试，`bash selfhost/check-install.sh`）：

```console
FAIL an archive install kept no source tree under share/ct/src/v1.9.0
FAIL a --no-src install failed: ... unknown argument '--no-src' ...
FAIL two refs did not both keep their tree
FAIL a CT_SOURCE_DIR install has no tarball=local manifest line
FAIL a share/ct/src symlink was accepted
FAIL CT_SRC_DIR did not redirect the kept source tree
check-install: FAIL (6 failure(s))
exit=1
```

## 处置（DEV，2026-12-24）

`fixed` 主张：默认安装把验签/取用的整棵源码树保留到 `$(dirname prefix)/share/ct/src/<ref>/`，
并写 `.ct-install-manifest`（三行：`ref=` / `tarball=` / `installed=` UTC ISO）；`--no-src`
与 `CT_NO_SRC=1` 跳过并 say 提示；`CT_SRC_DIR` 重定向根目录；Next steps 指向本地源码树；
README 中英安装节同步。

实现（实现提交：本提交）：

- `install.sh` §5.5：整树拷到 `share/ct/src/<ref>/`（`tar` 排除 `.git`/`.temp`/`.ctbuild`
  ——发布 tarball 本无这些目录，全树 66M 不裁剪；本地 `CT_SOURCE_DIR` 检出也不留构建垃圾）；
  manifest 的 `tarball=` 在归档安装写 `sha256:<验签值>`、在本地源码安装写 `local`；
  同 ref 重装先删该 ref 目录再拷（替换不嵌套），不同 ref 并存。
- 新增 `--no-src`（usage + 解析）、`CT_NO_SRC=1`、`CT_SRC_DIR`（相对路径按启动目录解析）；
  `--version` 的 ref 增目录名字符校验（`[A-Za-z0-9._-]`）防路径注入；预置
  `share/ct/src` 符号链接在第一次破坏性写之前即拒绝（SEC-14 家族）。
- `selfhost/check-install.sh` H 段（H-a..H-e）。
- `README.md` / `README.en.md` §2 安装节补源码树位置与退出阀。

验收证据（`bash selfhost/check-install.sh`，新例 + 原 G1～G10 全绿）：

```console
ok   a default install keeps share/ct/src/v1.9.0 with a manifest matching the verified archive
ok   --no-src keeps no source tree and says so
ok   CT_NO_SRC=1 keeps no source tree
ok   a same-version reinstall succeeds
ok   a same-version reinstall replaces the tree (no stale file)
ok   two refs coexist under share/ct/src (v tag and 40-char commit)
ok   a CT_SOURCE_DIR install records tarball=local in the manifest
ok   a share/ct/src symlink is refused (rc=1), the target is untouched
ok   CT_SRC_DIR redirects the kept source tree
check-install: OK (seed-built ct, clean copy, version 1.9.0)
```

- A1～A5 逐项见上；A4 现有 G1～G10 无回归（`ok` 全部保留）；A5 文案已同步。
- 门禁：check-docs OK；g1/g6/g8 OK；`bash selfhost/check-all.sh` → `check-all: OK (16 hard gates green)`（gate 8 `check-install.sh` 37 ok / 0 failed）。
- CI：run `51593178696`（657a93c87）三 job 全绿——ubuntu-gcc ✅（含 SH-125 installer
  acceptance，新 H-a..H-e 在 ubuntu 24.04 / dash 下全绿）/ ubuntu-clang-smoke ✅ / macos-clang ✅。
- Checker（`checker-sh228`，D-60②）：**绿**（A1～A5 逐项满足；独立重跑 check-install 37 ok、g0/g1/g6/g7/g8/check-docs 全绿）。
