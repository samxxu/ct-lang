# TEST-30 · 生成 C 质量门禁 G1–G4 + baseline + golden 快照

| 项 | 值 |
| --- | --- |
| 模块 | testing（生成 C 质量回归） |
| 定性 | 门禁/基线/回归，不是语言特性 |
| 严重度 | **High（P1；没有门禁则 SH-130/131/132 无法防回退）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) §6；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) §3 |
| 状态 | **verified** |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：GCC 基线与跨机 Linux 行；**v1.2.4/v1.2.6 已交付 clang 侧** |
| 负责人 | TEST（脚本）；DEV（emit 配合）；VERIFY（baseline）；REV（阈值签收） |
| 依据 | 默认 build 57 个全局 `T`；单文件 1,381 行/`main` 1,371；重复 include/原型；`__ct_sret` 18 处；仓库无 `.clang-format` |
| 关联 | [SH-130](../selfhost/sh130-single-file-emit-layout.md)、[SH-131](../selfhost/sh131-codegen-portability-symbols.md)、[SH-132](../selfhost/sh132-emitter-cleanup.md)、[TEST-28](test28-full-review-gates-conformance-goldens.md) |

## 1 范围

1. **脚本**：新增 `selfhost/check-codegen-quality.sh`，输入 15 个语料，输出 G1–G4 计数与失败明细。
2. **G1 警告（2026-12-02 所有者拍板 A）**：
   - **T1 硬清零**：`-std=c11 -Wall -Wextra -Wpedantic` 在全部语料上必须 **0**，不放 baseline、不允许新增；
   - **T2 扩展集 ratchet**：`-Wshadow -Wconversion -Wsign-conversion -Wcast-qual -Wwrite-strings -Wstrict-prototypes -Wunreachable-code` 逐类记录基线（含 c11 下 `_Atomic` 的 20 条），只许降、不许升。
3. **基线记录方式**：`test/codegen-baseline.tsv` 每条一行，字段固定为
   `gate | corpus | compiler | compiler_version | std | flag_set | category | count | commit | date`；
   同一语料在 Linux GCC 与 macOS clang 各记一行，不跨编译器比较；计数取同一编译器连续 3 次运行的稳定值。
4. **ratchet 失败判据**：
   - T1 任一语料任一 warning > 0 → 直接失败；
   - T2 任一 `(corpus, compiler, category)` 计数 > 基线 → 失败；
   - 新增语料/新编译器没有基线行 → 失败（先补基线，不允许“未知”放行）；
   - 基线文件被修改但没有对应的计数变化说明或 REV 签收 → 失败；
   - 编译器升级导致计数变化，必须在同一提交记录升级前后两行并说明，禁止静默重基线。
3. **G2 符号**：`nm -g --defined-only` 统计 `T`；可执行目标仅 `main`，库目标仅 `pub`；baseline 57 → 逐步下降。
4. **G3 确定性（2026-12-02 所有者拍板 A）**：
   - **同机硬门禁**：同一输入两次 `--emit-c` 到不同目录，按下述规则归一后逐字节一致；
   - **路径归一规则**：把两次的输出目录、仓库根、`CT_CORE_DIR`、`/tmp` 前缀统一替换为 `<OUT>`/`<ROOT>`/`<CORE>`/`<TMP>`；`#line` 用相对路径或同一占位；不得靠忽略行号、时间戳或空格差异“凑绿”；
   - **跨机不阻断**：发布时抽一台不同系统（如 Linux x64）对固定 3 个样例做记录性比对，写入发布记录；差异只记录、不阻断发布，发现系统性差异再另立卡。
5. **G4 结构 lint**：重复 include/原型、`__ct_sret`/`__ct_ret`、列 0 裸块、`$` 标识符、行宽统计（软）。
6. **baseline**：`test/codegen-baseline.tsv` 记录每项当前计数；升级阈值必须在评审报告写明理由。
7. **golden**：固定 3 个样例的生成 C 快照入库，发射器改动需人工看 diff。

## 2 处置

- 先以 `--soft` 模式接入 `check-all.sh`：只报告不失败；G2/G3 在 baseline 建立后转硬。
- **G1 T1 从一开始就是硬门禁**（必须 0）；T2 先建 `test/codegen-baseline.tsv`，再按上表 ratchet。
- **G3 先修绝对路径，再转硬门禁**；跨机比对只在发布时记录，不进 `check-all`。
- 基线更新只能“降”：降基线随修复提交一起改；升基线必须单独提交并由 REV 在评审报告写明理由。
- **不采纳**“前奏 ≤20%”与“行宽 >120 列 ≤0.5%”作为硬阈值；前者由 SH-130 的结构目标替代，后者只做软统计（评估 §4）。
- **不启用** `clang-format --dry-run`：仓库无 `.clang-format`，规则未定稿前不进 CI。
- 可读性 1–5 评分不进门禁；季度 3 样例人工抽样另记。

## 3 验收判据

- `selfhost/check-codegen-quality.sh` 在 15 个语料上可重复运行，输出四类计数与明细。
- `test/codegen-baseline.tsv` 入库，字段齐全；G1/G2/G4 连续两次运行计数一致（无随机红）。
- G1 T1 全语料 0；T2 每条计数 ≤ 基线；触发 §1.4 任一失败判据时 `check-codegen-quality.sh` 非 0。
- G3 同机两次归一后 `cmp` 一致；发布 tag 附一条跨机记录（`test/codegen-cross-os.tsv`：tag、OS、compiler、sample、sha256、diff 摘要、date），缺失只提示、不阻断。
- `check-all.sh` 有明确调用点；soft 阶段不阻塞，转硬后探针失败必须非 0。
- 3 个 golden 快照入库并与 `check-goldens-ast` 的更新流程一致。

## 4 风险与依赖

- 与 [TEST-28](test28-full-review-gates-conformance-goldens.md) 共用 `check-all.sh` 与 golden 机制，需避免双重计数。
- 架构批 `v1.2.5` 要求生成 C 逐字节不变，baseline 不会漂移；`v1.2.6` 的 SH-130/131/132 才开始改变计数。

## 5 执行记录（2026-12-02，v1.2.4）

**脚本**：`selfhost/check-codegen-quality.sh`（`--soft` / `--baseline` / `--update-goldens`），
15 个语料逐一 `--emit-c`，四个门禁共用同一批生成 C。基线：`test/codegen-baseline.tsv`
（92 行 = 表头 + 1 条 G2 + 90 条 G4；v1.2.6 的 SH-131 把 5 条非零 G1-T2 清零后删行，2026-12-04 回填）。golden：`test/goldens/codegen/`
（`greeter.c` 1,381 行、`match_adt.c` 1,369 行、`functor.c` 31 行，版本号归一后比对）。

**语料（15，T1 全零）**：greeter、market、receivers、generic_min、generic_bound、
generic_stack、wordcount、generic_trait、defer、atomic、error_return、slice、match_adt、
functor、trait_default。`40_str_ownership` 与 `46_result_try` 当前各带 1 条 `-Wpedantic`
告警（strict-prototypes / GNU statement expression），属 SH-131 在 v1.2.6 的验收项，
本版不纳入 T1 语料，避免 T1 从第一天起就红；它们仍由 SH-131 卡跟踪，不被本门禁宣称覆盖。

**实测（Apple clang 21.0.0，`CC=cc`）**：

| 门禁 | 结果 |
| --- | --- |
| G1-T1 `-std=c11 -Wall -Wextra -Wpedantic` | **0** warning，15/15 语料 |
| G1-T2 ratchet | 5 条非零基线全部 `<=`：generic_bound discards-qualifiers 3、generic_stack cast-qual 3、wordcount cast-qual 9、defer unreachable-code 1、error_return cast-qual 2（合计 18） |
| G2 `nm -g --defined-only` | greeter 全局 `T` = **56**（基线 56） |
| G3 同机确定性 | 两个目录各发射一次，路径归一后 `cmp` 一致 |
| G4 结构计数（soft） | duplicate-include 44、duplicate-prototype 18、ct-sret 174、col0-block 113、dollar-ident 0、linewidth120 42（15 语料合计） |
| golden | 3/3 与当前发射器一致 |

**接线**：`check-all.sh` 用 `--soft` 调用（不阻塞，卡片 §2）；macOS CI job 额外跑一次
不带 `--soft` 的硬门禁，因此 G1-T1/T2、G3 在 Apple clang 上会真正阻断。基线按编译器
**族**匹配（`clang` / `gcc`），`compiler_version` 只作出处记录，避免 runner 的 clang
小版本变化把硬门禁变红；计数不跨编译器比较。Linux GCC 的基线行尚未采集（本沙箱只有
Apple clang）；首次 Linux 运行会报 `NO-BASELINE`，硬跑按卡片 §1.4 失败，需先补
`compiler=gcc` 行——这是待办，不是“未知放行”。

**未做**：跨机记录 `test/codegen-cross-os.tsv`（发布时抽一台 Linux 记录 sha256 与 diff 摘要；
本沙箱无法运行 Linux 产物），按卡片只在发布记录里提示、不阻断。

## 6 REV 复核（2026-12-04，基线 `d4e7b5990` / v1.2.6）：保持 open

> 完整报告：[2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §7。
> 本次只追加复核证据，不改基线、不改代码/版本/tag。

### 6.1 已通过（Apple clang 21.0.0，连续两次）

```console
$ bash selfhost/check-codegen-quality.sh .temp/audit/ct-ast      # 第 1 次，exit 0
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 56 <= baseline 56
PASS G3 (two directories, byte-identical after path normalisation)
G4: counts recorded (soft in v1.2.4)
PASS golden greeter / match_adt / functor
sh131-portability: 26 passed, 0 failed
check-codegen-quality: OK (15 corpus, clang 21.0.0)

$ bash selfhost/check-codegen-quality.sh .temp/audit/ct-ast      # 第 2 次，exit 0
（G1-T1/T2、G2 56、G3 结果逐行相同）
```

接线：`selfhost/check-all.sh:128-133` 以 `--soft` 调用（不阻塞）；`.github/workflows/ci.yml:139-142`
在 macOS job 不带 `--soft` 硬跑。基线 `test/codegen-baseline.tsv` 入库；goldens
`test/goldens/codegen/{greeter,match_adt,functor}.c` 3/3 一致。

### 6.2 未过项（保持 open）

| 缺口 | 证据 | 影响 |
| --- | --- | --- |
| 无 `compiler=gcc` 基线 | `cut -f3 test/codegen-baseline.tsv \| sort \| uniq -c` → `91 clang`（另 1 行表头）；`grep -c gcc` = 0 | Linux 硬跑按 §1.4 报 `NO-BASELINE` 并失败；GCC 的 G1–G4 尚未被门禁覆盖 |
| 无跨机记录 | `ls test/codegen-cross-os.tsv` → 不存在 | §3「发布 tag 附一条跨机记录」未兑现；卡片说缺失只提示不阻断，但验收项本身未完成 |
| 基线行数与卡片不符 | 卡片 §5 写 97 行（含 5 条 G1-T2），实测 **92** 行 = 表头 + 1 G2 + 90 G4 | v1.2.6 的 SH-131 把 5 条非零警告清零后删了 G1-T2 行；不算错，但卡片数字需回填 |
| 本地主线仍 soft | `check-all.sh:128-130` 带 `--soft` | 「G3/G4 随 v1.2.6 收紧」只在 macOS CI 生效；本地 `check-all` 不会因 G1–G4 阻断 |

### 6.3 收口条件

1. 采集 `compiler=gcc` 的 G1-T2 / G2 / G4 基线行（Linux runner）并入库；
2. 发布记录补 `test/codegen-cross-os.tsv`（tag、OS、compiler、sample、sha256、diff 摘要、date）；
3. 回填卡片 §5 的基线行数（97 → 92 或说明 G1-T2 零行策略）；
4. 由 REV 复核后再转 `verified`。

## 7 DEV 处置（2026-12-04，基线 `bc9b62c69` / v1.2.6）

> 只补记录与数据，不改 G1–G4 判定逻辑、不改阈值、不改版本/tag；未 push。
> 红证是本卡 §6.2 的现状：无 `compiler=gcc` 行、无 `test/codegen-cross-os.tsv`、
> 卡片行数写 97（实测 92）。

### 7.1 已完成

- **卡片行数回填**：`test/codegen-baseline.tsv` 实测 **92** 行 = 表头 + 1 G2 + 90 G4；
  §5 的 97 已改为 92，并说明 SH-131 清零 5 条 G1-T2 后删行（不是漏记）。
- **跨机记录**：新增 [`test/codegen-cross-os.tsv`](../../test/codegen-cross-os.tsv)，
  表头 `tag/os/compiler/compiler_version/sample/sha256/diff/date`，v1.2.6 的
  greeter / match_adt / functor 三行记录 macOS-arm64 归一化 golden 的 sha256，
  `diff` 栏写明“reference row; Linux row pending”。三行是实测 sha256（`shasum -a 256`
  对 `test/goldens/codegen/*.c`），不是占位。

### 7.2 未完成：`compiler=gcc` 基线（宿主限制，非“未知放行”）

本机没有 GNU GCC：`/usr/bin/gcc` 是 Apple clang 21.0.0（`gcc --version` 输出
`Apple clang version 21.0.0`），Homebrew 只有 `arm-none-eabi-gcc`（裸机 ARM 交叉
工具链，头文件/位宽与 Linux x86_64 GCC 不同，不能冒充 `compiler=gcc` 基线）；
沙箱无外网（`curl -I https://github.com` 8s 超时）且不能写 `/opt/homebrew`。
因此**不伪造 GCC 计数**，`test/codegen-baseline.tsv` 仍只有 `clang` 行。

采集路径已就绪：脚本有 `--baseline` 模式，逐语料打印 TSV 行。在一台有 GNU GCC
的 Linux 主机上：

```sh
CC=gcc bash selfhost/check-codegen-quality.sh --baseline > /tmp/gcc-rows.tsv
# 人工核对：每行 gate/corpus/compiler=gcc/version/std/flag_set/category/count/commit/date
# 追加到 test/codegen-baseline.tsv，再跑一次不带 --soft 的硬门禁确认
```

已把采集点接进 `.github/workflows/ci.yml` 的 `ubuntu-gcc` 作业：hard gates 之后
运行 `CC=gcc bash selfhost/check-codegen-quality.sh --baseline | tee
/tmp/codegen-baseline-gcc.tsv`（**只打印、不写文件、不提交**）。维护者从 job 日志
取行、人工核对后追加到 `test/codegen-baseline.tsv`，再由 REV 签收；这样基线不是
CI 自动生成，仍有“升基线需评审”的口径。本沙箱无法运行该 job，未声称它已跑过。

### 7.3 `check-all` 的 soft → hard 是否可

**当前不可全平台转硬**。`selfhost/check-all.sh:124-133` 以 `--soft` 调
`check-codegen-quality.sh`；macOS CI（`.github/workflows/ci.yml:139-142`）另跑一次
不带 `--soft` 的硬门禁。若把 check-all 改成硬跑：

- macOS/clang 有基线，能过；
- Linux/GCC 任务（`ci.yml` 顶部 job，`CC=gcc`）没有 `compiler=gcc` 行，
  `check-codegen-quality.sh` 会打 `NO-BASELINE compiler gcc ...` 并硬失败，
  等于把“缺基线”变成主线红。

所以顺序必须是：先由 Linux/GCC 采集并签收基线行 → 再评估把 check-all 转硬
（或在 CI 按编译器族分别硬跑）。本批保持 soft，不把缺数据伪装成通过。

### 7.4 门禁

- `bash selfhost/check-codegen-quality.sh .temp/tmp/ct-arena2` → OK
  （15 corpus，G1-T1/T2、G2 56、G3、G4、goldens 3/3）；
- `test/codegen-cross-os.tsv` 为发布记录，缺失只提示、不阻断（卡片 §3），
  不新增硬门禁；
- 未跑 Linux/GCC：宿主限制，明确记录，不把 skip 当通过。

## 8 收口（DEFERRED，2026-12-04）

> clang 侧已交付并有复核证据；GCC 基线与跨机 Linux 行未完成，front-matter 转
> `deferred`，**不置 `verified`**。版本仍 `1.2.6`；未改 G1–G4 判定逻辑、未改阈值、
> 未 bump、未 tag。

### 8.1 已交付部分与证据

```console
$ bash selfhost/check-codegen-quality.sh .temp/audit/ct-ast      # 不带 --soft，硬跑
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 56 <= baseline 56
PASS G3 (two directories, byte-identical after path normalisation)
G4: counts recorded (soft in v1.2.4)
PASS golden greeter / match_adt / functor
sh131-portability: 26 passed, 0 failed
check-codegen-quality: OK (15 corpus, clang 21.0.0)
```

| 判据 | 结果 |
| --- | --- |
| 脚本 + 15 语料可重复运行 | `selfhost/check-codegen-quality.sh`；连续两次逐行相同（[fullrev 报告 §5](../../docs/reviews/2026-12-04-fullrev-leftovers-rev.md)） |
| G1-T1 全语料 0 | 15/15 |
| G1-T2 ratchet | 每条计数 ≤ 基线；v1.2.6 清零 5 条后无 G1-T2 行 |
| G2 | greeter 全局 `T` = 56（基线 56） |
| G3 同机确定性 | 两目录归一后 `cmp` 一致 |
| G4 | 计数入库（soft，设计如此） |
| golden | `greeter` / `match_adt` / `functor` 3/3 |
| 基线行数 | `test/codegen-baseline.tsv` = **92** 行（表头 + 1 G2 + 90 G4），§5 已从 97 回填 |
| 跨机记录骨架 | `test/codegen-cross-os.tsv` 三行 macOS-arm64 参考行；`sha256` 为实测、不是占位；`diff` 栏写明 Linux row pending |
| 接线 | `check-all.sh:128-133` 以 `--soft` 调；`.github/workflows/ci.yml:139-142` macOS job 硬跑 |

### 8.2 未完成部分（如实延后，不伪造）

| 缺口 | 证据 | 影响 |
| --- | --- | --- |
| 无 `compiler=gcc` 基线 | `cut -f3 test/codegen-baseline.tsv` → 91 `clang`（另 1 行表头）；`grep -c gcc` = 0 | Linux 硬跑按 §1.4 报 `NO-BASELINE` 并失败；GCC 的 G1–G4 未被门禁覆盖 |
| 无跨机 Linux 行 | `test/codegen-cross-os.tsv` 3 行均为 `macos-arm64` | §3「发布 tag 附一条跨机记录」只有形式、缺第二个 OS |
| 本地主线仍 soft | `check-all.sh:128-130` 带 `--soft` | 本地 `check-all` 不会因 G1–G4 阻断；硬阻断只在 macOS CI |

**延后触发条件（任一命中即重开本卡）**：

1. 有一台带 GNU GCC 的 Linux 主机/runner 跑 `ubuntu-gcc` 作业，把
   `CC=gcc selfhost/check-codegen-quality.sh --baseline` 的行追加入
   `test/codegen-baseline.tsv`，并由 REV 签收；
2. 下一次发布（含 `1.3.0` 或后续 tag）的发布检查表要求补齐
   `test/codegen-cross-os.tsv` 的 Linux/GCC 行时，随该发布记录一并采集。

在触发前保持 `deferred`。「宿主没有 GNU GCC」是环境限制，不是通过；不得把
macOS 的 3 行参考记录当作跨机已完成。

### 8.3 结论

clang 侧 G1–G4、golden、收敛基线与 macOS 硬门禁已交付且复核通过；GCC 基线与跨机
Linux 行未完成。本卡整体 **`deferred`**，不是 `verified`。

## 9 GCC 基线收口（2026-12-07，v1.3.5）

- `check-codegen-quality.sh` 修正 GCC 版本识别（`gcc (Ubuntu ...)` 首行不再落 `unknown`）。
- CI `ubuntu-gcc` 以 `--baseline` 产出 91 行（G2 + 90 G4），已收入 `test/codegen-baseline.tsv`；
  基线总数 195 行，`grep -c gcc` = 91。
- 证据：CI run `47777777132` artifact `codegen-baseline-gcc`；`G2 greeter gcc 15 ... T 9`。
- 跨机 Linux 行仍只有 macOS 3 行；按 §3「缺失只提示、不阻断」保留为发布记录提示，不再阻塞本卡。
- 本卡 `deferred → verified`。

## 复核记录（DEV，2026-12-16，check-all 全绿后的软失败清点）

`bash selfhost/check-all.sh` 本轮**首次全绿**（`check-all: OK (15 hard gates green)`，rc=0），
但 TEST-30 的**软门禁**仍报两项 golden 失败（`--soft` 只报告、退出 0，故不阻断）：

```text
FAIL golden greeter: generated C differs from test/goldens/codegen/greeter.c
    -struct ct_buf;
    +struct Buf;
    -struct ct_str_hdr;
    …
FAIL golden match_adt: generated C differs from test/goldens/codegen/match_adt.c
```

**性质：既有漂移，非 2026-12-16 改动引入。**

```console
$ git log --oneline -1 -- test/goldens/codegen/greeter.c
b2a9b66f2 fix(core): SH-153 ct_str_live 改为原子计数…     # 2026-12-11
$ git log --oneline b2a9b66f2..HEAD | grep -c 'S6-01\|去前缀'
（S6-01 去前缀批次在该提交之后）
```

即 `test/goldens/codegen/` 停在 **2026-12-11**，而 OO **S6-01 去前缀**（`ct_buf` → `Buf`、
`ct_str_hdr` → `StrHdr` 等）在其后完成，golden 未随代码前进。

**为什么这值得记**：本卡 §1 第 7 条要求「固定 3 个样例的生成 C 快照入库，**发射器改动需人工
看 diff**」。发射器确实变了（类型前缀消失），而无人看这份 diff —— 守护在软模式下静默了两个月。

**建议（归 REV/REQ 定）**：

1. **重生成 golden 并人工审 diff**：若 `Buf`/`StrHdr` 是 S6 去前缀的**预期结果**，重生成即可
   （一次 `test/goldens/codegen/` 更新提交，不占版本号——纯夹具同步，§6.7 V-4）；
2. **或**把 TEST-30 golden 从软改硬（`check-all` 里去掉 `--soft`）——但那需要先清掉存量，
   且会让「golden 漂移」直接阻断流水线，属门禁加严，须走 decision；
3. 不论选哪条，**本项都不该继续以软失败形态挂在全绿的 check-all 后面**——那正是 SH-193
   「接到空处的检查器只会报告空」的同型问题。

本段只登记事实，不改 golden、不改门禁强度（DEV 不代做 REV/REQ 的裁定）。

- 复核：DEV（2026-12-16，本会话席位）

## 复核补充（DEV，2026-12-16，全量差异读完后的更正）

上文 §复核记录初稿只描述了 diff 的**前 12 行**（`check-codegen-quality.sh:386`
用 `head -n 12` 截断），据此写成「差异只是结构体改名」。**该描述不完整**，
读完完整 diff 后更正如下。

### 1 差异规模远大于两处改名

```console
$ wc -l test/goldens/codegen/greeter.c  /tmp/ge/greeter.c
     227 test/goldens/codegen/greeter.c
    1414 /tmp/ge/greeter.c
```

golden 227 行、实测 1414 行，**差 1187 行**。主要内容：golden 里内建层把
`ct_Str_*` / `ct_String_*` 的声明与**大段实现**直接内联在单文件产物中，而实测产物
把这些移到后面（且 `ct_str_len` 等 helper 从「无」变为「有定义」）：

```console
$ grep -c "static __attribute__((unused)) inline int ct_str_len" \
      test/goldens/codegen/greeter.c /tmp/ge/greeter.c
test/goldens/codegen/greeter.c:0
/tmp/ge/greeter.c:1
```

### 2 但实测产物是**自洽且正确**的，不是回归

```console
$ cc -std=c11 /tmp/ge/greeter.c -o app && ./app
Hello, I'm Tom, age 36
Hello Jerry, I'm Tom                 # rc=0，输出正确
$ bash selfhost/check-codegen-quality.sh <ct-ast>
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 7 <= baseline 58   # 全局符号比 baseline 还少
PASS G3 (two directories, byte-identical after path normalisation)
FAIL golden greeter / FAIL golden match_adt / PASS golden functor
```

G1–G4 全 PASS，只有两个 golden 陈旧；`functor`（31 行、不含内建层）仍 PASS，
进一步印证差异集中在**内建层发射形态**这一面。

### 3 根源：S6-01 去前缀批触动了 emit 侧，golden 未跟随

`golden` 停在 `b2a9b66f2`（2026-12-11），其后有 27 个「去前缀」提交，其中
`b7f2ff49a` / `c574a4bb3` / `962c4d648` 等直接改 `emit/EmitterCore.h.ct`。
即：**内建层的发射形态随 OO 去前缀改变，而 golden 没重生成**。

### 4 结论（比初稿更明确）

- 不是编译器回归：新产物编译、运行、G1–G4 全过，且全局符号**减少**（7 ≤ 58）；
- 是 **golden 陈旧**，需按 §1 第 7 条「人工看 diff」后重生成；
- 但「内建层由内联改为后续外置」是否为**预期语义**，须由 REV/REQ 确认后才可
  `--update-goldens`——**DEV 不自行判定发射形态是否符合预期**，故仍未重生成。

**处置建议不变**（①重生成并审 diff / ②改硬须走 decision），但 §1 的「两处改名」
表述作废，以本节为准。

- 复核：DEV（2026-12-16，本会话席位）

## 复核结论（DEV，2026-12-16，battle `codegen-golden-drift-1` 裁定后；**§复核补充的「1187 行」作废**）

**上一节「复核补充」里的 1187 行差异是错误证据，在此撤销。** 本会话曾用一次**非门禁口径**
的调用产物（1414 行）当作实测基准，而门禁脚本（`check-codegen-quality.sh:144`）的
emit 命令 `"$ct" --c-boundary=allow --emit-c "$src" -o "$out"` 得 **227 行**，与 golden
**行数相同**。据此写下的「内建层由内联改为外置」不成立。

**真实差异（`--update-goldens` 后 `git diff --stat`）**：

```console
 test/goldens/codegen/greeter.c   | 20 ++++++++++----------
 test/goldens/codegen/match_adt.c | 18 +++++++++---------
 2 files changed, 19 insertions(+), 19 deletions(-)
```

38 处变更行**全部是纯符号改名**：`ct_buf` → `Buf`、`ct_str_hdr` → `StrHdr`
（含前向声明、定义、`sizeof(...)` 与指针声明）。**无任何逻辑或结构变化。**

**裁定与执行**：battle `codegen-golden-drift-1`（HEAD `da2a598ed`）裁定采
「差异清单后重基线」（D-026 §2 选定程序），已执行 `--update-goldens`：

```console
$ bash selfhost/check-codegen-quality.sh <ct-ast>
PASS G1-T1 (0 warnings on 15 corpora)
PASS G1-T2 (every count <= baseline)
PASS G2 greeter/T: 7 <= baseline 58
PASS G3 (two directories, byte-identical after path normalisation)
PASS golden greeter / PASS golden match_adt / PASS golden functor
rc=0
```

**行为一致性**：旧 golden 单独 `cc` 成可执行后与新产物对比，`greeter` 与 `match_adt`
**输出逐字节相同、退出码相同**（`diff` 为空，`IDENTICAL BEHAVIOUR`）。D-026 §2
「防止绿了但行为变了被掩盖」的关切因此已满足。

**仍未做（归 REV/REQ）**：golden 比对仍处 `--soft`，**失败不阻断**。battle 裁定三要求
「重基线后不得再静默」——本卡登记后续项：golden 转硬（或至少在 `check-all` 输出给
`WARN golden …` 可见行）为一独立 decision，需先清存量并评估对流水线的影响。

**教训**：凡以「产物 vs golden 差异」作证据，**必须用门禁自身的 emit 命令作唯一口径**，
并以 `git diff --stat` 给出规模。本卡两次误判（初稿 `head -n 12` 截断、补充稿非门禁口径）
都源于此。

- 复核：DEV（2026-12-16，本会话席位）

**执行结果回填（2026-12-16）**：golden 重生成已落地（`622dc7448`），全量
`check-all` 复跑：

```console
$ bash selfhost/check-all.sh
check-all: OK (15 hard gates green)        rc=0        # 零 FAIL，软失败亦清零
```

即本卡的两项软失败已消解。剩余后续项（golden 转硬 / 加 `WARN` 可见行）仍归 REV/REQ。
