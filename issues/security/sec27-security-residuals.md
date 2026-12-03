# SEC-27 · 全项目评审：安全残余 8 项的收口与排期

| 项 | 值 |
| --- | --- |
| 模块 | security（残余风险跟踪；不重复已修项） |
| 定性 | 已接受残余 / 加固缺口 |
| 严重度 | Medium（P2；单项按原卡定级） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-11；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.1**（SEC-27 整体收口） |
| 负责人 | SEC（残余复核）；DEV（TOCTOU/`$top`）；REV（风险签收） |
| 依据 | 8 项残余分散在 SEC-14/22/24 等卡：安装器 TOCTOU、`$top` 链接、跨进程同名 common symbol、`PATH` 继承、post-link 注入、`build.sh` 回退、`ld -r` 前缀、root 安装写穿 |
| 关联 | [SEC-14](sec-14-installer-symlink.md)、[SEC-22](sec-22-codegen-robustness.md)、[SEC-24](sec-24-install-ci-hardening.md) |

## 1 范围

1. **安装器 TOCTOU / `$top` 链接**：检查到 `rm` 之间的窗口、`$top` symlink 豁免；作为 bug 修复随 `v1.2.1` 收口。
2. **跨进程同名 common symbol**：SEC-22 已限同一次 `ct build`；跨进程不保证，记录为已知边界。
3. **环境与链接残余**：`PATH` 继承、post-link 注入、`build.sh` 回退、`ld -r` 前缀、root 安装写穿；逐项给出“修/接受/关闭”结论。
4. 不重复已 `verified` 的 SEC-01…26 修复；只跟踪残余。

## 2 处置

- 先做残余清单表：项、原卡、当前缓解、残余、建议（修/接受/关闭）、决策人。
- 按 A 拍板，SEC-27 整体随 `v1.2.1` 收口：安装器 TOCTOU / `$top` 修复，其余残余在同卡逐项给出接受/关闭结论，不另留后续版本尾巴；未给出结论的项不得标 verified。
- 若某项被新修复覆盖，在原 SEC 卡追加回归证据，不在本卡重复实现。

## 3 验收

- 8 项每项都有明确状态（fixed/accepted/closed）与证据链接。
- 接受项写入威胁模型/安装器文档；修复项有 PoC 与回归测试。
- `check-all.sh` 安全硬门禁（TEST-28）通过。

## 4 依赖与风险

- 依赖 TEST-28 的安全硬门禁；否则残余项无法被持续验证。
- TOCTOU 在 POSIX shell 内无法完全消除，需明确“接受”而非假装修复。

## 5 实施（v1.2.1 热修，2026-12-02）

### 5.1 `$top` 链接判定（不误杀合法前缀）

`$top = dirname(prefix)` 是用户指定 prefix 的父目录。**不能简单加 `test -L "$top"`**：macOS 的 `/tmp` 本身就是指向 `/private/tmp` 的符号链接，用户也可能有意把 `--prefix` 指到符号链接目录下；直接拒绝会把这两类合法前缀误杀。

采用的判定：**解析一次、按物理路径写入，而不是拒绝链接**。

- `top_phys=$(cd -P "$top" && pwd -P)`：`$top` 是链接时得到其真实目录并继续；`$top` 是文件、悬空链接或不可进入时 `cd` 失败，安装器在破坏性步骤前退出。
- 之后所有派生路径（`share`、`payload`）与写入都基于 `top_phys`；链接在解析之后被替换也不会再把写入重定向到别处。
- 回归：`selfhost/check-install.sh` G10 造一个 `$top` 为链接的前缀，断言安装 `rc=0` 且 `ct` 落在链接的真实目录。G7（prefix 目录为链接）与 G8（`/tmp` 前缀）继续保留。

### 5.2 检查到 `rm` 的 TOCTOU

POSIX shell 没有 `O_NOFOLLOW`，路径检查无法与后续写入做成原子操作。本次把窗口压到最小并明确剩余部分：

- 每个中间分量在 `cd` 前重新 `test -L`，随后 `cd` 进入该目录；`cd` 后进程持有目录本身，攻击者在上层路径换上链接不能再把相对的 `rm`/`mkdir`/`cp` 重定向。
- `share/ct/lib/core` 的 `core` 是叶子：`rm -rf core` 删除链接本身而不跟随；`payload/ct` 与 `prefix/ct` 继续用同目录临时名 + `mv -f` 原子替换。
- **仍接受**：`cd` 之前 `test -L` 到 `cd` 之间、以及目录刷新在 POSIX 下无法原子完成；这两段属已记录残余，不声称消除。

### 5.3 验收

`bash selfhost/check-install.sh` 全绿（含 G1–G10）：8 类预置链接均 `rc≠0` 且 victim 不变；正常安装、`core` 叶子链接替换、symlink prefix、symlink `$top`、`/tmp` 前缀均 `rc=0`；单引号 prefix 在任何 `rm -rf` 前失败。

## 6 REV 复核（2026-12-04，基线 `d4e7b5990` / v1.2.6）：保持 open

> 完整报告：[2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §3。
> 本次只追加复核证据，不改 §1–§5 的范围与判据，不改代码/版本/tag。

### 6.1 已复核通过

```console
$ bash test/security/run.sh | tail -2
security probes: 10 PASS, 0 EXPECTED-FAIL
security probes: OK                                            # exit 0

$ bash selfhost/check-install.sh | tail -2
check-install: OK (seed-built ct, clean copy, version 1.2.6)    # exit 0；28 个 ok、0 FAIL
```

- `test/security/run.sh` 已由 `selfhost/check-all.sh:135-145` 的第 14 道 `run_gate` 硬跑，
  套件缺失也失败（fail-closed）；本次 10 PASS。
- 安装器 28 项断言覆盖 §5.1/§5.2：8 类预置链接（`$top/share`、`share/ct`、`share/ct/lib`、
  `libexec`、`payload`、`payload/ct`、`prefix/ct`、`prefix/ctc`）均拒绝且 victim 不变；
  正常安装、core 叶子链接、symlink prefix、symlink `$top`（G10）、`/tmp` 前缀均 `rc=0`；
  单引号 prefix 在首个 `rm -rf` 前失败。

### 6.2 未过：8 项残余缺逐项结论

§3 验收要求「8 项每项都有明确状态（fixed/accepted/closed）与证据链接」，§1 的 8 项只有前两项
在本卡落了结论：

| # | 残余项 | 本卡现状 | 判据 |
| --- | --- | --- | --- |
| 1 | 安装器 TOCTOU | §5.2 记「窗口压到最小；`cd` 前 `test -L` 到 `cd` 之间、目录刷新两段接受」 | 有结论 |
| 2 | `$top` 链接 | §5.1 记「解析一次、按物理路径写入」 | 有结论 |
| 3 | 跨进程同名 common symbol | §1 第 2 条只写「已知边界」；SEC-22 第 122 行有边界说明，但本卡无 `accepted` 行与证据链接 | 缺结论行 |
| 4 | `PATH` 继承 | 仅 §1 列举 | 缺 |
| 5 | post-link 注入 | 仅 §1 列举 | 缺 |
| 6 | `build.sh` 回退 | 仅 §1 列举 | 缺 |
| 7 | `ld -r` 前缀 | 仅 §1 列举（D-002 讲的是本地化导出面，不是该残余） | 缺 |
| 8 | root 安装写穿 | SEC-14 评估有 S2/S1 定级，本卡未写接受结论 | 缺结论行 |

§3 还要求「接受项写入威胁模型/安装器文档」：`docs/` 没有威胁模型文件，安装器文档
（`docs/dist.md` 等）也没有「已接受残余」节。

### 6.3 补证要求（给 DEV/SEC）

1. 在本卡补一张 8 行表：`fixed|accepted|closed` + 证据链接（测试名或 `file:line`）+ 决策人；
2. 跨进程 common symbol 若维持边界，引用 SEC-22 的边界段并写 `accepted`；
3. 接受项落到一份威胁模型或安装器文档的「已接受残余」节，并在本卡链接；
4. 完成后由 REV 按本表逐项复跑 `test/security/run.sh` 与 `check-install.sh` 再转 `verified`。

## 7 DEV 处置（2026-12-04，基线 `bc9b62c69` / v1.2.6）：8 项逐条结论

> 本节是 DEV 的处置与证据，不改 front-matter `status`（维持 `open`，等 REV 独立复核）。
> 不改代码、版本、tag；未 push。8 项的统一威胁模型与信任边界写在
> [`docs/security/threat-model.md`](../../docs/security/threat-model.md)；
> 安装器相关的接受项同时登记在 [`docs/dist.md`](../../docs/dist.md) §6。

### 7.1 逐项表

| # | 残余项 | 状态 | 证据 | 残余/条件 | 决策人 |
| --- | --- | --- | --- | --- | --- |
| 1 | 安装器 TOCTOU | accepted | `install.sh:279-320`（`cd -P` 逐层固定）；`selfhost/check-install.sh` G1–G10 | POSIX shell 无 `O_NOFOLLOW`；`test -L` 到 `cd`、目录刷新两段不可原子化，接受窗口 | 用户（FR-11 A）；REV |
| 2 | `$top` 链接 | fixed | `install.sh:244-247` 解析一次 `pwd -P`；G10 造 symlink `$top` 断言 `rc=0` 且落在真实目录 | 已修；解析后换链接不再重定向 | DEV；REV |
| 3 | 跨进程/预编译库同名 common symbol | accepted | [SEC-22](sec-22-codegen-robustness.md) §残余（程序级表只覆盖同一次 `ct build`）；`test/ast/p_sec22.sh`、`test/ast/p_sec19a.sh` | 不改 mangle/ABI 即不可见；未初始化全局可能被静默合并，不依赖链接器兜底 | 用户（FR-11 A）；REV |
| 4 | `PATH` 继承 | accepted | `install.sh:103-158,186-206`；`selfhost/ct-ast/frontend/module/Module.h.ct:4602,4649,4678` | 安装器/`ct build` 按调用者 `PATH` 解析 `cc`/`ar`/`tar`/`curl`；能改 `PATH` 者已在同一用户边界。CI/提权安装用干净 `PATH` 或绝对 `CC`/`AR` | 用户（FR-11 A）；REV |
| 5 | post-link 注入 | accepted | `install.sh:300-348`（临时名 + `mv -f`、拒绝预置链接）；`Module.h.ct:5196-5211`（`ar` 只收本次显式对象名） | 安装后替换启动器 / 编译与归档之间替换输出目录，都以“攻击者可写该目录”为前提，属同一用户边界 | 用户（FR-11 A）；REV |
| 6 | `build.sh` 回退 | accepted | `Module.h.ct:4611-4687`：`ar rcsD` 失败回退 `ZERO_AR_DATE=1 ar rcs` | 只影响归档时间戳/可复现性，不改变可见符号；安全性并入第 4 项 | 用户（FR-11 A）；REV |
| 7 | `ld -r` 前缀 | closed | `selfhost/ct-ast/**` 无 `ld` 调用（`grep -rn '"ld\|ld -r'` 只命中 `ldiv_t`/`ldflags`）；`ct build` 停在 `.o` + `ar`，链接由用户的 `cc` 执行 | 该残余属已退役 L1/L2 本地化导出面（D-002 / battle p39-2）；当前实现不存在该面，将来引入需重新立案 | 用户（FR-11 A）；REV |
| 8 | root 安装写穿 | accepted | `install.sh:212-348` 前缀校验、`$top` 解析、预置链接拒绝、`cd -P` 固定；[SEC-14](sec-14-installer-symlink.md) S2 定级 | 只从可信源码树安装；共享前缀父目录必须 root 独占；安装器不是提权工具；TOCTOU 同第 1 项 | 用户（FR-11 A）；REV |

### 7.2 说明

- 状态词只用卡片 §3 允许的 `fixed` / `accepted` / `closed`；`fixed` 只出现在本节
  处置段，不写入 front-matter `status`。
- 第 7 项按“当前实现不存在该面”记为 `closed`，不是“修好了”：证据是编译器不调用
  `ld`，`-r` 只出现在历史 battle 证据里；若未来重新引入 `ld -r`，按新面立案。
- 第 5、6 项的标签在原卡只列名字，本节按当前代码把“post-link”解释为安装后启动器/
  载荷替换、把“build.sh 回退”解释为 `ar` 确定性回退，并把解释写进威胁模型；不把
  未观测到的攻击面写成已修复。
- 第 1 项 TOCTOU 仍是接受项，不声称消除；第 8 项 root 写穿的风险条件写在 §2 表。

### 7.3 验收对照

| 卡片 §3 判据 | 结果 |
| --- | --- |
| 8 项每项有明确状态与证据链接 | §7.1 表；逐项含 `file:line` 或测试名 |
| 接受项写入威胁模型/安装器文档 | [`docs/security/threat-model.md`](../../docs/security/threat-model.md) §2；[`docs/dist.md`](../../docs/dist.md) §6 |
| 修复项有 PoC 与回归 | `$top` 由 `check-install.sh` G10；TOCTOU 由 G1–G10 覆盖 |
| `check-all.sh` 安全硬门禁通过 | `test/security/run.sh` 为 gate 14（10 PASS） |

复跑：

```sh
bash test/security/run.sh        # 10 PASS, 0 EXPECTED-FAIL
bash selfhost/check-install.sh   # 28 ok, 0 FAIL
```

## 8 收口（VERIFIED，2026-12-04）

> REV 独立复核通过，front-matter 转 `verified`。版本仍 `1.2.6`；未改代码、未 bump、
> 未 tag。

### 8.1 复核依据

- 完整报告：[2026-12-04-fullrev-leftovers-rev.md](../../docs/reviews/2026-12-04-fullrev-leftovers-rev.md)
  §6「SEC-27：8 项安全残余」：逐项核对 §7.1 的 8 行结论、证据链接与威胁模型，
  结论为**通过、可转 `verified`**。
- 威胁模型：[`docs/security/threat-model.md`](../../docs/security/threat-model.md)（信任边界 5 条、
  假设 4 条、§2 的 8 行表与逐项说明、§4「不声称覆盖」5 条）。
- 安装器残余登记：[`docs/dist.md`](../../docs/dist.md) §6。
- 结论分布（§7.1）：`fixed` 1 项（`$top` 链接）、`closed` 1 项（`ld -r` 前缀，当前实现不存在该面）、
  `accepted` 6 项（TOCTOU、跨进程 common symbol、`PATH` 继承、post-link 注入、
  `build.sh` 回退、root 安装写穿）。

### 8.2 复核证据（REV 复跑）

```console
$ bash test/security/run.sh | tail -2
security probes: 10 PASS, 0 EXPECTED-FAIL
security probes: OK

$ bash selfhost/check-install.sh | tail -1
check-install: OK (seed-built ct, clean copy, version 1.2.6)   # 28 ok, 0 FAIL
```

- `test/security/run.sh` 是 `selfhost/check-all.sh` 的第 14 道硬门禁（fail-closed），
  不是 `|| true`。
- 8 项均有 `fixed` / `accepted` / `closed` 结论与证据链接；`fixed` 只在 §7.1 处置段，
  未写入 `status`。
- 未见「把未观测面写成已修复」：第 3–8 项是接受/关闭结论，不是新 PoC；TOCTOU 与
  root 写穿的残余条件已在威胁模型与 §7.1 写明。

### 8.3 边界（verified 的含义）

`verified` 表示「8 项均有结论、证据与威胁模型登记，且 REV 复核通过」，**不表示残余风险已消除**：

- 安装器 TOCTOU 的 `test -L`→`cd` 与目录刷新两段在 POSIX shell 内不可原子化，
  仍是 `accepted`（§7.1 第 1 项）。
- root 安装写穿仍是 `accepted`：安装器只从可信源码树安装，共享前缀父目录须 root 独占，
  安装器不是提权工具（§7.1 第 8 项）。
- 跨进程 common symbol 仍是 `accepted` 边界，不依赖链接器兜底（§7.1 第 3 项）。
