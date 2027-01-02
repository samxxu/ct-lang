# PKG-5 · 缓存键是裸包名，不同发布方的同名包互相串用

| 项 | 值 |
| --- | --- |
| 模块 | packages（`ct get` git 缓存） |
| 定性 | **Bug**（静默取到别的发布方的代码） |
| 严重度 | High |
| 锚点 | 工作树 `89b1124b`（`ct v0.53.0` 二进制实测） |
| 文件 | [Pkg.h.ct](../../selfhost/ct-ast/pkg/Pkg.h.ct)（`fetch_git`：`%s/.cache/ct-pkg/<name>`，`git fetch` 沿用已有 origin） |
| 状态 | verified |
| 处置证据 | **已修**（v0.58.1：缓存键带发布方并校验 origin；`test/pkg/run.sh` 133/0） |

## 现象

`ct get <publisher>/<name>` 的发布方段只用来拼首次 clone 的 URL；缓存目录与已有 origin 都按**裸包名**定位。只要同名包已缓存，后续任何发布方的同名 spec 都会复用该缓存，`git clone` 不会发生，也不会校验 origin。

## 最小复现

前置：`~/.cache/ct-pkg/util` 已存在（origin 为发布方 `a` 的仓库）。

```sh
mkdir -p /tmp/p5/proj && cd /tmp/p5/proj
printf 'name = demo\nversion = 0.1.0\n' >ct.pkg
ct get b/util; echo "rc=$?"; cat ct.lock
```

实际输出：

```text
vendored 1 package(s)
rc=0
util 0.1.0 git b4b7b43… sha256:12613dbf…
```

`b` 不是原发布方，却拿到了 `a` 的代码。冷机器上同一 spec 会变成：

```text
$ ct get someorg/somepkg
ctc: git clone of 'https://someorg/somepkg' failed
```

## 期望行为

- 缓存键为 `<publisher>/<name>`，并校验缓存 origin 与 spec 一致；不一致报错，不复用。
- 落盘按 `<publisher>/<name>/<version>/`（[SP-001](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ct-pkg-shared-store-requirements.md)）。

## 交叉引用

- 提案 [§1](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md)、[§12 D1](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-pkg-shared-store.md)
- 需求 SP-001 / SP-014
- [PKG-4](pkg-4-duplicate-package-name-silent-first.md)（依赖图内的同名静默）

## 修复排期

S1（工具最小可用）：缓存路径与 origin 校验一起改；迁移期旧裸名缓存视为不可用并重新 clone。

## 处置（v0.58.1）

- `fetch_git` 的缓存键改为 `<publisher>/<name>`；裸名调用保留旧路径，避免无发布方的旧索引失效。
- 缓存已存在时读取 `remote.origin.url`，与本次 spec/index 的 URL 不一致即报 `different origin`，不复用。
- `pkg_index_lookup` 增补发布方输出，索引命中时把 `<publisher>/<name>` 传给缓存键。
- `get_git` 从限定 spec 中提取发布方；本地目录与旧五字段索引不改变行为。

## 验证

```console
$ bash test/pkg/run.sh
== summary: 133 passed, 0 failed ==
```

新增三条断言：两个发布方同名包各用独立缓存；`b/util` 取到 b 的源码；缓存 origin 与索引不一致时硬错。
