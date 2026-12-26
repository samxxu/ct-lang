# battle/sh195-d2-tags 反对席（REV）· counter

- 仓库 `/Users/samxx/dsh-ws/ct-lang`，HEAD `784bda1ad`。
- 本席只写本文件；未改源码、卡、主规范、claim、verify，未 commit/push。
- 复核对象：`battle/sh195-d2-tags/question.md`、`claim.md`、`verify.json`、D-83
  （`docs/planning/task-dispatch-2026-12-13.md:41`）、`free_fn_check.py`、
  `libc_ratchet_check.py`、`lang73_census.py`、SH-195 卡。

## 结论（先给）

**不支持 claim 的 A 现文本；有条件支持 A 修正版。B、C 均反对。**

- 我同意 A 的**方向**：D-83 要求「位点 tagged-exception」，函数级 `ct-free`（B）
  不能表达调用位点；只有人读清单（C）没有机器判据。因此 B、C 都不满足 D-83。
- 但 A 现文本有五个必须修正的缺陷，其中三个会让「绿」结论不成立：
  1. **`lang73-census` 被漏掉**。A 要在 16 个文件加 18 行注释，其中 4 个 `.h.ct`
     文件的 `lines` 列会变；`g1` 的 `lang73_census.py --check-expected` 会红，
     claim 所述「`g1` 不变」「check-all 仍绿」不成立。
  2. **B/C 第二 pin 与 libc pin 没有同步/不变量**。`d2-tags-baseline.tsv` 是第二个
     可独立改写的 pin；claim 明言 `--write-d2-baseline` 不改 libc baseline，而维护
     路径只写「跑 `--write-d2-baseline`」。B/C 转换后两条 pin 可漂移。
  3. **D-83 勘误缺少授权与历史行号一致性**。事实方向正确（C 10→11、补
     `PkgIndex:44`、补 B 档的 `Module:2802`），但由本 battle 单方判决不足以改
     USER 已批的 D-83；且 claim:14 把 `Module.h.ct:2792` 写进 D-83 勘误，混用了
     D-83 时点行号（`5df79ffce` 的 2802；`PkgInstall` 还要从 1942 变成当前位置
     1934，claim 未处理）。
  4. **SH-230「度量同步」被解释为「五信号不变」只是窄读**；claim 自认不能新增
     D2 机器信号。J-4 只有在 EDITOR 明确裁定「同步 = 重跑并保持 63/32/2156/0/0」
     时才成立，不能由 DEV 单方定义。
  5. **把 D2 例外政策并入 `libc-ratchet` 改变了该门禁的语义**。现有门禁是「方法体
     libc 调用计数、只降 pin」；新增站点分类/理由/类别 pin 是一条第二政策。若保留
     「不新增顶层硬门禁」的说法，必须显式声明这是混合门禁；否则应改为独立
     `d2-tags` 门禁（A′ 备选）。

### 逐条失效条件（claim 不成立的条件）

| ID | 失效条件 | 对应 J |
| --- | --- | --- |
| F-1 | REQ/EDITOR 未对 D-83 的 C 10→11、补列 `Module:2802` 与 `PkgIndex:44` 出具正式勘误 | J-1；claim 自己也把 J-1 设为「须勘误」 |
| F-2 | 勘误仍混用历史行号（2802/1942）与当前行号（2792/1934），或不同步处理 `PkgInstall` 行漂移 | J-1 的可审计性 |
| F-3 | 新增 18 行标签后不更新 `tools/gates/lang73-census.tsv`，`bash tools/check.sh g1` 或 `check-all` 因 census 行数红 | J-3/J-5；claim:27/:140 的「g1 不变」 |
| F-4 | `d2-tags-baseline.tsv` 与 `libc-ratchet-baseline.tsv` 无等价不变量（`B+C ==` 实际 clean `realloc` 数），或 B/C 转换只改一条 pin | J-3/J-5 |
| F-5 | `ct-d2` 仍用 `free_fn_check.labels_for` 的函数头/函数上方语义解析；调用位点标签不会被发现 | J-2/J-3 |
| F-6 | `--write-d2-baseline` 拒绝一切回涨，却没有经批准的类别变更/回涨路径 | J-3 的维护路径 |
| F-7 | EDITOR 把 D-83 的「SH-230 度量同步」解释为新增 D2 指标，而非五信号重跑不变 | J-4；claim:109-111 自认是窄读 |
| F-8 | `ct-d2` 扫描不处理多行注释、字符串字面量或标签块边界；出现误计数 | J-2/J-3 |

## 对 A / B / C 的明确立场

- **A（现文本）**：**反对**。A 的站点级标签方向是对的，但 F-1～F-5 是未闭合的事实/
  设计缺陷；按现契约实施会因 census 红，且引入无不变量的第二 pin。
- **B（函数级 `ct-free`）**：**反对**。`free_fn_check.labels_for` 只扫函数头/紧邻上方
  （`tools/gates/free_fn_check.py:51`、`:88`）；D-83 要求的是 18 个调用位点，函数级
  标签不能表达同一函数内多个或无 realloc 的情况，也无法给出 B/C 计数。
- **C（纯文书）**：**反对**。没有机器判据，新增未标记 realloc 仍只靠 libc 总量
  pin（`libc_ratchet_check.py:124` 只检查 current > pinned），不满足 D-83 的
  tagged-exception/收口口径。
- **D-83 勘误**：**事实同意，程序上须另送 REQ/EDITOR**。battle 可以建立事实与建议
  文本，但不能替代 REQ/EDITOR 对 USER 已批 D-83 的正式勘误；行号应按 D-83 时点
  列（`Module.h.ct:2802`、`PkgInstall:1942`），同时注明当前行（`2792`、`1934`），
    并补 `PkgIndex:44`；C 计数改 11，B 计数仍 7（仅补列）。 
- **SH-230**：五信号重跑不变是必要证据，但「度量同步」的含义须由 EDITOR 在判决中
  明确；若要求 D2 指标，A 必须扩展，不能用「注释被剥离所以不变」替代。 
- **门禁归属**：若保留「19 hard gates」，必须把 `libc-ratchet` 明确定义为混合门禁
  （libc 计数 + D2 站点例外），并在 help/selftest/文档中显式列出；否则我建议 **A′**
  独立 `d2-tags` 门禁（check-all 20），不要用隐藏在同一脚本里的政策来维持 19 的数字。

## 可裁决的 A 修正版（A′，本席建议）

1. **站点标签保留**：`ct-d2: B|C -- <≥8 字理由>`，每个 clean `realloc` 恰一个；
   理由规则沿用 `free_fn_check`（但 `TODO/TBD` 均须拒绝）。必须新增真正的**调用
   位点扫描器**，不能调用 `labels_for` 的函数头语义；补多行/字符串/块边界 selftest。
2. **单一事实源**：不新增可独立抬升的 B/C pin；若保留 B/C pin，则必须由同一检查
   强制 `per-unit B+C == per-unit clean realloc count`，且 `sum(B+C) ==` 实际
   `libc` realloc 数；`--write-d2-baseline` 与 `--write-baseline` 必须提供一个
   同步收缩命令（或一条命令写两个 pin），拒绝任一 pin 单独漂移。
3. **补 census**：把 `tools/gates/lang73-census.tsv` 的 4 个 `.h.ct` 行更新
   （AmalgamWriter/PkgText/Sh/ParseSupport；分别 +1/+1/+3/+1 行）列入实施契约和
   E4；否则 `tools/check.sh g1` 会红。若不想改 census，必须改为**行内标签**并在
   契约中证明行数不变——但那已不是现文本的「紧邻上方注释块」。
4. **正式 D-83 勘误**：由 REQ/EDITOR 另出（建议独立 D-109 或 task-dispatch 勘误），
   使用 D-83 时点行号并注明当前位置；补 `Module:2802`、`PkgIndex:44`，C 10→11，
   B 7 补列；A14+B7+C11=32；不要把勘误仅作为 battle 判决的一行附注。
5. **SH-230 明文裁定**：重跑 `dogfood_adt_check.py`/`dogfood_metrics.py --print`；
   若裁定为「五信号不变 + pin 不重钉」，须把该裁定写入判决；否则扩展指标。
6. **类别变更路径**：定义经 REQ/EDITOR 批准的 B/C 重分类/回涨如何在 pin 上表达
   （批准文件 + 受控写入），不要让 `--write-d2-baseline` 成为无出口的硬墙。
7. **A′ 备选**：若以上嵌入式方案不被接受，改为独立
   `tools/gates/d2_tags_check.py` + `d2-tags-baseline.tsv` + check-all 第 20 个
   hard gate。它比「同脚本第二政策」更可审计；B、C 仍应反对。

## E1 — 本席命令 + 原始输出

### E1-1 当前计数与先例

```console
$ git rev-parse --short HEAD
784bda1ad
$ bash tools/check.sh libc-ratchet 2>&1 | tail -1
libc-ratchet: OK (131 units, Mode 3; strcmp=1443 strlen=389 memcpy=83 memcmp=28 snprintf=0 malloc=65 realloc=18 free=461 void *=473)
$ python3 tools/gates/dogfood_adt_check.py .
dogfood-adt: OK (synthetic_match_cast=63 tag_elseif_chains=32 tag_define_copies=2156 payload_adt_enums=0 payload_match_arms=0)
$ python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv
free_fn_check: OK (25 unit(s), 0 legacy free function(s), 134 tagged exception(s))
$ python3 tools/gates/lang73_census.py --check-expected
census: matches the recorded table (24 rows)
```

当前 18 个 clean realloc 的站点分类复核（脚本按 verify E-3 的同一 Mode 3 口径重算）：

```console
total=18 B=7 C=11 other=0
```

### E1-2 census 行数会因「上方标签」变化

`lang73_census.py:133` 的 lines 是 `raw.count("\n") + 1`（原始行，不是剥离后代码），
且 `:175` 只收 `.h.ct`。模拟在 `AmalgamWriter.h.ct` 的 realloc 上方插入一行
`/* ct-d2: ... */`，用 census 的 `classify()` 重算：

```console
census lines selfhost/ct-ast/build/AmalgamWriter.h.ct: before=3053 after_one_tag=3054 delta=1
```

`tools/check.sh:92` 在 `g1()` 内运行 `lang73_census.py --check-expected`；
`selfhost/check-all.sh:49` 运行 `tools/check.sh g1`。A 的 18 行标签会让
AmalgamWriter/PkgText/Sh/ParseSupport 四个 `.h.ct` 的行数分别 +1/+1/+3/+1；
claim 的 16 文件清单没有更新 `tools/gates/lang73-census.tsv`。

### E1-3 D-83 历史行号 vs 当前行号

```console
$ git show 5df79ffce:selfhost/ct-ast/build/Module.h.ct | grep -n 'realloc(' | tail -2
2802:        deps = (char *)realloc(m->program.unit_table.units[u].dep, (size_t)cap * MAX_TEXT);
2806:        ids = (int *)realloc(m->program.unit_table.units[u].depu, (size_t)cap * sizeof(*ids));
$ git show 5df79ffce:selfhost/ct-ast/pkg/PkgInstall.type.ct | grep -n 'realloc('
1942:                char *grown = (char *)realloc(out, (size_t)outcap);
$ grep -n 'realloc(' selfhost/ct-ast/build/Module.h.ct | tail -1
2792:        deps = (char *)realloc(m->program.unit_table.units->at(u)->dep, (size_t)cap * MAX_TEXT);
$ grep -n 'realloc(' selfhost/ct-ast/pkg/PkgInstall.type.ct
1934:                char *grown = (char *)realloc(out, (size_t)outcap);
```

## E2 — file:line 锚点（含一条不利于己方的证据）

**claim 的关键与我的反证：**

- `battle/sh195-d2-tags/claim.md:14`：要求把 `C 10` 改 `C 11`、补列
  `Module.h.ct:2792` 与 `PkgIndex.type.ct:44`；与 `docs/planning/task-dispatch-2026-12-13.md:41`
  的 D-83 原文（B 7/C 10、Module:2802、PkgInstall:1942）混用行号。 
- `battle/sh195-d2-tags/claim.md:27`：列出 16 个源文件 + 18 行 + 1 门禁 + 1 pin +
  1 wiring + 3 文档，**未列 `lang73-census.tsv`**；同文件 `:140` 断言 `g1` 不变。
- `battle/sh195-d2-tags/claim.md:233-234`：`--write-d2-baseline`「不改变 libc
  baseline」；`:283-287` 的维护路径只要求 `--write-d2-baseline`，未要求同步
  `--write-baseline`。`tools/gates/libc_ratchet_check.py:124` 的 `check()` 只拒绝
  `current > pinned`，不拒绝 pin 高于实际；`:164` 的 `write()` 只写 libc 表。
- `battle/sh195-d2-tags/claim.md:109-111`：承认 SH-230 五信号是 ADT/match 信号，
  本提案只能解释为「重跑/保持」；若 REV 要求新增 D2 指标则 A 需重新定义范围。
- `battle/sh195-d2-tags/claim.md:164`：承认函数级 `ct-free` 解析器只认函数头/上方；
  `tools/gates/free_fn_check.py:51`/`:88` 可复核。A 的调用位点扫描器是新实现，
  不能仅以先例证明其正确。
- `battle/sh195-d2-tags/claim.md:140` 断言 `g1` 不变，与 E1-2 的
  `lang73_census.py:133`/`:175`、`tools/check.sh:92`、`selfhost/check-all.sh:49`
  冲突；这是事实层面的不成立，而非成本争论。

**不利于己方（必须记录，削弱本席的最强论点）：**

- `tools/gates/libc_ratchet_check.py:40` 已导入 `strip_comments_and_literals`，
  `:59` 的 `count_text` 按 Mode 3 计数，`:64` 的 `scan()` 已经枚举整个
  `selfhost/ct-ast` 的 clean realloc 单元。claim 的「复用现有 libc 扫描器」并非
  另造一个 realloc 扫描器：我关于「第二事实源」的批评只能落在**新 pin**与**新标签
  解析器**，不能否认它复用 realloc 扫描的合理性。
- `tools/gates/free_fn_check.py:40-42` 的实际类别/标签正则与 `:51` 的
  `labels_for`、`:77` 的 `label_error` 确实提供「类别 + ≥8 字理由 + 紧邻注释块」
  的 134 个先例（E1-1 实测）；A 的标签形状不是凭空发明。 
- `tools/check.sh:205` 的 `libc-ratchet` 与 `selfhost/check-all.sh:172` 的既有
  接线真实存在；若 EDITOR 接受把 D2 政策并入该门禁，claim 的「check-all 仍 19」
  在硬门禁计数上是可实现的。本席因此把主要反对集中在语义/不变量/授权/census，
  而不是否认其成本可以很低。 

## E3 — 可证伪预测

1. **census 红**：按 claim 嵌入 18 条上方标签、但不更新
   `tools/gates/lang73-census.tsv` 时，`bash tools/check.sh g1` 应因
   `lang73_census --check-expected` 的行数 diff 退出非 0；若它仍绿，则本席的
   census 反对被证伪。 
2. **B/C pin 漂移**：把任一 B 站点的 `realloc` 转成 Vec 并删除标签、只执行
   claim:283 的 `--write-d2-baseline`，`libc-ratchet-baseline.tsv` 的 realloc
   pin 仍可能为 18、实际 clean realloc 为 17；`libc-ratchet` 仍绿（`check()` 只看
   current > pinned），但两 pin 已不再相等。若实现强制两者的不变量，则本席的
   第二 pin 批评被证伪。
3. **函数头解析器无效**：若 `ct-d2` 仅复用 `labels_for(lines, header_idx)` 的
   函数头/上方语义，调用位点标签不会被发现，`libc_ratchet_check` 会对 18 个
   site 报未标记；若新 scanner 通过 selftest，则此条被证伪。
4. **SH-230**：`dogfood_adt_check.py` 继续输出 63/32/2156/0/0；这只能证明五信号
   未被注释改变，不能证明「新增 D2 指标」意义上的同步；若 EDITOR 裁定 D-83
   不是该含义，则本席的 F-7 条件解除。
5. **D-83 授权**：若 D-83 未经 REQ/EDITOR 正式勘误，claim 的 J-1 依其自身条件
   （claim:20）不成立；若 EDITOR 的判决直接成为正式勘误并获 REQ 追认，则 F-1
   解除。
6. **字符串/多行伪标签**：把 `ct-d2:` 放进字符串或多行注释的非起始文本，合法
   scanner 应不计数；若只做天真行扫描而误计数，J-2/J-3 失败。 

## E4 — 代价量化

- claim 估算：16 源文件、18 注释行；1 门禁（约 120 行）；1 新 pin 文件（约
  19 行）；1 既有 wiring（约 6 行）；3 文档；约 22 文件/170 行（claim:133-136）。
- **遗漏的硬门禁成本**：4 个 `.h.ct` 的行数变化使 `lang73-census.tsv` 必须
  更新；这是现有 `g1`/`check-all` 路径（`tools/check.sh:92`、
  `selfhost/check-all.sh:49`），不是可选文档。新增注释合计使四个 `.h.ct` 行数
  +1/+1/+3/+1（E1-2），必须在 E4 计入 1 个既有 pin 文件和一次 `g1` 重跑。
- **双 pin 维护成本**：`libc-ratchet-baseline.tsv`（realloc 列）与新增
  `d2-tags-baseline.tsv` 都要在 B/C→Vec 转换时收缩；claim:283 只写
  `--write-d2-baseline`。按现契约，每条未来转换多一个必做 pin/命令，且可能漂移；
  若改为 A′ 独立门禁，则新增一个 check-all hard gate（19→20）和接线成本。
- **授权成本**：D-83 勘误若需 REQ/EDITOR 独立 ADR，则再加 1 个文档/签收；
  claim 只把它当 battle 判决附注（claim:14/279）。
- **D-83 行号修正成本**：历史/当前行号双列、`PkgInstall` 漂移；否则审计会失真。
- 总体：**源码行为变更 0** 仍成立；但「无新门禁 + 3 文档」低估了 census、双 pin
  与正式勘误的成本。

## E5 — 对最强论点（A 本身）的 steelman

**A 的最强论证**：只有站点级标签能满足 D-83 的「挂账位点显式化」；现有
`libc_ratchet_check` 已经枚举全部 clean realloc，`free_fn_check` 又有 134 个标签
先例，复用其形状、在同一门禁上补 B/C pin，既能避免第 20 个硬门禁，又能让 D2 余数
在门禁输出中可见；D-83 的 32/31 与缺失两站点只是账面笔误，修正即可；census 和
行号是实施细节，不影响方向；B/C 案确实无法表达站点，C 案没有机器判据。

**回应**：我不反对这个**方向**，也承认复用 realloc 扫描和 `ct-free` 形状是实质
优势（E2 已记录）。但 A 的现文本把「方向」当成「已闭合」：它没有把 4 个 `.h.ct`
的 census 成本写进 E4，却在 claim:140 断言 `g1` 不变；它新增第二个 pin，却没有
`B+C == realloc` 的不变量或同步命令；它把 D-83 的正式勘误降为「必要时」签收，还
把历史行号 2802 写成当前 2792；它把 D-83 的「SH-230 度量同步」单方解释成五信号
不变。上述是**可验证的缺失**，不是对 A 目标的反对：接受 A 修正版（M1–M4/M5）后，
REV 可以支持；如果 EDITOR 不接受这些修正，正确的替代是 **A′ 独立 `d2-tags` 门禁**，
而不是 B/C。B 的函数级标签无法满足位点要求，C 没有门禁；两者不能作为「省成本」
的替代。

## 最终席位意见

- **A 现文本：反对。**
- **A 修正版（站点标签 + [D-83 由 REQ/EDITOR 勘误并统一历史/当前行号] + [census
  更新] + [单一/同步 B/C pin 不变量] + [SH-230 解释裁定] + [类别变更路径]）：
  有条件支持。**
- **B：反对。C：反对。**
- 若上述修正不能被裁决接受，建议改用 **A′ 独立 `d2-tags` 门禁（check-all 20）**；
  这比把第二政策藏进 `libc-ratchet` 更清楚，也不牺牲 D-83 的站点要求。
