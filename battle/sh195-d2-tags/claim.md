# battle/sh195-d2-tags 主张席（DEV）

## 主张

本席主张 **方案 A：站点级 `ct-d2: B|C -- <≥8 字理由>` 标签 + 机器门禁**，并把检查并入现有
`libc-ratchet` 硬门禁，不新增顶层硬门禁。事实基础是当前 HEAD `784bda1ad` 上 A 档 14/14 已清，
只剩 18 个 clean `realloc`：**B=7 / C=11**。其中：

- **`selfhost/ct-ast/build/Module.h.ct:2792` 归 B**（`Unit.dep` 的 stride 行池，D-83 当时记作 2802）；
- **`selfhost/ct-ast/pkg/PkgIndex.type.ct:44` 归 C**（包索引错误消息的字节缓冲）。

本席**公开请求一项账面勘误**：D-83 文本写 B 7 / C 10，并对 B 只显式列出 6 个文件、对 C 列出 10 个；
当前 18 处实测只能是 **7+11**，不可能在三个诚实类别里凑回 7+10。请由本 battle 的判决/勘误把
C 10 改为 **C 11**、补列 `selfhost/ct-ast/build/Module.h.ct:2792` 与 `selfhost/ct-ast/pkg/PkgIndex.type.ct:44`，并把 D-83 的 32 枚举与 31
计数差一并闭合。若不批准该勘误，J-1 无法成立，本席也不主张用虚假类别或静默漏项去凑数。

本席只写本文件；未修改源码、卡、主规范或其他 battle 文件。

## J-1…J-5 自评

| 判据 | 本席回答 |
| --- | --- |
| J-1 | **条件通过（须 D-83 勘误）**：A 档 14 处已清且与剩余 18 处不重叠；实测 B7/C11 中 `selfhost/ct-ast/build/Module.h.ct:2792` 归 B、`selfhost/ct-ast/pkg/PkgIndex.type.ct:44` 归 C；D-83 的 B7/C10 与 32/31 账差是候选分类/名单的账面错误，不是本席拆分错误。批准上节勘误后 J-1 满足；不批准则本席不接受以假拆分通过。 |
| J-2 | **通过**：`ct-d2:` 是 C 风格注释，语法为 `/* ct-d2: B -- <reason> */` / `/* ct-d2: C -- <reason> */`；借 `ct-free` 的「类别 + ≥8 字理由 + 紧邻注释块」模式，但只作用于 clean `realloc` 调用位点。注释被 `strip_comments_and_literals` 剥除，不改变 `libc-ratchet`、`charstr-ratchet`、SH-230 或 `.type.ct` 的代码语义；正文理由不含 `<`/`>`/`TBD`，不产生占位。 |
| J-3 | **通过**：扩展 `tools/gates/libc_ratchet_check.py`（单一事实源：它已经按 Mode 3 枚举 clean `realloc`），新增 B/C 计数 pin，并在 `--selftest` 加入未标记、非法类别、理由过短/占位、重复标签、游离标签、合法标签、pin 回涨拒绝等负例/正例；不加顶层 `run_gate`，现有 `tools/check.sh libc-ratchet` / `selfhost/check-all.sh:172` 接线与 `sh194_libc_ratchet_wiring.sh` 的真实删接线负例继续有效。 |
| J-4 | **通过**：SH-230 五信号当前为 `63/32/2156/0/0`；标签和代码注释都会被 Mode 3 剥离，五信号应保持不变。实现时重跑 `dogfood_adt_check.py`，将 pin 原样保留并把输出作为同批证据；若任一信号变化，视为回归，不通过重 pin 掩盖。 |
| J-5 | **通过**：不新增硬门禁，check-all 仍为 19 个硬门禁；16 个源文件各加站点注释（18 行），改 1 个门禁文件 + 1 个新 pin 文件 + 1 个既有 wiring 测试（见实施契约）+ 3 个文档文件。标签维护归 SH-195/D2；B/C 转换时删除标签并同步收缩 pin。D-83 名单差额由 battle 判决/勘误收口，DEV 不单方面改写 D-83。 |

## E1 — 当前事实（命令 + 原始输出）

在仓库根目录执行；`realloc` 列表是 Mode 3（注释、字符串剥离后）的 clean 调用位点：

```console
$ git rev-parse --short HEAD
784bda1ad

$ python3 tools/gates/libc_ratchet_check.py .
libc-ratchet: OK (131 units, Mode 3; strcmp=1443 strlen=389 memcpy=83 memcmp=28 snprintf=0 malloc=65 realloc=18 free=461 void *=473)

$ python3 tools/gates/dogfood_adt_check.py .
dogfood-adt: OK (synthetic_match_cast=63 tag_elseif_chains=32 tag_define_copies=2156 payload_adt_enums=0 payload_match_arms=0)

$ python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv
free_fn_check: OK (25 unit(s), 0 legacy free function(s), 134 tagged exception(s))

$ python3 - <<'PY'
import os, re, sys
sys.path.insert(0, 'tools')
from dogfood_metrics import strip_comments_and_literals
rx = re.compile(r'\brealloc\s*\(')
for p in sorted(os.path.join(dp, f) for dp, _, fs in os.walk('selfhost/ct-ast') for f in fs if f.endswith('.ct') and not f.endswith('.m.ct')):
    body = strip_comments_and_literals(open(p).read())
    for i, line in enumerate(body.splitlines(), 1):
        if rx.search(line):
            print(f'{p}:{i}: {line.strip()}')
PY
selfhost/ct-ast/ast/Arena.type.ct:217: grown = (struct Node *)realloc(self->nodes, (size_t)cap * sizeof(*self->nodes));
selfhost/ct-ast/build/AmalgamWriter.h.ct:88: grown = (int *)realloc(rows, (size_t)next * (size_t)size);
selfhost/ct-ast/build/Cache.type.ct:127: grown = (char *)realloc(buf, (size_t)ncap);
selfhost/ct-ast/build/Module.h.ct:2792: deps = (char *)realloc(m->program.unit_table.units->at(u)->dep, (size_t)cap * MAX_TEXT);
selfhost/ct-ast/build/ModuleBoundary.type.ct:493: grown = (char *)realloc(line, (size_t)cap);
selfhost/ct-ast/grammar/ParseSupport.h.ct:1810: grown = (char *)realloc(self->flags.raw, (size_t)cap);
selfhost/ct-ast/lir/LModule.type.ct:493: grown = realloc(*slot, (size_t)ncap * (size_t)row);
selfhost/ct-ast/lir/LowerExpr.type.ct:214: grown = (char *)realloc(c->buf, (size_t)ncap);
selfhost/ct-ast/pkg/PkgIndex.type.ct:44: p = (char *)realloc(*errs, (size_t)nc * (size_t)INDEX_ERR_STRIDE);
selfhost/ct-ast/pkg/PkgInstall.type.ct:1934: char *grown = (char *)realloc(out, (size_t)outcap);
selfhost/ct-ast/pkg/PkgText.h.ct:169: np = (char *)realloc(p, size);
selfhost/ct-ast/semantics/TypeInitRewrite.type.ct:377: grown = (char *)realloc(*buf, (size_t)ncap);
selfhost/ct-ast/source/Sh.h.ct:72: np = (char *)realloc(*buf, (size_t)ncap);
selfhost/ct-ast/source/Sh.h.ct:444: grown = (char *)realloc(buf, (size_t)ncap);
selfhost/ct-ast/source/Sh.h.ct:478: grown = (char *)realloc(buf, (size_t)ncap);
selfhost/ct-ast/symbols/Symbols.type.ct:95: grown = realloc(*rows, (size_t)next * (size_t)size);
selfhost/ct-ast/tir/TBuilder.type.ct:506: grown = realloc(*slot, (size_t)ncap * (size_t)row);
selfhost/ct-ast/tir/TModule.type.ct:559: grown = realloc(*slot, (size_t)ncap * (size_t)row);
```

输出合计 **18** 行，分布于 16 个文件；与 A 档已清清单不重叠。

## E2 — file:line 锚点（支持与不利于己方）

**支持己方：**

- `docs/planning/task-dispatch-2026-12-13.md:41`：D-83 明确要求 B/C 挂账位点使用
  tagged-exception 注释标签（复用 `free_fn_check` 先例）并同步 SH-230。
- `tools/gates/free_fn_check.py:42`：已有标签的正则先例；`tools/gates/free_fn_check.py:51`
  的 `labels_for` 与 `tools/gates/free_fn_check.py:77` 的 `label_error` 给出「紧邻注释块 +
  8 字理由 + 占位拒绝」的可复用模式；当前 `free_fn_check` 输出确有 **134** 个 tagged exception。
- `tools/gates/libc_ratchet_check.py:59`：现有 Mode 3 计数函数正是 clean `realloc` 位点的共同
  枚举基础，扩展它可避免另造第二套扫描器。
- `tools/check.sh:162` 与 `selfhost/check-all.sh:172`：现有 `libc-ratchet` 的 selftest/real-tree
  接线；`test/gates/sh194_libc_ratchet_wiring.sh:31` 有真实删接线的 wiring negative。
- `battle/sh195-d2-tags/question.md:31` 的 A 案即要求站点级标签、B7/C11、Module:2792 归 B、
  PkgIndex:44 归 C；`battle/sh195-d2-tags/question.md:52` 列出现测候选。
- 当前两处未列名位点确实存在：`selfhost/ct-ast/build/Module.h.ct:2792` 是
  `Unit.dep` 的 `realloc`，`selfhost/ct-ast/pkg/PkgIndex.type.ct:44` 是包索引错误缓冲的
  `realloc`；`selfhost/ct-ast/build/Cache.type.ct:127` 等 C 位点均是字节缓冲。
- SH-230 当前 pin 见 `tools/gates/dogfood-adt-baseline.json:1`，与 E1 实测一致。

**不利于己方 / 需修正候选分类：**

- `docs/planning/task-dispatch-2026-12-13.md:41` 写 B 档 **7 处**但显式只列 6 个，写 C 档
  **10 处**并列出 10 个；实测 C 还有 `selfhost/ct-ast/pkg/PkgIndex.type.ct:44`，同时
  `selfhost/ct-ast/build/Module.h.ct:2792` 也未在显式名单。因此我方的 **B7/C11** 与 D-83 的
  **7+10** 字面不一致，必须由本 battle 判决/REQ/REV 勘误显式修正；否则 J-1 不能靠本主张独断。
- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:34` 已经承认该名单差额（D-83 旧行 2802、
  `selfhost/ct-ast/pkg/PkgIndex.type.ct:44` 未在名单中）；本主张不是把差额藏起来，而是要求先修正候选计数。
- `tools/gates/free_fn_check.py:51` 的既有解析器是**函数头/函数上方**语义，没有站点级
  `labels_for`；本方案确实需要新增站点扫描与 pin 代码，B/C 案「零新代码」的批评在成本上成立。
- SH-230 的五信号是 ADT/match 信号，不是 D2 标签信号（`tools/dogfood_metrics.py:25`）；
  「SH-230 度量同步」在本提案中只能解释为重跑/保持五信号与 pin 一致，不能声称新增了第五类
  D2 机器信号。若 REV 把 D-83 的该短语理解为必须给 SH-230 增加 D2 指标，则 A 需要重新定义范围；
  本席建议以本 battle 判决明确为「五信号不变 + 重跑证据」。

## E3 — 可证伪预测

1. 按实施契约加完 18 个标签后，`python3 tools/gates/libc_ratchet_check.py .` 应
   **退出 0**，并额外打印 `d2-tags: OK (B=7 C=11)`；若缺任一位点标签，应退出 1 并指出该
   file:line。
2. `python3 tools/gates/libc_ratchet_check.py . --selftest` 应覆盖以下红/绿并退出 0：
   未标记 realloc 红、非法类别红、理由不足/占位红、重复标签红、游离标签红、合法 B/C 绿；
   `--write-d2-baseline` 对 B/C 任意一项回涨应拒绝，对收缩应写出。
3. `python3 tools/gates/dogfood_adt_check.py .` 仍应输出
   `OK (synthetic_match_cast=63 tag_elseif_chains=32 tag_define_copies=2156 payload_adt_enums=0 payload_match_arms=0)`，
   且 `tools/gates/dogfood-adt-baseline.json` 不因本改动变化；若变化，本主张的 J-4 失败。
4. `bash tools/check.sh libc-ratchet` 应包含现有接线并通过；`check-all` 仍为
   19 hard gates。若新增顶层门禁或 check-all 的 `run_gate` 数变化，本主张的「不新增硬门禁」失败。
5. 在临时树中把一个合法标签删掉，`python3 tools/gates/libc_ratchet_check.py <tmp>` 必须失败；
   若仍绿，机器门禁不成立。

## E4 — 代价量化

- **改动文件/行数**：16 个源文件各加 1 个注释块（共 **18 行**注释、0 行可执行代码）；
  1 个门禁文件 `tools/gates/libc_ratchet_check.py`（标签扫描、B/C pin、selftest 约 **120 行**）；
  1 个新 pin 文件 `tools/gates/d2-tags-baseline.tsv`（约 **19 行**，16 个单元行 + 头）；
  1 个既有 wiring 测试 `test/gates/sh194_libc_ratchet_wiring.sh`（约 **6 行**断言）；
  3 个文档文件（SH-195 卡、D-83/task-dispatch 勘误、master-schedule D2 行，约 **10 行**）。
  合计约 **22 个文件、170 行**，其中源码行为变更 0。若另立 ADR，则再加 1 文件（EDITOR/REQ
  落盘，不属 DEV 代码改动）。
- **影响门禁**：只扩展既有 `libc-ratchet` hard gate（默认检查与 `--selftest`）；不新增
  hard gate，check-all 仍 19；SH-230 五信号、`g1`、`charstr-ratchet`、`.type.ct` 解析均不变。
  现有 `sh194_libc_ratchet_wiring.sh` 继续证明 `check-all` 调用 `tools/check.sh libc-ratchet`
  的链路；新增标签负例在该链路的 `--selftest` 内执行。
- **回退步骤**：源码标签全是注释，单独 revert 标签提交即恢复行为；随后 revert
  `tools/gates/libc_ratchet_check.py` 的标签分支与 `d2-tags-baseline.tsv` 即可恢复原
  `libc-ratchet`（realloc=18）。D-83 勘误为独立判决/文档提交，可独立 revert 并保持 D2 open。
  回退不需要 seed 重签或数据迁移；`check-all` 仍可在旧状态跑绿。

## E5 — 对拒绝方最强论点的 steelman 回应

反对席尚未落盘；按 T1 隔离，本席以题面 B/C 案（拒绝方的最强候选，原文）作 steelman：

> **B（沿用 `ct-free` 函数级标签）**：只在现有自由函数上加 `ct-free` 标签，不新增
> 站点级标签/门禁；靠 `libc-ratchet` 的 realloc pin 18 与卡面手工清单作为 D2 余数。
>
> **C（只做文书显式化）**：只在每个位点写解释性注释并在卡面/排期列清 B/C 名单，
> 不新增门禁、不引入新标签语法；D2 余数仍以 `libc-ratchet` realloc=18 为准。

其最强论点是：现有 `libc-ratchet` 已经把完整 `selfhost/ct-ast` 的 `realloc` 钉在 18，
`ct-free` 已有 134 个通过验收的标签先例，D-83 又未定义 D2 专用语法/放置层级；再写一套
站点标签和 pin 是在复制现有机制、增加失败面。对此回应：

1. `libc-ratchet` 的 18 是**总量/按单元计数**，不能表达 B/C 类别、理由，也不能保证每个
   `realloc` 位点有站点级例外声明；D-83 的收口口径逐字要求「挂账位点按 tagged-exception
   注释标签显式化」，函数级 `ct-free` 在现有解析器里只认函数头/函数上方
   （`tools/gates/free_fn_check.py:51`），无法标记调用位点。B 案实际满足不了 D-83 的
   `tagged-exception` 要求；C 案只有人读清单，没有机器判据。
2. A 不是另造一套：它复用同一 `libc_ratchet_check.py` 的 Mode 3 扫描、同一 `ct-free`
   标签形状，只新增一个两列/按单元的 B/C pin；不新增硬门禁、不改代码、不改 SH-230 五信号、
   不改现有 wiring。维护面比 B/C 案增加的仅是 18 个可机器校验的注释和一次 pin 更新。
3. 对「D-83 名单本身都不一致」的反驳：正因如此，本席把 B7/C11 和两处未列名位点明确写进
   主张，并请求 REQ/REV 勘误；若按 7+10 硬凑，任何方案都会隐瞒第 18 个 C 位点，违背 D-83
   的「D2 余数 = B+C 挂账数」本身。A 让这个账面错误可被判决和固定，而不是继续在卡面手算。
4. 对成本的 steelman 不作否认：A 多约 120 行门禁代码和 1 个 pin 文件；但 B/C 案省下的
   代码会以人工清单与审计成本支付，且没有「新增未标记 realloc」的红证和 B/C pin 的可核对值。

## 实施契约（DEV 可直接实施）

### 1. 标签语法与放置层级

- 语法：`/* ct-d2: B -- <reason> */` 或 `/* ct-d2: C -- <reason> */`；类别只接受大写 `B`
  或 `C`；reason 取 `--` 后的 trim 文本，必须 **≥8 个字**，禁止 `TBD`、`TODO` 占位及
  `<`/`>` 字符（沿用 `tools/gates/free_fn_check.py:77-84` 的思路）。
- 标签必须位于 clean `realloc` 调用行的**紧邻上方连续注释块**中；扫描从调用行上一行开始，
  跳过空行，遇到第一处非注释代码行即停止。只把注释内容以 `ct-d2:` 开头（剥掉 `/*`、`*`、
  `//` 后）的行识别为标签；同一调用行/块内恰好一个标签。行尾注释不作为标签（题面 A 案
  也写「在每个位点上方加」）。块内可同时有其他解释性注释。
- 每个 clean `realloc` 恰好一个合法标签；出现 0 个、2 个及以上、类别非法、理由不足、理由为
  占位、标签未附着到任何 clean `realloc`、注释字符串里的伪标签均记为违规。每个被扫描的
  行至多一个 clean `realloc`（当前树无例外；若将来有，必须拆行）。
- 扫描范围与 `libc_ratchet_check.py` 一致：`selfhost/ct-ast/**/*.ct`，跳过 `.m.ct`
  （C shim 层）；只对 `strip_comments_and_literals` 后仍存在的 `realloc(` 计数。标签文本
  必须不含 `realloc(` 或 `char *` 之类的可被其他 Mode 3 门禁误识别的片段。

### 2. 18 处分类与建议标签（B=7 / C=11）

| # | 位点 | 类别 | 建议标签理由（可直接采用） |
| --- | --- | --- | --- |
| 1 | `selfhost/ct-ast/ast/Arena.type.ct:217` | B | `D-104(a) excludes the Arena node pool from D2` |
| 2 | `selfhost/ct-ast/lir/LModule.type.ct:493` | B | `M2-M5 stride row reservoir for LIR` |
| 3 | `selfhost/ct-ast/tir/TModule.type.ct:559` | B | `M2-M5 stride row reservoir for TIR` |
| 4 | `selfhost/ct-ast/tir/TBuilder.type.ct:506` | B | `M2-M5 TIR builder row reservoir` |
| 5 | `selfhost/ct-ast/symbols/Symbols.type.ct:95` | B | `M2-M5 Symbols stride row reservoir` |
| 6 | `selfhost/ct-ast/build/AmalgamWriter.h.ct:88` | B | `M2-M5 amalgam int row reservoir` |
| 7 | `selfhost/ct-ast/build/Module.h.ct:2792` | B | `M2-M5 unit dependency stride row reservoir` |
| 8 | `selfhost/ct-ast/pkg/PkgText.h.ct:169` | C | `D3/Str package text byte buffer` |
| 9 | `selfhost/ct-ast/build/Cache.type.ct:127` | C | `D3/Str cache byte buffer` |
| 10 | `selfhost/ct-ast/lir/LowerExpr.type.ct:214` | C | `D3/Str LIR expression byte buffer` |
| 11 | `selfhost/ct-ast/pkg/PkgInstall.type.ct:1934` | C | `D3/Str package install byte buffer` |
| 12 | `selfhost/ct-ast/build/ModuleBoundary.type.ct:493` | C | `D3/Str module boundary line byte buffer` |
| 13 | `selfhost/ct-ast/semantics/TypeInitRewrite.type.ct:377` | C | `D3/Str type-init rewrite byte buffer` |
| 14 | `selfhost/ct-ast/source/Sh.h.ct:72` | C | `D3/Str source text byte buffer` |
| 15 | `selfhost/ct-ast/source/Sh.h.ct:444` | C | `D3/Str source text byte buffer` |
| 16 | `selfhost/ct-ast/source/Sh.h.ct:478` | C | `D3/Str source text byte buffer` |
| 17 | `selfhost/ct-ast/grammar/ParseSupport.h.ct:1810` | C | `D3/Str parser flag byte buffer` |
| 18 | `selfhost/ct-ast/pkg/PkgIndex.type.ct:44` | C | `D3/Str package index error byte buffer` |

标签样例（第 7、18 行）：

```c
/* ct-d2: B -- M2-M5 unit dependency stride row reservoir */
deps = (char *)realloc(m->program.unit_table.units->at(u)->dep, (size_t)cap * MAX_TEXT);

/* ct-d2: C -- D3/Str package index error byte buffer */
p = (char *)realloc(*errs, (size_t)nc * (size_t)INDEX_ERR_STRIDE);
```

### 3. 门禁、pin、接线与负例

- 扩展 `tools/gates/libc_ratchet_check.py`，不新建脚本：
  - 默认 `check()` 在现有 libc 检查后增加 `check_d2_tags()`；原/新错误都导致退出 1。
  - 新 pin 文件 `tools/gates/d2-tags-baseline.tsv`（每单元 `path<TAB>B<TAB>C`，头注释说明只降）；
    当前 pin 合计必须为 **B=7、C=11**。任何单元任一列回涨即红；pin 缺失也红（防止绕过）。
  - 新 CLI `--write-d2-baseline` 仅在每单元 B/C 都不高于旧 pin 时写新 pin；拒绝回涨。
    `--write-d2-baseline` 不改变 libc baseline；原 `--write-baseline` 保持 libc 语义。
  - 成功输出追加 `d2-tags: OK (B=7 C=11)`；`--report` 追加每单元 B/C 与总数。
  - 错误消息至少含：`realloc site has 0 ct-d2 tags (need exactly 1)`、
    `category 'X' is not one of B|C`、`reason is missing or shorter than 8 characters`、
    `realloc site has 2 ct-d2 tags (need exactly 1)`、`ct-d2 tag is not attached to a clean realloc site`、
    `B 8 > pinned 7 (only-down)` 的对应具体路径/行号。
- `--selftest` 增加（仍在既有 `tools/check.sh libc-ratchet` 内执行）：
  1) 无标签的 clean realloc 红；2) 类别 `A`/`X` 红；3) 理由 `ok`、`TBD`、含 `<` 红；
  4) 同一 site 双标签红；5) 没有 clean realloc 的游离标签红；6) 字符串内 `ct-d2:` 不计；
  7) 合法 B、C 标签绿，报告 B/C 数；8) 新标签让 pin 回涨时红、`--write-d2-baseline`
  拒绝回涨、收缩可写；9) 原 libc 6 个模式 3/`.m.ct` 用例不回归。
- 接线：不新增 `run_gate`、不改 check-all 硬门禁数；现有
  `selfhost/check-all.sh:172` → `tools/check.sh:162` → `libc_ratchet_check.py --selftest`
  与 real-tree 检查就是新标签的接线。在既有
  `test/gates/sh194_libc_ratchet_wiring.sh` 增加断言：`tools/check.sh` 的 `libc_ratchet()`
  仍调用 `--selftest`，且该 selftest 包含 `ct-d2` 用例；不新增 `13f` 固定列表项或新 shell
  门禁文件。真实删 `check-all` 接线的 negative 仍由该 fixture 负责。
- 旧 `test/gates/d2_build4_realloc.sh` / `d2_symbols3_realloc.sh` 等不改；新增标签后
  `libc-ratchet` 的 realloc=18 仍不变。

### 4. SH-230 同步

- 在标签提交后运行并留存原始输出：
  - `python3 tools/gates/dogfood_adt_check.py .`，期望
    `OK (synthetic_match_cast=63 tag_elseif_chains=32 tag_define_copies=2156 payload_adt_enums=0 payload_match_arms=0)`；
  - `python3 tools/dogfood_metrics.py --print`，核对五信号及 per-domain 表；
  - `git diff --exit-code tools/gates/dogfood-adt-baseline.json`（应无 diff）。
- 五信号必须保持不变；不因本次注释而重 pin。若任一信号变化，停止提交并记为
  `dogfood_metrics` 注释剥离回归；不得用 `--write-baseline` 掩盖。

### 5. D-83 勘误与文档闭环

- 由本 battle 的 verdict/EDITOR（必要时 REQ/REV 签收）出具勘误（建议在下一可用
  `docs/decisions/D-109.md`，若号被占则顺延），并在
  `docs/planning/task-dispatch-2026-12-13.md:41` 的 D-83 行加注：B 档补列
  `selfhost/ct-ast/build/Module.h.ct:2792`、C 档补列 `selfhost/ct-ast/pkg/PkgIndex.type.ct:44`；C 档计数 **10→11**；剩余
  `A14 已清、B7/C11 共 18`；同时引用 |battle `sh195-d2-tags`| 与其判决。
- DEV 随后更新：
  - `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:34` 与 D2 进度段：写入 B7/C11、
    pin `B=7 C=11`、标签提交与 SH-230 重跑输出；D2 的 A 档清零和 tags 完成，但整卡仍
    按 D3/D4 保持 open；
  - `docs/planning/master-schedule.md:133`：D2 18 的剩余表述改为 B7/C11 挂账 + tagged
    pin，删除「tags/SH-230 待落」；
  - `docs/planning/dogfooding.md:40`：如无需改射程则只补链接/注记，不改 A/B/C 范围。
- **关闭条件**：A 档 14/14 已清（既有证据） + 18 个标签全绿 + B=7/C=11 pin 入仓库 +
  SH-230 五信号原样重跑 + D-83 勘误由 REQ/REV/EDITOR 签收。缺一不关闭 D2 子项。

### 6. 维护/升级路径

- B/C 位点未来转换为 `Vec`/D3 时：删除对应 `ct-d2` 标签，运行 `--write-d2-baseline`
  收缩 pin；剩余标签即为 D2 挂账余数，与 `libc-ratchet` 的 realloc 计数分别记录。
- 新代码不得携带未标记 clean `realloc`；现有 libc 总量 pin（18）与 d2 B/C 单元 pin
  双重拒绝。修改类别或移动位点必须更新 pin，且任何 B/C 回涨需新的决策/勘误，不允许
  `--write-d2-baseline` 自动抬升。
