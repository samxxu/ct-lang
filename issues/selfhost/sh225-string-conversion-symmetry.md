# SH-225 · 字符串转换 API 对称化（`as_`/`to_` 约定 + CharStr 补成员 + 隐式转换分阶段）

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（Str/String/CharStr）+ map trait 发射通道 + 语言规范 |
| 类型 | API 设计对称化（USER 2026-12-19 裁定，语言层核心原则配套） |
| 严重度 | Medium（API break，MINOR 发版；非缺陷修复） |
| 状态 | open |
| 窗口 | 源码线批间空隙随批清（最早 **02-04**，与 SH-224 同批可并；硬依赖 SH-165 `Str.printf`/`String.printf` 删除收口——同一发射/库区域） |
| 来源 | 2026-12-19 USER 转换矩阵回顾 + 六条意见 + 隐式转换问询（本会话） |

## 核心原则（USER 定稿）

1. **命名约定**：`as_` = view（借用，零拷贝）；`to_` = 生成新 copy
2. **Str 一等公民**：API 形参统一 `Str`（接口/传递）；`String` = 拥有/存储；`CharStr` = C 互操作出口。Ct 代码**优先 CharStr 而非裸 `char *`**（同一类型 + map trait 视角，规范口径）
3. **隐式转换分阶段**：借用方向（→Str）参数位可隐式（随 LANG-62 生命周期规则，01-27～02-06 设计窗）；**拥有方向（`Str`→`String`/`CharStr`）永久显式**——隐式分配会架空 SH-150 所有权契约（C++ `string_view→string` 事故前车）

## 变更清单

| # | 动作 | 项 | 说明 |
| --- | --- | --- | --- |
| C1 | 删 | `Str::as_str()`（恒等，[Str.h.ct L150](../../lib/core/Str.h.ct#L150)） | 自己等于自己无意义；`as_str` 专名化给跨类型出视图 |
| C2 | 删 | `String::to_string()`（恒等，[String.h.ct L221](../../lib/core/String.h.ct#L221)） | 同上；**`String::as_str()`（L164 借用视图）保留** |
| C3 | 改 | `Str::cstr()` → **`to_char_str(char *buf, int cap)`**（栈缓冲形态） | caller 传缓冲（C 无法返回栈帧指针），返回写入长度、cap 不足 -1；`free(s.cstr())` 调用方负担消失 |
| C4 | 改 | `String::cstr()` → **`to_char_str(char *buf, int cap)`** | 与 C3 统一形态 |
| C5 | 增 | **`CharStr::as_str()`** | 视图：一次 strlen 构造 `{ptr, len}`；补齐三类型对称缺口；SH-224 的 `char *` 占位降层改走此成员 |
| C6 | 增 | **`CharStr::to_string()`** | 一跳 owning 拷贝，替代 `Str::from_char_str(p).to_string()` 两跳 |
| C7 | 规范 | language-spec 字符串章节加**最佳实践段**（三类型分工表 + `as_`/`to_` 约定 + 隐式转换分阶段规则 + 「优先 Str 形参 / CharStr 出口」口径） | 落点 §4.78 邻域；**随 SH-165 收口批一并落**（language-spec.md/README.en.md 有在途改动，不混提交） |

## 红证核实项（开工第一步）

- **R1**：map trait 方法**按值返回 struct**（`CharStr::as_str` 返 `struct Str`、`to_string` 返 `struct String`）的发射能力——探针先行；不支持则本卡升级为发射器扩展 + golden 重 pin（D-48①）
- **R2**：`Str::as_str()`/`String::to_string()` 内部调用点盘点（lib/core/selfhost/test）——红证清单先行，C1/C2 动手前归零

## 验收

| # | 判据 |
| --- | --- |
| A1 | 转换矩阵对称：三类型两两可达且 `as_`/`to_` 命名约定成立；恒等方法 0 残留（grep 门禁） |
| A2 | `to_char_str` 栈缓冲形态：调用点 0 处 `cstr()`-型 malloc 堆分配（探针 + 源码审查记录）；cap 不足路径有测试 |
| A3 | R1 探针绿证 + C5/C6 编译运行通过；SH-224 联动改写（`char *` 占位走 `CharStr::as_str`） |
| A4 | seed 两轮逐字节 + check-all 绿；golden 重 pin 按 D-48①；spec 最佳实践段（C7）随批落 |
| A5 | 隐式转换规则写入 spec：借用方向参数位（挂 LANG-62 前置标注）、拥有方向永久显式 + 理由（SH-150 架空风险） |

## 约束

- API break 走 MINOR 发版（CHANGELOG + tag + Release 三件套纪律 D-49②）
- 与 SH-224 同批时注意单写者串行：先 SH-225（API 面）后 SH-224（格式化发射），或按 REV 裁定合并实施
- 隐式转换第一阶段**不做任何隐式**——第二阶段规则必须以 LANG-62 生命周期设计产出为前置，不得先斩后奏
