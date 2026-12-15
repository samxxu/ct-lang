---
id: SH-212
title: "install.sh 的 Next steps 指向安装后即删除的临时解包目录"
status: verified
area: selfhost
severity: P3（安装器文案缺陷：用户照做即失败；不影响已安装的编译器行为）
opened: 2026-12-15
confirmed-by: 本会话 REV 席位（用户 2026-12-15 实跑 v1.7.12 install.sh 反馈）
---

# SH-212 · Next steps 指引在 release 安装语境下不可执行

## 现象（用户原始输出，v1.7.12，macOS）

安装成功后打印：

```console
Next steps:
  ct -h                                  # usage
  ct build examples/01_greeter/greeter.ct -o /tmp/greeter
  /tmp/greeter
```

`examples/01_greeter/greeter.ct` 是相对路径，只存在于安装的临时解包目录
（`$TMPDIR/ct-install.XXXXXX/src/ct-lang-v1.7.12/`），而该目录在脚本退出时
由 trap 删除。用户在新 shell 里照抄第二条命令必然失败。

## 复现

```console
$ curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/main/install.sh | sh
$ ct build examples/01_greeter/greeter.ct -o /tmp/greeter
ct: error: cannot open examples/01_greeter/greeter.ct        # rc!=0
$ ls "$TMPDIR"/ct-install.*
ls: no such file or directory                                  # 解包目录已删
```

期望行为：打印的每条命令在**安装完成后的任意目录**可直接执行，或明示需要
先取得源码树。

## 处置（DEV，2026-12-15）

- 文案改为自足：`ct -h` / `ct --version` 直接可跑；示例标注「在源码树内
  （git clone … 或 CT_SOURCE_DIR 本地安装时所在目录）」；教程链接不变。
- 同卡并带小修：`${TMPDIR:-/tmp}/ct-install.XXXXXX` 在 macOS（TMPDIR 带尾斜杠）
  拼出 `T//…`；无路径字符串比较、功能无损（用户实例已走通），但打印不整洁——
  mktemp 前 `tmpbase=${tmpbase%/}` 归一化。与文案同目的（安装输出可读性），
  并入同一 fix，不另立案。
- 属 V-4 例外（被立案的文档缺陷）：计一次 fix，PATCH +1 → v1.7.13。
- `red: n/a（纯文案，无行为面可红；缺陷证据=用户实跑输出，见现象段）`。
- 待 REV 复核转 verified。

## REV 复核（2026-12-15，径行）

- 独立复现（原始输出，2026-12-15，main=`35134d10c`）：
  `curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/main/install.sh | CT_PREFIX=/tmp/v1713/bin sh`
  → `==> installed /tmp/v1713/bin/ct (ct v1.7.13)`、rc=0；新 Next steps 无 `vv`、
  解包路径无 `T//`；`ct /tmp/hello.ct -o … && cc … && ./hello; echo $?` → `7`。
  修复与 release 同提交 `35134d10c`（tag `v1.7.13`，Release 已发）。
- 独立复现：真实下载路径跑 `install.sh`（CT_PREFIX 隔离）→ 装出 ct v1.7.13，新 Next steps 渲染正确（无 `vv`）、`T//` 消失、hello 冒烟 rc=7 正确（见 `2026-12-15-s7-closeout-rev.md` §1 基线注记）。
- 转 **verified**。
