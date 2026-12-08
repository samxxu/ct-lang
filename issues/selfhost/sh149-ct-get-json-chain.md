---
id: SH-149
title: "ct get 真实消费链验证（G-22）"
status: open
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
