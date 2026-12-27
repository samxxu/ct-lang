# SH-225 · 字符串转换 API 对称化（`as_`/`to_` 约定 + CharStr 补成员 + 隐式转换分阶段）

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（Str/String/CharStr）+ map trait 发射通道 + 语言规范 |
| 类型 | API 设计对称化（USER 2026-12-19 裁定，语言层核心原则配套） |
| 严重度 | Medium（API break，MINOR 发版；非缺陷修复） |
| 状态 | verified |
| 窗口 | 源码线批间空隙随批清（最早 **02-04**，与 SH-224 同批可并；硬依赖 SH-165 `Str.printf`/`String.printf` 删除收口——同一发射/库区域） |
| 来源 | 2026-12-19 USER 转换矩阵回顾 + 六条意见 + 隐式转换问询（本会话） |

## 核心原则（USER 定稿）

1. **命名约定**：`as_` = view（借用，零拷贝）；`to_` = 生成新 copy
2. **Str 一等公民**：API 形参统一 `Str`（接口/传递）；`String` = 拥有/存储；`CharStr` = C 互操作出口。Ct 代码**优先 CharStr 而非裸 `char *`**（同一类型 + map trait 视角，规范口径）
3. **隐式转换（2026-12-19 USER 终裁收进本批）**：参数位借用方向（`String`/`CharStr` → `Str`）自动转换随本卡落地（C8）；**拥有方向（`Str`→`String`/`CharStr`）永久显式**——隐式分配会架空 SH-150 所有权契约（C++ `string_view→string` 事故前车）。完整生命周期诊断仍归 LANG-62，本卡以参数位限定先行

## 变更清单

| # | 动作 | 项 | 说明 |
| --- | --- | --- | --- |
| C1 | 删 | `Str::as_str()`（恒等，[Str.h.ct L150](../../lib/core/Str.h.ct#L150)） | 自己等于自己无意义；`as_str` 专名化给跨类型出视图 |
| C2 | 修订（保留） | `String::to_string()`（[String.h.ct L221](../../lib/core/String.h.ct#L221)） | **battle `s225-c2-tostring` 裁定**：实际实现是深拷贝（`ct_str_alloc`），不是恒等；p81 等夹具依赖深拷贝，`copy()` 会破坏语义。保留当前深拷贝；C2 的“恒等删除”前提撤销，待后续另立命名/迁移卡 |
| C3 | 改 | `Str::cstr()` → **`to_char_str(char *buf, int cap)`**（栈缓冲形态） | caller 传缓冲（C 无法返回栈帧指针），返回写入长度、cap 不足 -1；`free(s.cstr())` 调用方负担消失 |
| C4 | 改 | `String::cstr()` → **`to_char_str(char *buf, int cap)`** | 与 C3 统一形态 |
| C5 | 增 | **`CharStr::as_str()`** | 视图：一次 strlen 构造 `{ptr, len}`；补齐三类型对称缺口；SH-224 的 `char *` 占位降层改走此成员 |
| C6 | 增 | **`CharStr::to_string()`** | 一跳 owning 拷贝，替代 `Str::from_char_str(p).to_string()` 两跳 |
| C7 | 规范 | language-spec 字符串章节加**最佳实践段**（三类型分工表 + `as_`/`to_` 约定 + 隐式转换规则 + 「优先 Str 形参 / CharStr 出口」口径） | 落点 §4.78 邻域；**随 SH-165 收口批一并落**（language-spec.md/README.en.md 有在途改动，不混提交） |
| C8 | 增 | **参数位隐式转换（2026-12-19 USER 裁定收进本卡）**：形参为 `Str` 时，`String`/`CharStr` 实参编译期自动插入视图转换——`do_some(Str s)` 直收三类型；**仅限参数位**（实参表达式→形参，不逃逸位置），返回值/赋值/存储位不隐式，拥有方向（`Str`→`String`/`CharStr`）永久显式 | 规则挂 `ct check --types` 类型层（非发射器宽松匹配）；悬垂诊断的完整生命周期仍归 LANG-62，本卡以「参数位限定」先行避开悬垂面；R3 红证：当前实参匹配严格度 + 类型层挂点 |

## 红证核实项（开工第一步）

- **R1**：map trait 方法**按值返回 struct**（`CharStr::as_str` 返 `struct Str`、`to_string` 返 `struct String`）的发射能力——探针先行；不支持则本卡升级为发射器扩展 + golden 重 pin（D-48①）
- **R2**：`Str::as_str()`/`String::to_string()` 内部调用点盘点（lib/core/selfhost/test）——红证清单先行，C1/C2 动手前归零
- **R3**：参数位隐式转换挂点——当前实参匹配严格度核实（`ct check --types` 类型层 vs 发射器宽松匹配）；转换插入点必须在类型层，保证规则可控

## 验收

| # | 判据 |
| --- | --- |
| A1 | 转换矩阵对称：三类型两两可达且 `as_`/`to_` 命名约定成立；恒等方法 0 残留（C1 已删 `Str::as_str`；C2 经 battle `s225-c2-tostring` 修订为保留深拷贝，不再作为恒等删除项） |
| A2 | `to_char_str` 栈缓冲形态：调用点 0 处 `cstr()`-型 malloc 堆分配（探针 + 源码审查记录）；cap 不足路径有测试 |
| A3 | R1 探针绿证 + C5/C6 编译运行通过；SH-224 联动改写（`char *` 占位走 `CharStr::as_str`） |
| A4 | seed 两轮逐字节 + check-all 绿；golden 重 pin 按 D-48①；spec 最佳实践段（C7）随批落 |
| A5 | 隐式转换规则写入 spec：参数位借用方向（String/CharStr→Str 自动转换）+ 拥有方向永久显式 + 理由（SH-150 架空风险）；**`do_some(Str s)` 三类型直收探针绿证** |
| A6 | 本批（C1–C8）收口发版走 **MINOR**（API break + 语言行为新增）：CHANGELOG + tag + Release 三件套纪律 D-49② |

## 约束

- API break 走 MINOR 发版（CHANGELOG + tag + Release 三件套纪律 D-49②）
- 与 SH-224 同批时注意单写者串行：先 SH-225（API 面）后 SH-224（格式化发射），或按 REV 裁定合并实施
- 隐式转换范围锁定：**仅参数位**（实参→形参）；返回值/赋值/存储位不做隐式，完整悬垂诊断归 LANG-62——先斩后奏的宽松匹配禁止（R3 核实为硬前置）

## 处置（DEV，2026-12-20）

- **C1/C3/C4**：已删 `Str::as_str()`、`Str::cstr()`、`String::cstr()`；`to_char_str(buf, cap)` 为唯一 C 边界出口。
- **C5/C6/C8**：`CharStr::as_str()`/`to_string()` 完成；`String`/`CharStr`/`Str` → `Str` 参数位转换落地（`sh225_c8`）。
- **C2**：按 `battle/s225-c2-tostring` 保留 `String::to_string()` 深拷贝，卡面已修订。
- **C7**：language-spec 中英文三类型约定段已落。
- 验证：`selfhost/check-all.sh` → 16 hard gates green；`check-ast` 1908 passed / 0 failed / 6 skipped；goldens/lib-contract 已重 pin（`94ff2c5c1`）。
- 主要提交：`4c7f344ff`（C8）、`838768f5a`（C1）、`7dbfd7c46`（C3/C4）、`0de2cf677`（C7）、`94ff2c5c1`（goldens）、`2a7e3d200`（C2 battle）。
- **A6 已收口（2026-12-22，USER 批准）**：MINOR 发版 `v1.9.0`，收口提交 `32883685e`，tag `v1.9.0`；`PUBLISH_TAGS` 已追加该 tag。三件套：①提交并推送 ✅；②版本级——`CTC_VERSION` 1.8.1→1.9.0，版本落点（README/README.en/docs.README/docs.tutorial(.en)/install.sh/AGENTS.md 当前版本）同步，CHANGELOG 写入 v1.9.0 条目 ✅；③发布级——release.yml 触发，五资产见 run `50975045022`。
- 发版附带的两处必要重签：seed 按新版本用 v1.9.0 编译器重签（旧种子生成物头带 v1.8.1，`p88fixpoint` 两轮不收敛）；p39 ABI golden 按 D-48① 重 pin（仅首行版本号）。
- 发版验证：`check-all` 16 hard gates green；`check-seed` 两轮逐字节；`check-docs` OK（v1.9.0）；`p39_r3` OK；`dogfood_metrics --check` OK；`g6`/`g8` OK。

## 复核（2026-12-25，checker-sh225）：红

Checker（`checker-sh225`，D-60②）在当前树 `0bb7e52e4` 独立重建 ct-ast 重跑：
`sh225_c56`/`sh225_c8`/`core_str_factories`/`p81_box` 均绿；**A2/A4/A6 满足**，
**A1/A3/A5 按卡面字面判据不满足**（与 2026-12-20 REV 记录的 P2 残留一致）：

- A1：`CharStr.to_str()`（`lib/core/CharStr.m.ct:69,118`）返回借用 `Str`，与卡面
  写入的 `as_`=view / `to_`=new copy 约定冲突；`docs/language-spec.md:3576` /
  `.en.md:4370` 仍把 `char *.to_str()` 当现行 API。`to_str` 是已 verified 的
  SH-150 API，删除属 API break，需决策（另发版/弃用期）。
- A3：SH-224 的 `char *` 占位当前发射 `ct_str_view((p), ct_str_len((p)))`
  （`EmitWriters.h.ct:3685-3690`、`:3780-3785`），未走 `CharStr::as_str` 的
  映射 `ct_Str_from_char_str`；功能等价但机制字面不成立。
- A5：spec 三类型段缺 A5 要求的 SH-150 架空风险理由；`language-spec.md:4165`、
  `:4188`（`.en.md:5087`、`:5115`）仍写普通形参实参不转换，与 C8 参数位
  借用转换冲突。
- 附带（不改变 A1～A6 代码判据）：`lib/core/README.md:78,204`、
  `README.en.md:93,256` 仍把 `cstr()` 写成现行 API；spec 三类型表
  （`:4352`）把 `to_char_str` 列在 `CharStr` 的 C 边界，但 `char *` 实无该方法。

现状：卡保持 open；A2/A4/A6 已满足，A1 待决策，A3/A5 待修。未登台账（未放行）。

## 第 2 轮修复（DEV，2026-12-25）——对 checker-sh225 三项

- **A1（命名约定）**：按 2026-12-20 REV P2-1 的备选方案「在规范中明确标注为兼容别名例外」
  处理（不删 SH-150 已 verified API）：`CharStr.to_str()` 保留为 `as_str()` 的兼容别名，
  `lib/core/CharStr.m.ct` 与 spec 三类型段/§4.70 明文标注「SH-150 旧拼写，新代码用
  `as_str()`，后续 MINOR 删除」；`char *.to_str()` 的现行写法改为 `char *.as_str()`，
  并同步 tutorial / guide / `lib/core/README`；模板 D035-2 提示与 `lang32_t` 期望改为
  `.as_str()`。
- **A3（SH-224 联动）**：`emit/EmitWriters.h.ct` 的语句/表达式两条 `char *` 占位路径改发
  `ct_Str_from_char_str((p))`（即 `CharStr::as_str` 映射），不再手拼
  `ct_str_view((p), ct_str_len((p)))`。红证 `59b061b77`（原 `550da14bf`，rebase 后重写；`test/ast/sh224_format_parts.sh`
  新增 A3 断言在旧编译器下 FAIL）；修复后该夹具 OK。
- **A5（spec）**：三类型段补 SH-150 理由（拥有方向隐式会架空借用视图契约，D-59）；
  修正 §4.76/§4.78 中「普通形参实参不转换」两处与 C8 冲突的表述（zh/en 同步）。
- **A2 文档残余**：`lib/core/README(.en).md` 中 `cstr()` 现行 API 说明改为
  `to_char_str(buf, cap)`；三类型表 CharStr 的 C 边界改为 `printf`（自身即 C 串）。
- **指标随批**：lang73-census（行数）、`docs/history/p88_metrics.md`（emitted_after
  194825 → 194817）；seed 重签 274789 行，`check-seed` 两轮逐字节 OK；charstr/libc/
  dogfood/type-cap/g0/g1/g6/g8/check-docs 绿；目标夹具 sh225_c56/c8、
  core_str_factories、p81_box、lang32_t、lang37、lang30/33/35 全绿。

## 复核（2026-12-25，checker-sh225-2）：绿

Checker（`checker-sh225-2`，D-60②）对 `1c978b489..3d720209c`（红 `59b061b77` →
修复 `3d720209c`）在当前树 `3d720209c` 独立重建 ct-ast 复核：**A1～A6 全部满足，
放行**。要点：

- A1：`CharStr.to_str()` 保留为 `as_str()` 兼容别名并在源码/spec/README/指南明文
  标注（REV 12-20 P2-1 的备选方案）；`Str::as_str` 仍删、`String::to_string` 仍
  深拷贝（C2 battle）；当前规范/README/tutorial/guide 无把它当现行 API 的写法；
  D035-2 提示与 `lang32_t` 已改 `.as_str()`。
- A2：`lib/core/README(.en).md` 的 `cstr()` 现行说明已改 `to_char_str(buf, cap)`；
  三类型表 CharStr 的 C 边界改为 `printf`；`to_char_str` cap 断言通过。
- A3：两条 `char *` 占位路径发 `ct_Str_from_char_str((p))`；红证可独立复现
  （`59b061b77` 的 seed 构建旧编译器跑夹具 FAIL，HEAD seed 跑 11/0）。
- A4：`check-seed` 两轮逐字节；完整 `check-all` 由 DEV 在 `3d720209c` 上跑绿
  （`.temp/wt-sh225/.temp/checkall.out`；checker 核对日志并独立跑目标夹具/棘轮/g1/g6/g8/docs）。
- A5：spec 三类型段有 SH-150 理由与参数位转换例外（章节引用已在本次 docs 修成
  §4.78）；`sh225_c8` 三类型直收通过。
- A6：沿用第 1 轮（v1.9.0 tag/版本/CHANGELOG）。
- 非阻断事实：`sh224_format_parts.sh` 未接 check-all；`v1.9.0` tag 早于本轮修正；
  完整 check-all 未由 checker 独立重跑（仅核对日志）。均不影响 A1～A6。

## 最终复核（checker-sh225-2，2026-12-27）—— 通过，verified

code HEAD `1de36700d`（复核起点 main `d7c27ea13`；此后 main 仅追加其他卡 docs/issues 与
check-ledger，源码未变）独立复验：A1～A6 仍成立，无硬缺口。

- A1/A2/A3：`CharStr.to_str()` 仍为 `as_str()` 兼容别名并在源码/spec/README/指南标明；
  `Str::as_str` 仍删、`String::to_string` 仍深拷贝；`EmitWriters` 两条 `char *` 占位仍发
  `ct_Str_from_char_str`；三类型表 CharStr 的 C 边界仍为 `printf`；目标夹具
  `sh224_format_parts`、`sh225_c56`、`sh225_c8`、`core_str_factories`、`p81_box`、
  `lang32_t`、`lang30/33/35/37` 全绿。
- A4：当前冻结 seed（128 .c + 130 .h；281995 行／`.c` 199938）重建 ct-ast；
  `check-seed` 两轮逐字节；`p88_metrics` 9 passed（emitted C 49119→199938）；
  charstr/libc/dogfood/type-cap/g1/g6/g8/check-docs 全绿；code HEAD `1de36700d` 的
  in-repo `check-all` 记录为 `OK (19 hard gates green)`（gate 8 1916/0/6）。
- A5：三类型段的 SH-150 理由、拥有方向显式、参数位借用转换仍在；§4.76 两处例外已引
  §4.78（zh/en）；`sh225_c8` 三类型直收通过。
- A6：沿用 v1.9.0（tag `32883685e`、CHANGELOG v1.9.0、CTC_VERSION 1.9.0）。
- 窗口/D-64：卡面窗口为立卡时原排期（最早 02-04）；D-64
  （`docs/planning/task-dispatch-2026-12-13.md:61` ⑧）已记本卡 12-20～22 完成并明确
  SH-224/225/199/200 账面收口（翻 verified）随批清；故本次翻 verified。D-61 不适用。
- 观察（非验收）：本轮独立 full `check-all` 一次在 gate 8 的 LANG-72 try-owning 用例
  偶发失败（1915 passed/1 failed/6 skipped）；该夹具单跑 3/3 绿，失败点与 SH-225 无关，
  其余 18 门绿。`sh224_format_parts.sh` 仍未接 check-all（前轮已记）。
