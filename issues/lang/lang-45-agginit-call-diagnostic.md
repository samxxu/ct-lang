# LANG-45 · 聚合初始化内方法调用载荷 Ct 级诊断（REQ-AGGINIT a 档）

| 项 | 值 |
| --- | --- |
| 模块 | `frontend/parse`（聚合初始化改写）+ spec §4.51 |
| 定性 | 诊断质量改进（U1 的 a 档最小替代面；b 档完整修复归 v1.3） |
| 严重度 | **Low**（非行为回归——该形态本来就编译失败；仅是把 clang 级裸错升级为 Ct 级可读诊断） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d6a59781` |
| 锚点 | 2026-12-01，所有者裁定「把 REQ-AGGINIT 的 a 档方案也拉进 v1.2」 |
| 依据 | [REQ-AGGINIT](../../docs/planning/requirements-pool.md) a 档；[LANG-43 U1](lang-43-option-result-payload-autodrop.md) §5.8/§6.3；[SH-80 复核报告](../../docs/reviews/2026-11-23-sh80-self-build-rev.md) §2（red 探针链可直接复用）；spec §4.51 例外句 |
| 状态 | open |
| 进度 | REQ 已立案（2026-12-01）；红证探针已实测（见 §1.6 前后对照）；待 DEV |
| 负责人 | DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-E**（单卡批，规模小）；p85/p88/bootstrap 重钉与 D1 dist 在 v1.2 最终树统一 |
| 关联 | [REQ-AGGINIT](../../docs/planning/requirements-pool.md)；[LANG-43 U1](lang-43-option-result-payload-autodrop.md)；[SH-80 报告](../../docs/reviews/2026-11-23-sh80-self-build-rev.md)（同族形态复核） |

## 1 问题

### 1.1 现象

```ct
String s = "hello";
Option<String> o = {1, s.to_string()};   // 聚合初始化内调用 .to_string()
```

当前编译错误（SH-80 red5、U1 基线复跑同错）：

```
error: member reference base type 'char *' is not a structure or union
```

这是 **clang 层报的错**——Ct 前端看到 `.to_string()` 调用点在聚合初始化内，
识别 `s` 的类型为 `char *`（实为 `String`），没有触发类型改写，直接把
未展开的 `s.to_string()` 喂给 clang。

### 1.2 性质

**不是行为回归**——该形态在 LANG-43 之前就编译失败（既有前端边界，
REV §8.1 在基线 `db766692` 复跑同错）。spec §4.51 已补例外句说明。

### 1.3 用户痛感

1. **错误消息无任何 Ct 语义引导**：用户看到 clang 的 C 类型错误，不知道
   是语言边界还是自己的类型错误；
2. **绕行写法不直觉**：正确形态是工厂 + 字段写入
   （`Option_String_none()` + `o.value = s.to_string(); o.has = 1;`），
   但错误消息完全没暗示；
3. **同族形态遍布**：`Vec<T>` 的 `push({…, call})`、`Map<K,V>` 的 `insert({…, call})`
   只要字段位出现方法调用就有同问题。

### 1.4 现有 spec 口径

spec §4.51「值载荷自动释放」段已加例外句（LANG-43 U1 处置）：
聚合初始化内的方法调用载荷不经前端改写，是既有前端边界。

### 1.5 同族形态实测（SH-80 报告 §2）

| 形态 | 结果 |
| --- | --- |
| `Option<String> o = {1, s.to_string()};` | clang `member reference base type 'char *'` |
| `Vec<int> v; v.push(make());`（make 返回 struct） | 类型检查失败 `member reference base type 'char *'` |
| `struct P { int x; }; P p = {foo()};` | 正常（标量字段方法调用不触发） |

### 1.6 前后对照（红→绿目标）

**当前（红）**：

```console
$ cat repro.ct
String s = "hi";
Option<String> o = {1, s.to_string()};

$ ct build repro.ct
error: member reference base type 'char *' is not a structure or union
```

**a 档目标（绿）**：

```console
$ ct build repro.ct
repro.ct:2: error: method call '.to_string()' inside aggregate initializer
  is not yet supported (D-034-3a); write the payload via the factory + field
  assignment form, or see language-spec §4.51.
```

关键变化：
1. **Ct 级诊断**（不再裸抛 clang 错误）；
2. **指向规范章节**（§4.51）；
3. **给出绕行形态提示**（工厂+字段写入）。

## 2 方案（a 档最小面）

- **触发位置**：`frontend/parse/Expr.h.ct` 的聚合初始化改写入口——识别字段位
  出现方法调用（`EXPR_CALL` 且 receiver 为 struct 类型字段）时**拒绝展开**；
- **诊断格式**：`{file}:{line}: error: method call '.{name}()' inside aggregate
  initializer is not yet supported (D-034-3a); write the payload via the factory +
  field assignment form, or see language-spec §4.51.`
- **诊断码**：复用 SH-80 报告 §2 建议的 **D-034-3a**（`codes.md` 已登记；
  若未登记需补）；
- **不改行为**：该形态仍然失败，只是错误消息可读；
- **负例夹具**：`test/ast/lang45_agginit_call_diag.sh`，覆盖：
  - `Option<String> o = {1, s.to_string()};` → Ct 级错误（非 clang 错）；
  - `Vec<P> v; v.push({foo()});`（P 是 struct）→ 同诊断；
  - `struct P { int x; }; P p = {foo()};`（标量字段）→ 正常编译（不误伤）。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | 聚合初始化内方法调用载荷（struct 字段位）→ Ct 级诊断，文案含「D-034-3a」「§4.51」「factory + field assignment」 |
| J2 | 标量字段位方法调用不受影响（负例：`struct P { int x; }; P p = {foo()};` 编译通过） |
| J3 | 诊断格式符合 `codes.md` D-034-3a 定义（若 codes.md 未登记，DEV 需补） |
| J4 | 夹具 `lang45_agginit_call_diag.sh` 覆盖三形态（Option/Vec/标量） |
| J5 | 全门禁绿（`check-all` / `check-ast` / `check-seed` / `check-docs` / `g1`/`g6`/`g8`）；spec §4.51 例外句补充「诊断 D-034-3a 已上线」 |

## 4 顺序

1. DEV 红证：夹具先红（`lang45_agginit_call_diag.sh` 当前 clang 裸错）；
2. DEV 实施：聚合初始化改写入口拦截 struct 字段位方法调用 → Ct 级诊断；
3. spec §4.51 例外句补「诊断 D-034-3a」；`codes.md` 如未登记需补；
4. 门禁 + seed 两轮；p85/p88/bootstrap 重钉与 D1 dist 在 v1.2 最终树统一；
5. REV 复核 J1–J5 → EDITOR 签收。

## 5 边界与后续

- **本卡只修诊断**，不修行为——`{1, call}` 仍然编译失败；
- **b 档**（前端改写支持该形态）归 REQ-AGGINIT b / v1.3，需与 LANG-40 实参强制、
  LANG-43 值-local 登记三方联测；
- **同族形态**（Vec/Map 字段位方法调用）共享同一拦截入口，J4 夹具须覆盖。