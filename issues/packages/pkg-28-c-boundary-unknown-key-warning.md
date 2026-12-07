---
id: PKG-28
title: "ct get 对合法 c-boundary 键报 unknown key warning"
status: open
window: 1.3.6（2026-12-07 排期；与 LANG-55/56/57 同批，独立可 revert）
owner: DEV（known-key 修复 + selftest）；VERIFY（正负例）
area: packages
severity: P2
opened: 2026-12-07
confirmed-by: USER-2026-12-07
---

# PKG-28 · `c-boundary` 被 PkgMeta 当成未知键

## 复现

```console
$ ct get https://github.com/ct-pkg/concurrency
ctc: warning: '/Users/samxx/.cache/ct-pkg/concurrency/ct.pkg' has unknown key 'c-boundary'
requested  https://github.com/ct-pkg/concurrency
...
1 package(s): 1 installed, 0 reused
```

包安装成功，只是 warning。

## 根因

- `docs/package-guide.md` §2 把 `c-boundary` 列为**合法的可选键**（`strict` / `allow`）；
- `build/ModuleBoundary.h.ct` 的 `c_manifest_boundary()` 会读取 `c-boundary`；
- `pkg/PkgMeta.h.ct` 的 `pkgo_read_manifest()` 有一张“已知键”白名单，包含 `leaks`、`ns-root` 等，但**没有 `c-boundary`**；
- 因此 `ct get` 的包元数据解析阶段把它当未知键，打印 warning，然后继续安装。

## 期望

- `c-boundary` 不再触发 warning；
- 真正未知的键仍 warning；
- `ct get` 的安装结果、锁、store 不变。

## 修法

1. 在 `PkgMeta.h.ct` 的 known-key 判断里加：

```ct
|| (kl == 10 && strncmp(ls, "c-boundary", 10) == 0)
```

2. 补一个包级 selftest：
   - `ct.pkg` 带 `c-boundary = allow` → 无 warning；
   - `ct.pkg` 带 `c-boundary = strict` → 无 warning；
   - 带 `c-boundry` / 其他未知键 → 仍 warning。
3. 不改 `c_manifest_boundary` 的语义，不改包格式。

## 验收

- 复现命令不再出现 `has unknown key 'c-boundary'`；
- 非法键仍 warning；
- `test/pkg` 与 `check-ast` 相关包夹具绿；
- 本卡不自带 bump/tag；随 `1.3.6` patch 发布。

## 范围

P2；纯解析器白名单修复，不涉及包语义。

## 5 处置（DEV，2026-12-07）

**修复提交：`b88c06f67`**

- `PkgMeta.h.ct` 的 known-key 白名单加入
  `kl == 10 && strncmp(ls, "c-boundary", 10) == 0`；
- `test/pkg/run.sh` 的 unknown-key 夹具同时放入 `c-boundary = allow` 与
  `frobnicate = yes`：
  - 不允许出现 `unknown key 'c-boundary'`；
  - 仍必须出现 `unknown key 'frobnicate'`。

### 验证

源码构建的 ct：

```text
$ CT_HOME=<tmp> ct get ../pkg
rc=0
ctc: warning: ... has unknown key 'frobnicate'
```

`c-boundary` 不再告警，非法键仍告警。

注：`test/pkg/run.sh` 使用冻结 seed 构建 ct；该修复要等 v1.3.6 发版重建 seed 后
才会进入完整 pkg 回归。当前源码构建已验证。

状态仍为 `open`，待 REV 复核；未 bump、未打 tag。
