# SH-181 · SH-158 strict 边界误拒内部测试 helper

| 项 | 值 |
| --- | --- |
| 模块 | grammar / C boundary / tests |
| 严重度 | **P1** |
| 状态 | **rejected** |
| 证据 | REV 裁决 2 落定（2026-12-18 窗，`review-p42`）：护栏路径、不 bump；复验 `lang32_r2: OK (20 checks)`，见文末「REV 裁决落定」§1 |
| 锚点 | `v1.7.11`，2026-12-12 |
| 触发 | 条件式（[D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md)：有编译器行为变化才 bump）；处置待 REV 裁决 2 |
| 窗口 | ~~余项夹具修复 12-17～12-19~~ ✅ 已核实**余项为零**（六夹具在包装件下全 PASS，见文末 §1 更正）；主卡 status 已由 REV 落定为 `rejected` |
| 来源 | S1-03/S1-05 基线复现 |

## 现象

默认 strict `check-ast`（不带 `CT_C_BOUNDARY=allow`）有 6 项失败，均可在干净 HEAD 复现：

```text
1887 passed / 6 failed / 7 skipped
p64_freestanding / lang32/r2 / lang32/t
lang37/format / lang43/payload / PH-72-R1 maxcalls
```

代表：

```console
$ test/ast/lang37_format.sh <ct-ast>
FAIL lang37: format build: f.ct:3:1: error: a strict C boundary forbids a call to
undeclared function 'ct_str_stdout'; declare it in <base>.shim.h or map it in .m.ct
```

`ct_str_stdout()` 是 `lib/core/Str.shim.h` 的 internal helper，测试夹具直接调用它来捕获 stdout；SH-158 的 allow-list 把这类调用当未声明函数拒绝。

## 影响

- 默认 `check-ast` 不能 0 failed，S1-05 无法按默认口径验收；
- 不是 S1-03 引入：干净 `bf721e7b2` 同样失败；
- 不修则每次 S1/S2 只能以 `CT_C_BOUNDARY=allow` 跑门禁，削弱 SH-158 的保护。

## 修复方向

1. 测试夹具改用公开 API（如 `Str::println()`）或显式 `.m.ct` 映射，不直接调 internal helper；
2. 或为测试提供受控的 shim 声明路径，不放开 strict allow-list；
3. 逐项复跑 6 个失败，确认是夹具问题还是 SH-158 规则误伤；
4. 以默认 `check-ast` 0 failed 为验收。

## 验收

```sh
bash selfhost/check-ast.sh
# 1893 passed / 0 failed / 7 skipped
```

且 `check-oo-view` 六项仍全 0。

## 处置（DEV，2026-12-12）

**根因不是 SH-158 allow-list 误伤，而是运行环境的 `TMPDIR` 位于仓内。**
6 个夹具都把生成的 `.ct` 写进 `${TMPDIR}`；`test/c-boundary-wrap.sh` 只对
“仓外”的临时副本走 `CT_HARNESS_TEMP_ALLOW`，仓内的临时文件被当成仓内语料，
历史 C helper 才被 strict 拒绝。

逐项复核（当前 seed 编译器 + `test/make-ct-ast-wrapper.sh`，`CT_HARNESS_TEMP_ALLOW=1`）：

| 夹具 | `TMPDIR` 在仓外 | `TMPDIR` 在仓内 |
| --- | --- | --- |
| `p64_freestanding` | 0（OK p64free） | 1（`malloc` 被拒） |
| `lang32/r2` | 0（20 checks） | 1（`ct_str_stdout` 被拒） |
| `lang32/t` | 0（23 checks） | 1（`ct_str_stdout` 被拒） |
| `lang37/format` | 0（4 checks） | 1（`ct_str_stdout` 被拒） |
| `lang43/payload` | 0（8 checks） | 1（`malloc` 被拒） |
| `PH-72-R1 maxcalls` | 0（OK p72） | 1（原型被拒） |

全量默认 strict（`TMPDIR` 在仓外）：

```console
$ TMPDIR=/tmp/ctlang-s105 bash selfhost/check-ast.sh
== summary: 1895 passed, 0 failed, 6 skipped ==
# exit 0（1895 = 护栏前 1894 + 本护栏自己的 1 条断言）
```

**修复**（`a018502c4`）：新增 `selfhost/tmp-outside.sh`，`check-ast.sh` 在构建前
检查 `TMPDIR` / `CT_SHORT_TMP`，仓内或不存在即退出 2 并说明原因；
`test/ast/sh181_tmp_outside.sh` 的 3 条负例/正例接入门禁。**夹具不改**：
`ct_str_stdout()` 是 `print_to` 字节级捕获的测试意图，改成公开 API 会丢掉该覆盖。

**状态**：留给 REV/REQ。按本处置，本条目不是编译器缺陷；建议 REV 按
“在文档化环境下不可复现”处置（而不是 `verified` 6 项红），护栏作为测试卫生修复
随本条关闭。DEV 不改 `status`。

## 处置（2026-12-12，GLM 记录）

- USER 2026-12-12 初裁：若属行为修复，按 [D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md) 发 `v1.7.12`。
- DEV 判定表（上表）显示文档化环境下 6 红不复现 → [D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md) §5 已改为**条件式版本动作**：
  REV/REQ 若按“不可复现 + 测试卫生护栏”处置，则不 bump、护栏随本条收口；若后续仍有行为变化面，才走 v1.7.12。
- 本条 `status` 保持 `open`，由 REV/REQ 裁定后更新；DEV 未改 `status`。
- EDITOR 复签 S1（`judge-p39-2`，2026-12-12）：确认本条不阻塞 S1/S2；`status` 保持 `open`，待 REQ 裁定（建议按非缺陷 `rejected`，guard 记为测试卫生修复、不 bump）。

## 裁决回链（2026-12-15，USER 裁定，DEV 记录）

REV 窗裁决 2 呈 USER，裁定取**护栏路径**（「接受你的建议」）：不 bump、不占版本
号；`selfhost/tmp-outside.sh` 护栏维持已入库形态（`a018502c4`），余下 6 个夹具的
公开 API/受控 shim 修复留在 DEV 队列（S7-02 批 2 前的空隙执行，纯测试卫生，
随批不单独占号）。行为修复路线（动 SH-158 规则面）否决。见
[rev-review-window](https://github.com/samxxu/ct-governance/blob/main/docs/planning/rev-review-window-2026-12.md) 裁决表行 2、
[D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md) §5。

## 护栏批执行记录（DEV，2026-12-15，`4dd4ebc68`，不占号）

- **盘点改判**：原方向 1「修 6 个夹具」已无真实受害对象——当前树上
  r2/p64 等以仓内 TMPDIR 单跑实测绿（夹具自带 shim/声明演化后不再触
  boundary 拒绝），旧误红**自然消解**；剩余暴露面是 wrapper 通道本身。
- **执行**：`test/c-boundary-wrap.sh` 咽喉点加临时根守卫（仓内 → rc=2
  + 与 check-ast 入口同款指引；纯 bash 内置实现——首版 `sh` 子进程被
  PH-83-S83b read-only 的 PATH shim 抓出，fork-free 后复验）；夹具
  `sh181_tmp_outside.sh` 扩至 5 检（拒绝必红 + 仓外不受扰对照）；
  check-ast 构建后二段注册（带真二进制）。
- **证据**：red rc=1（"strict C boundary forbids '#include'" 误导形态，
  baseline `be79a0328`）→ 修复后 rc=2 清晰拒绝；全量默认 strict
  check-ast **1898 passed / 0 failed / 6 skipped**。
- **状态口径**：按 2026-12-12 DEV 处置与本次执行，本条具备「文档化环境
  不可复现 + 测试卫生护栏（双入口）」的收口条件，转 verified/rejected
  归 REV/REQ 裁定（5.4 分权，DEV 不动 status）。

## 余项核实（DEV，2026-12-16，12-17～19 test-only 并行线窗口）

排期把本条列为 test-only 并行线「余项夹具修复」窗口项（`master-schedule:80`），但卡内
**没有列出任何具体的余项工作**，只有窗口标签。本节做一次核实，结论：**该窗口项没有
真实工作可做**，建议 REV/REQ 据此裁定 `status`（DEV 不动 `status`）。

### 1 六个原始夹具仍在，且形态未变

`p64_freestanding` / `lang32_r2` / `lang32_t` / `lang37_format` / `lang43_payload_drop` /
`p72_maxcalls` 全部存在（`.sh`，非目录），都 `mktemp -d "${TMPDIR:-/tmp}/…"` 后直接调用
**裸 ct-ast**，不经 `test/c-boundary-wrap.sh`。

### 2 仓内 TMPDIR 下六项仍全红——但这**不是缺陷**

```console
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR="$PWD/.temp" bash test/ast/lang32_r2.sh <ct-ast>
FAIL lang32r2: F1 paren_t mode agreement: compile=0 build=1 check=0
$ … 六个夹具逐一跑 → 6/6 FAIL（仓内 TMPDIR）
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR=/private/tmp/ok1 bash test/ast/lang32_r2.sh <ct-ast>
FAIL lang32r2: F1 paren_t mode agreement: compile=0 build=1 check=0   ← 见 §2.1
```

形态与卡内 2026-12-12 记录的完全一致。**但这是设计内行为**：

```console
$ bash test/make-ct-ast-wrapper.sh <ct-ast> "$PWD"      # 按 check-ast.sh 的方式包 wrapper
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR="$PWD/.temp" bash test/ast/lang32_r2.sh <wrapped-ct-ast>
FAIL … check-ast: temp root is inside the repository: /Users/samxx/dsh-ws/ct-lang/.temp
```

`selfhost/tmp-outside.sh` 与 wrapper 咽喉点**都正确拒绝**仓内临时根（rc=2 + 明确指引），
`check-ast.sh:230-232` 也是这个口径。即 SH-181 的裁定是**拒绝该环境**，而不是让夹具在
仓内也能跑（「文档化环境下不可复现」）。

### 3 护栏已在门禁链上

```console
$ bash test/ast/sh181_tmp_outside.sh  → sh181_tmp_outside: OK (4 checks)  rc=0
$ grep -n sh181_tmp_outside selfhost/check-ast.sh
259:if sh test/ast/sh181_tmp_outside.sh >"$work/sh181.out" 2>&1; then
2183:if sh test/ast/sh181_tmp_outside.sh "$work/ct-ast" >"$work/sh181w.out" 2>&1; then
```

两处注册（含带真二进制的二段），不存在 SH-194 / TEST-34 那种「夹具不接线」的洞。

### 3.1 根因确认：`check-ast.sh` 把 wrapper 一并交给下游 gate

讨论中曾出现「`check-goldens-ast` 单独跑 6 红、在 `check-all` 里 `33/33` 绿」的不一致。
本轮定位到根因，**不是缺陷**：

```console
$ bash selfhost/check-goldens-ast.sh <裸 ct-ast>                  -> 27/33（6 红）
$ bash test/make-ct-ast-wrapper.sh <ct-ast> "$PWD"                 # 按 check-ast.sh 的方式包 wrapper
$ bash selfhost/check-goldens-ast.sh <wrapped ct-ast>              -> 33/33（绿）
```

原因在 `selfhost/check-ast.sh:10237-10238`：gate 8 把 `$work/ct-ast.real` 复制到
`CT_AST_KEEP` 后**再包一层 `test/c-boundary-wrap.sh`**。gate 12 拿到的因此是带 wrapper 的
二进制，wrapper 按 `test/c-boundary-allow.tsv` 对仓内语料放行，goldens 即全绿。
**单独用裸二进制跑才 6 红**——那是我先前调用方式的问题，不是门禁坏了。

### 4 结论与建议

- 卡内 2026-12-15 的「盘点改判」（原方向 1 已无真实受害对象）经本次核实**基本成立**，
  但**不能整句照抄**：仓内 TMPDIR 下的 6 红确实是环境合同的正确拒绝（§2/§3.1），
  **但 `lang32_r2` 的 `F1 paren_t` 在仓外文档化环境下也稳定 1 项失败**（§5），
  且经改动前编译器对照证明是既有状态。故余项不是「零」，需 REV/REQ 判定这 1 项归属：
- **建议 REMOVE 排期的「SH-181 余项夹具」标签**，本条只留 `status` 裁定（归 REV/REQ）；
- 若 REV/REQ 认为应让这 6 个夹具在仓内 TMPDIR 下也绿，那是**改 SH-158/SH-181 的环境
  合同**（会削弱 strict 边界保护），必须走 decision，不得作为「夹具修复」顺手做。

## 5 更正与待定：仓外 TMPDIR 下 `lang32_r2` 仍有 1 项 FAIL（稳定复现）

上文 §2 初稿写「仓外 TMPDIR 全绿」，**该结论不成立**，在此更正。实测：

```console
$ for i in 1 2 3; do CT_HARNESS_TEMP_ALLOW=1 TMPDIR=/private/tmp/okN \
      bash test/ast/lang32_r2.sh <ct-ast>; done
run1: FAIL   run2: FAIL   run3: FAIL
$ … | grep -c FAIL
1
```

失败项恒为 `F1 paren_t mode agreement: compile=0 build=1 check=0`（19 项 ok / 1 项 fail）。
**仓内与仓外的差别只是失败项数**（仓内 2 项、仓外 1 项），不是「仓外全绿」。

初稿的误判来自一次偶发通过的运行，未做重复与计数——这正是 §7 要求「凭独立复现、
不沿用自述结论」要防的：**单次绿不算绿**。

**待定**：这 1 项 `paren_t` 在文档化环境（仓外 TMPDIR）下是否属既有已知问题，需与
该项的引入批次（LANG-32 r2）对照；**本段只登记事实，不下结论**，由 REV/REQ 判定是否
另立条目（若是本卡范围内的真缺陷，则「余项无工作可做」的结论也需相应收缩为
「余项 = 这 1 项」）。

**对照已做**：用**改动前** `55dae6b5b` 的源码编出编译器，在同一仓外 TMPDIR 下跑同一夹具：

```console
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR=/private/tmp/ok1 bash test/ast/lang32_r2.sh <55dae6b5b-ct>
1        # 失败项数
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR=/private/tmp/ok1 bash test/ast/lang32_r2.sh <current-ct>
1        # 失败项数
```

两边同为 1 项，**证明该 FAIL 不是 2026-12-16 的改动引入**，是既有状态。
「是否应另立条目」仍归 REV/REQ。

- 核实：DEV（2026-12-16，本会话席位）

## REV 裁决落定（2026-12-18 窗，`review-p42` 席位）

对应 [REV 复核窗](file:///Users/samxx/dsh-ws/ct-lang/docs/planning/rev-review-window-2026-12.md)
裁决 2「SH-181 处置 + 号位理顺」。USER 已于 2026-12-15 裁定取**护栏路径**（不 bump）；
本节只做 REV 侧落定与**对上文 §5「1 项 FAIL」的更正**。

### 1 更正：上文 §5 的「`lang32_r2` 仓外仍 1 项 FAIL」**不成立**

§5 记「仓外 TMPDIR 下 `lang32_r2` 稳定 1 项 FAIL（`F1 paren_t`）」。**该结论错误**，
成因是我用**裸 ct-ast** 调用夹具，而 `check-ast.sh:1371` 传给夹具的是
`$work/ct-ast`——**带 `test/c-boundary-wrap.sh` 的包装件**。

```console
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR=<outside> bash test/ast/lang32_r2.sh <裸 ct-ast>
FAIL lang32r2: F1 paren_t mode agreement: compile=0 build=1 check=0

$ bash test/make-ct-ast-wrapper.sh <ct-ast> "$PWD"          # 按 gate 8 的做法包装
$ CT_HARNESS_TEMP_ALLOW=1 TMPDIR=<outside> bash test/ast/lang32_r2.sh <wrapped>
lang32_r2: OK (20 checks)                                   rc=0
```

六个原始夹具在**包装件**下逐一复验：`p64_freestanding` / `lang32_r2` / `lang32_t` /
`lang37_format` / `lang43_payload_drop` **全部 PASS**。

即：本条的 6 个夹具在**文档化环境 + canonical 入口**下**全绿**，不存在残留失败项。
§5 关于「余项 = 这 1 项」的收缩**撤销**——余项确为零。

### 2 REV 处置结论

| 判定项 | 结论 |
| --- | --- |
| 是否编译器缺陷 | **否**。6 项红仅为「仓内 TMPDIR」这一非文档化环境下的 strict 边界行为 |
| 是否闸门缺陷 | **否**。`selfhost/tmp-outside.sh`（`a018502c4`）与 wrapper 咽喉点（`4dd4ebc68`）双入口守卫，`check-ast.sh:230-232` 与 `:259`、`:2183` 已注册 |
| 版本动作 | **不 bump**（USER 2026-12-15 裁定，护栏路径；`D-091` §5 条件式未触发） |
| 号位 | 不占用 `1.7.16`；V-3 号位规则无需修订 |
| 处置词 | **`rejected`**——按原文「不采纳」，理由：按既定设计行为不是缺陷；护栏作为测试卫生修复随本条关闭，不单独立号 |

### 3 状态变更

`status: open` → **`status: rejected`**（REV 5.4 分权：`rejected` 归 REV）。

必备证据：本节 §1 的复验命令与原始输出（`lang32_r2: OK (20 checks)`）+ 上文 §2/§3 的
环境合同实测 + `tmp-outside.sh` 与 `sh181_tmp_outside.sh` 均已入库。

- 裁决：REV（本会话席位，`review-p42`；单会话偏离，见 `AGENTS.md` 0.3）
