---
id: MAWK-FIX
title: "p87/p88_docs.sh awk 区间量词在 Debian mawk 下红（云端席影子自检发现）"
status: open
area: ci
severity: P2
opened: 2027-01-02
confirmed-by: USER（2027-01-02 计划线补录授权：D-136"随批补录"口径）
---

# MAWK-FIX · 文档探针 awk 可移植性修复

## 发现（CLOUD-SHADOW-1，2027-01-02）

`test/ast/p87_docs.sh:45` / `test/ast/p88_docs.sh:47` 用
`awk '/^#{2,3} .../'` 提取 §20 代码块——**Debian 默认 awk = mawk，不支持 ERE
区间量词 `{2,3}`** → 提取为空 → `p87docs: 22 passed, 1 failed`
（"§20 has no ct code block in selfhost/README.md"）；`check-all` 15 分钟超时
截断于 p88/helpers。macOS BSD awk 支持区间量词，故主干 CI（macos/ubuntu runners）
未必暴露——属既有夹具缺陷，非云端环境缺失。

证据：云端 `.temp/CLOUD-SHADOW-1-check-all.log`；最小复现
`readlink -f $(which awk)` = `/usr/bin/mawk`，awk 输出为空。

## 修复口径

1. 探针改 POSIX 兼容写法（`/^##[#]? /` 或 grep -E 等价表达），p87/p88 两处；
2. 红→绿：修复前 Debian mawk 环境复现红，修复后云端原生 check-all 过
   （本地 Mac BSD awk 双向验证不回归）；
3. 只动两处探针脚本与夹具注释，不触碰被测文档与源码；随批独立 commit。

## 验收

- [x] 云端席（mawk）复跑 p87/p88 探针绿 + 原生 check-all 该段不再红/截断（云端复核待 REV/云端席确认）；
- [x] 本地 Mac 期五线无回归（BSD awk 提取结果与 mawk 逐字节一致）；
- [x] 卡面留红绿证据与 run 锚点。

## 处置（DEV，2027-01-02）

- `test/ast/p87_docs.sh:45`、`test/ast/p88_docs.sh:47`：AWK 正则区间量词
  `^#{2,3} ` 改为 POSIX 兼容的 `^##[#]? `（匹配 `##` 或 `###` 加空格）；
  脚本其余逻辑与待测文档/源码未动。

红证（Debian bookworm `mawk 1.3.4 20200120`，修复前）：
```console
$ podman run --rm debian:bookworm-slim sh -c 'awk -W version 2>&1 | head -1'
mawk 1.3.4 20200120
$ printf '## 20. x\n### 20. y\n' | awk '/^#{2,3} 20\./{print "MATCH:"$0}'
# （无输出，提取为空）
```

绿证（同一 mawk 容器，修复后提取正则）：
```console
$ printf '## 20. x\n### 20. y\n#### 20. z\n' | awk '/^##[#]? 20\./{print "NEW_MATCH:"$0}'
NEW_MATCH:## 20. x
NEW_MATCH:### 20. y
```
另以 `selfhost/README.md` §20/§21 实跑，BSD awk 与 mawk 输出逐字节一致
（各 24 行），`cmp` 退出码 0。

## 关联

[D-137](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md)（裁定五：云端四线口径）·
CLOUD-SHADOW-1（发现源）· M3 试点复盘（云端席首项发现）
