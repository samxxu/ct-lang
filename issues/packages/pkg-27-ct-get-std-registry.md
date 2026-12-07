# PKG-27 · `ct get std` 裸名不再回落到 `CT_REGISTRY`，官方默认源失效

| 项 | 值 |
| --- | --- |
| 模块 | packages（`ct get` 输入解析 / 默认 registry） |
| 定性 | **bug / 契约回归**：已实现的 `CT_REGISTRY` 默认值被上游分支截断 |
| 严重度 | **P1**（标准库引导路径不可用） |
| 锚点 | `a00547302`（`ct v1.3.5`，2026-12-07） |
| 文件 | [PkgInstall.h.ct:490](../../selfhost/ct-ast/pkg/PkgInstall.h.ct#L490)、[PkgMeta.h.ct:821](../../selfhost/ct-ast/pkg/PkgMeta.h.ct#L821) |
| 契约 | [ct-pkg-get-contract.md:172](../../docs/planning/ct-pkg-get-contract.md#L172) |
| 状态 | **verified** |
| 提出 | REVIEW，2026-12-07 |
| owner | DEV |
| next | P1；按 fix 进 `v1.3.6` PATCH；先补红证再改实现 |

## 现象

在普通项目里执行：

```console
$ ct get std
ctc: cannot resolve package 'std'
  this build does not resolve external packages by name;
  name a git URL, a local directory, or a publisher-qualified
  package with an explicit index:
       ct get https://<host>/<publisher>/std
       ct get ./path-to-std
       ct get --index <file> <publisher>/std
```

但官方默认源是明确的：

```text
https://github.com/ct-pkg
https://github.com/ct-pkg/std
```

`ct-pkg/std` 远端存在，tag 包含 `v0.24.0`、`v0.25.0`（2026-12-07 `git ls-remote` 实测）。

## 事实

1. **默认 registry 已经实现**：

   [PkgMeta.h.ct:821](../../selfhost/ct-ast/pkg/PkgMeta.h.ct#L821)：

   ```c
   reg = getenv("CT_REGISTRY");
   if (!reg || !reg[0]) reg = "https://github.com/ct-pkg";
   ...
   return pkg_text_printf(self, url, ucap, "%s/%s", reg, spec);
   ```

   `pkgo_git_url` 对裸名已经按 `CT_REGISTRY` 拼 URL，且支持环境变量镜像。

2. **上游分支把裸名提前判死**：

   [PkgInstall.h.ct:490](../../selfhost/ct-ast/pkg/PkgInstall.h.ct#L490)：

   ```c
   if (strchr(path, '/') == NULL && strstr(path, "://") == NULL) {
       /* No built-in official pins: a bare name has no resolver. */
       fprintf(stderr, "ctc: cannot resolve package '%s'\n", path);
       return -1;
   }
   ```

   于是 `pkgo_get_git`（[PkgInstall.h.ct:443](../../selfhost/ct-ast/pkg/PkgInstall.h.ct#L443)）
   和 `pkgo_git_url` 的默认值永远走不到裸名。

3. **契约与实现不一致**：

   [ct-pkg-get-contract.md:172](../../docs/planning/ct-pkg-get-contract.md#L172) 仍写：

   ```text
   索引：--index <file> > CT_INDEX > 已存在的 $CT_HOME/index/index；裸名可回落 CT_REGISTRY
   ```

   但 [package-guide.md:144](../../docs/package-guide.md#L144) 与
   [ct-pkg.md:43](../../docs/ct-pkg.md#L43) 又写“没有内置官方 pin 表、裸名硬错”；
   [test/ast/p77_bare.sh:86](../../test/ast/p77_bare.sh#L86) 还把硬错钉成预期；
   [install.sh:360](../../install.sh#L360) 则要求用户手写 URL。

## 根因

`pkgo_get_spec` 在调用已有 registry URL 构造器之前，对“无 `/`、无 `://`”的路径直接返回错误。  
这不是缺少功能，而是**新加的“无裸名解析”限制把已有的 `CT_REGISTRY` 路径覆盖掉了**。

## 期望行为

| # | 输入 | 期望 |
| --- | --- | --- |
| A1 | `ct get std` | 解析到 `$CT_REGISTRY/std`，默认 `https://github.com/ct-pkg/std` |
| A2 | `CT_REGISTRY=https://mirror.example/ct-pkg ct get std` | 解析到镜像 `<mirror>/std` |
| A3 | `ct get std@0.25.0` | 在默认/镜像 registry 中选 `v0.25.0`，锁写 commit + digest |
| A4 | `ct get ct/std` | 保持现有显式索引要求；不因 A1 自动猜测 publisher |
| A5 | `ct get <git-url>` / `ct get ./path` | 保持现有行为 |
| A6 | 默认路径无网络/镜像不可达 | 失败发生在写 `ct.lock` 之前，旧锁不变；错误可诊断 |

默认官方源只对**裸名**生效；`publisher/name`、URL、本地目录的解析优先级不变。

## 建议实现范围

1. `PkgInstall.pkgo_get_spec`：删除裸名硬错分支，裸名直接走
   `pkgo_get_git(self, path, range, depth)`；由 `pkgo_git_url` 读 `CT_REGISTRY`。
2. `pkgo_get_git`：裸名时 publisher 默认 `ct`，保证锁/ store 写
   `ct/std/<version>`，而不是空 publisher。
3. 保留 `CT_REGISTRY` 默认值 `https://github.com/ct-pkg`；支持镜像覆盖；不要在代码里
   写死完整 `std` URL。
4. 更新文档：`package-guide`、`ct-pkg`、`tutorial`、`ct-pkg-index`、`std-catalog`、
   `install.sh` 的引导命令统一为 `ct get std`。
5. 重写 `test/ast/p77_bare.sh`：裸名应解析，不是硬错；增加 `CT_REGISTRY` 镜像夹具。
6. 按 fix 规则更新版本（`1.3.6`），并跑 seed/包管理测试。

## 验收

在离线 fixture 中：

```sh
# fixture 根目录下放一个 std 仓，name=std publisher=ct，tag v0.20.0
CT_HOME=/tmp/p27/home CT_REGISTRY=file:///tmp/p27/registry \
  ct get std
```

断言：

- 退出码 0；
- `$CT_HOME/pkg/ct/std/0.20.0/` 存在；
- `ct.lock` 行为 `ct/std 0.20.0 git ...`；
- 换用另一个 `CT_REGISTRY` 时 source 改变、锁/摘要仍按实际来源固定；
- `ct get ct/std` 无索引仍然硬错；
- `ct get --index <file> acme/std` 不受影响；
- 网络不可达时 `ct get std` 在写 lock 前失败，旧 lock 逐字节不变。

## 风险与边界

- 恢复裸名默认源会重新引入“隐式联网 + 官方默认源”，这是产品契约；`ct.lock` 必须固定
  commit + digest，`CT_REGISTRY` 仅供镜像/测试，不改变锁的校验强度。
- 不把 `CT_REGISTRY` 扩展成任意包名解析器；只恢复裸名 → registry 的既有语义。
- 这次只落 issue；不改 `selfhost/**`、不生成 seed、不 bump 版本。

## 处置

- 2026-12-07：REVIEW 立案，P1，owner DEV；建议进 `v1.3.6`。
- 修复提交必须包含红证（T-7）：先在无裸名解析的基线上跑失败夹具，再改实现。

### DEV 处置（2026-12-07）

主张已修复：`ct get std` 现在解析到 `$CT_REGISTRY/std`（默认
`https://github.com/ct-pkg/std`），不再被裸名硬错截断。

- 红：`a9d834962`（`test(pkg): PKG-27 红`），baseline `c5c6bd5a2`。
  `CT_AST=<baseline-ct-ast> bash test/pkg/pkg27_registry.sh` 退出码 1，10 项失败；
  `sh test/ast/p77_bare.sh <baseline-ct-ast>` 退出码 1（5 项失败）。
  失败诊断为 `ctc: cannot resolve package 'std' ... does not resolve external packages by name`。
- 绿：`3878c1672`（`fix(pkg): PKG-27 裸名回落到 CT_REGISTRY`）。
  - `bash test/pkg/run.sh`：167 passed, 0 failed；
  - `CT_AST=<head> bash test/pkg/pkg27_registry.sh`：13/13，0 failed（registry / mirror /
    默认 URL stub / 不可达 registry 旧 lock 逐字节不变 / ct/std 仍需索引 / URL / 本地目录）；
  - `sh test/ast/p77_bare.sh <head>`：10/10；`sh test/ast/p77_external.sh <head>`：OK；
  - `bash selfhost/check-seed.sh`：OK（两轮自举逐字节 + hand-edit 负例）；
  - `bash selfhost/check-ast.sh`：1854 passed, 0 failed, 7 skipped；
  - `bash selfhost/check-semantics.sh`：OK（24 assertions）；
  - `bash selfhost/check-warnings.sh`：746 ok, 0 failed；
  - `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <head>`：33/33；
  - `bash test/security/run.sh`：10 PASS, 0 EXPECTED-FAIL；
  - `bash selfhost/check-sanitizers.sh`：OK（711 checks，无 sanitizer report）；
  - `python3 test/docs/check-docs.py`：OK；`bash test/run.sh`：4 passed, 0 failed。
- 实现：`pkgo_get_spec` 删除裸名硬错分支，裸名走 `pkgo_get_git`；`pkgo_get_git`
  对裸名把 publisher 钉成 `ct`；`bootstrap/` 由 `selfhost/gen-seed.sh` 重生成。
- 版本：仍为 1.3.5（按本轮指示不改版本 / 不打 tag）；该 fix 计入 `v1.3.6` 第一项。
- 边界：按“不得改契约面”的指示，本提交未改
  `docs/planning/ct-pkg-get-contract.md`；`docs/package-guide.md` 与 `docs/ct-pkg.md`
  仍写“裸名硬错”，与恢复后的实现不一致，列入契约面统一修订的后续项。
- `status` 保持 `open`，等待 REV 复核。
