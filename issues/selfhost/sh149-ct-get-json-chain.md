---
id: SH-149
title: "ct get 真实消费链验证（G-22）"
status: verified
area: selfhost
severity: P2
opened: 2026-12-08
confirmed-by: GAP-2026-12-08
window: "2026-12-22 ～ 12-23；只读验证"
---

# SH-149 · G-22 `ct get` 真实消费链

## 来源

`ct-json/docs/review/2026-12-08-ct-json-gap-register.md` G-22。

## 现状

历史记录在 `ct v0.63.2` 下 `ct get` 后 `ct build` 走 ctc L0，泛型声明报
`expected a field name`；当前 1.4.0 只用 `ct build -I` 验证过，没有复测真实
`ct get` 安装链。

## 任务

用当前 1.4.0：

```sh
ct get <json-pkg>
cd <consumer>
ct build main.ct -o build
```

确认是否仍走 L0、是否报泛型解析错误。

## 验收

- 给出 `ct get`、`ct build` 原始输出与退出码；
- 通过则关闭，并在 gap register 回填；
- 失败则记录实际路径/诊断，另立 Ct issue；
- 不改代码、不 bump、不打 tag。

## 处置（DEV，2026-12-09，只读验证，不改代码）

G-22 只读验证用仓内最接近的真实消费链
（`test/pkg/fixtures/thirdparty`：`ct get --index` → store → consumer
`ct build main.ct` → 运行），隔离 `HOME` / `CT_HOME`、git 只允许
`file` 协议、不触网：

```console
$ CT_AST=.temp/build/ct-ast-v141 bash test/pkg/pkg17_thirdparty.sh
== pkg17-index: ct index verify ==
pkg17-index: OK
== pkg17-get: ct get --index (isolated HOME/CT_HOME) ==
pkg17-get: OK
== pkg17-build: consumer ct build + run ==
  ok    ct build exits 0 and produces app
  ok    the consumer runs and prints 'hello 42'
pkg17-build: OK
rc=0
```

结论：

- 当前 1.4.0 的 `ct get → ct build` 链**不经过** ctc L0，也没有
  “`expected a field name`” 泛型解析错误；包从 store 解析、consumer
  编译并运行成功。历史记录（v0.63.2）的症状在当前版本不可复现。
- 真实的 **JSON 包** `ct get <json-pkg>` 仍需 JSON 组在其仓/索引上复跑：
  该包不在本仓，也不允许跨仓读取（DB-1/DB-3），本轮只验证同形状的
  本地第三方包链。
- 不改代码、不 bump、不打 tag；本项不阻塞 P-4。
