# `ct` 威胁模型与已接受残余

> 适用版本：v1.2.6

| 项 | 值 |
| --- | --- |
| 对象 | 安装器、`ct`/`ctc` 编译器、生成的 C、内置层与分发产物 |
| 关联 | [SEC-27](../../issues/security/sec27-security-residuals.md)、[SEC-14](../../issues/security/sec-14-installer-symlink.md)、[SEC-22](../../issues/security/sec-22-codegen-robustness.md)、[SEC-24](../../issues/security/sec-24-install-ci-hardening.md) |
| 状态 | 已接受残余与已修项的当前口径；SEC-27 的逐项结论以本文 §2 为准 |
| 决策 | 用户 2026-12-01 按 FR-11 方案 A 拍板：TOCTOU/`$top` 修复，其余残余逐项接受/关闭 |

## 1 范围、信任边界与假设

**资产**：发布归档与签名、源码树、`bootstrap/ct-ast` 种子、用户的 `.ct` 工程、
安装前缀（`--prefix` 及其父目录 `$top`）、生成的 C 与归档。

**信任边界**（按数据流向）：

1. **发布 → 安装器**：归档 sha256 + OpenSSH 签名验证（`install.sh` §1）。失败即拒绝安装。
2. **源码树 → 种子构建**：`install.sh` 直接用 `$CC` 编译 `bootstrap/ct-ast/*.c`；
   编译器与源码树被视为可信输入。
3. **编译器 → 外部工具**：`ct build` 通过 `system()` 调 `cc`（逐单元 `-c`，最后链接）
   与 `ar`（归档）。工具从 `PATH`/`CC`/`AR` 解析；工具链被视为可信。
4. **安装器 → 文件系统**：`--prefix` 与 `$top` 由调用者指定；安装器在破坏性步骤前
   解析 `$top` 物理路径、拒绝预置链接，并 `cd -P` 固定各层目录。
5. **用户工程 → 编译器**：`.ct` 输入不可信；编译器必须拒绝越界/注入输入，
   不把源码文本拼进 shell（`ct_cmd_token` 逐参数引用）。

**假设**（不满足时本模型不适用）：

- 单用户、用户级安装；安装前缀由当前用户控制。
- `cc`、`ar`、`tar`、`curl`/`wget`、`ssh-keygen`、`sha256sum`/`shasum` 来自可信工具链。
- `PATH` 由调用者控制；安装器/编译器不为提权服务，不跨用户边界执行。
- 以 root 安装到共享前缀是显式选择，必须由管理员按 §2 第 8 项的附加条件执行。

## 2 已接受残余与已修项（SEC-27 的 8 项）

状态词只用 `fixed`（已修并有回归）、`accepted`（接受残余，附条件）、
`closed`（当前实现不存在该面）。"决策人"指该结论的风险签收人。

| # | 残余项 | 状态 | 证据 | 残余/条件 | 决策人 |
| --- | --- | --- | --- | --- | --- |
| 1 | 安装器 TOCTOU（检查到 `rm`/写入之间） | accepted | `install.sh:275-320` 的 `cd -P` 逐层固定；`selfhost/check-install.sh` G1–G10 | POSIX shell 无 `O_NOFOLLOW`，`test -L` 到 `cd` 之间不可原子化；目录刷新同样不可原子化。接受窗口，不声称消除 | 用户（FR-11 A）；REV 签收 |
| 2 | `$top` 链接（父目录为 symlink） | fixed | `install.sh:240-247` 解析一次 `pwd -P`；G10 造 symlink `$top` 断言 `rc=0` 且落在真实目录 | 解析后替换链接不再重定向写入；已修 | DEV；REV |
| 3 | 跨进程/预编译库同名 common symbol | accepted | [SEC-22](../../issues/security/sec-22-codegen-robustness.md) §残余（程序级表只覆盖同一次 `ct build`）；`test/ast/p_sec22.sh`、`test/ast/p_sec19a.sh` | 不改 mangle/ABI 就看不到跨进程同名；未初始化全局可能被链接器静默合并。只保证同一 `ct build` 内报错 | 用户（FR-11 A）；REV |
| 4 | `PATH` 继承 | accepted | `install.sh:103-158,186-206`；`Module.h.ct:4602,4649,4678`（`system()`） | 安装器与 `ct build` 都按调用者的 `PATH` 解析 `cc`/`ar`/`tar`/`curl` 等；能改 `PATH` 的攻击者已在同一用户边界内。条件：CI/提权安装用干净 `PATH` 或显式绝对路径 `CC`/`AR` | 用户（FR-11 A）；REV |
| 5 | post-link 注入 | accepted | `install.sh:300-348`（临时名 + `mv -f`、拒绝预置链接）；`Module.h.ct:5196-5211`（`ar` 只收本次产出的显式对象名） | 两种解释都接受：①安装后对 `$prefix/ct`/`$payload/ct` 的替换——安装树在用户可写目录，能写它就已拥有该用户；②输出目录在编译与归档之间被替换——要求 `-o` 目录属于攻击者，属同一边界。无条件拒绝 "输出目录内容不可信" 的场景需只读输出或签名产物，当前不做 | 用户（FR-11 A）；REV |
| 6 | `build.sh` 回退（`ar` 确定性回退） | accepted | `Module.h.ct:4610-4687`：`ar rcsD` 失败后回退 `ZERO_AR_DATE=1 ar rcs` | 回退只影响归档时间戳/可复现性，不改变可见符号；两条命令都调用同一 `PATH` 的 `ar`，安全性并入第 4 项。确定性回归由 `test/pkg` 与 `check-seed` 覆盖 | 用户（FR-11 A）；REV |
| 7 | `ld -r` 前缀 | closed | 全仓 `selfhost/ct-ast/**` 无 `ld` 调用：`grep -rn '"ld\|ld -r'` 只命中 `ldiv_t`/`ldflags`；`ct build` 停在 `.o` + `ar`，链接由用户的 `cc` 完成 | 该残余属于已退役的 L1/L2 本地化导出面（D-002 / battle p39-2），当前实现不存在该面；如将来引入 `ld -r` 需重新立案 | 用户（FR-11 A）；REV |
| 8 | root 安装写穿 | accepted | `install.sh:212-348` 的前缀校验、`$top` 解析、预置链接拒绝、`cd -P` 固定；[SEC-14](../../issues/security/sec-14-installer-symlink.md) 的 S2 定级与根因分析 | 条件：只从可信源码树安装；`/usr/local` 等共享前缀的父目录必须由 root 控制；不把安装器当作提权工具；TOCTOU 残余同第 1 项 | 用户（FR-11 A）；REV |

### 2.1 逐项说明

- **第 1 项（TOCTOU）**：安装器把所有链接检查放在第一个 `rm -rf` 之前，并用
  `cd -P` 进入每一层后再写相对路径；进程持有目录本身，上层换成链接不能重定向
  已进入的目录。仍有两段不可原子化：`test -L` 到 `cd` 之间、目录刷新；
  接受而不是假装修复。
- **第 3 项（跨进程同名）**：程序级 `name_c_reserved` 表在调 `cc` 之前拦住同一次
  `ct build` 的碰撞；分别独立编译再链接仍由链接器决定，Apple clang 下未初始化
  全局可能作为 common symbol 静默合并，因此**不依赖链接器兜底**，只把边界写清。
- **第 7 项（`ld -r` 前缀）**：`ct build` 生成 `.o` 后只调 `ar`；最终链接是用户的
  `cc` 命令（`CcCommand` 只打印建议行并在 `--emit-c` 之外的默认形态执行）。当前
  没有 `ld -r`，也没有"本地化导出面"的后处理。若未来重新引入，按新面立案。
- **第 8 项（root 写穿）**：root 安装的风险来自"父目录可被低权限用户改写"。
  安装器拒绝预置链接并固定物理路径，但 TOCTOU 残余仍在；因此共享前缀必须由
  root 独占控制，且安装源必须是已验证的发布归档或可信本地树。

## 3 回归与复跑

```sh
bash test/security/run.sh        # 10 个安全探针，硬门禁（check-all gate 14）
bash selfhost/check-install.sh   # 28 项安装器断言，含 G1–G10
```

`check-install.sh` 的 G1–G10 覆盖：8 类预置链接拒绝且 victim 不变、正常安装、
`core` 叶子链接替换、symlink prefix、symlink `$top`、`/tmp` 前缀、单引号 prefix
在首个 `rm -rf` 前失败。`test/security/run.sh` 已由
[`selfhost/check-all.sh`](../../selfhost/check-all.sh) 作为第 14 道硬门禁运行；
套件缺失也失败（fail-closed）。

## 4 不声称覆盖

- 不声称消除 TOCTOU 或提供原子安装；这是 POSIX shell 的边界。
- 不声称防御能改 `PATH`、`CC`、`AR` 或安装前缀的同用户攻击者。
- 不声称验证安装后的二进制/安装树完整性；发布签名只覆盖下载的归档。
- 不声称跨进程/预编译库的 C 名碰撞可被编译期发现。
- 不声称 Windows / 非 POSIX 安装器的等价性质；该面当前不在支持范围。
