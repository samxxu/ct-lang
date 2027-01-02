---
phase-id: v0-PH-52
version-minor: 52
---

# Phase 52 — 自定义类型下标 `[]`（REQ-L1，方案 A，只主张单层字符串键）

> **状态：完成（2026-11-15；v0.52.0；S1–S5 全绿）**
> **归属**：本仓库维护规格与判据；实现由外部 harness 交付（[手册](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-handoff.md)）。
> **基线**：本卡最后一次提交；起点为 v0-PH-51 收口提交（连写验收依赖 51）。
> **规模**：250–470 行。
> **版本**：`v0.52.0`（若采纳 U-4 A）。
> **依据**：[custom-index-protocol.md](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/custom-index-protocol.md) 的 `RL1-*`；**不引** `phase40-draft.md` / `E40-*`。

## 0 一句话目标

让 `obj["k"]` / `obj["k"] = v` 在用户类型上按固有 `get`/`set` 展开（方案 A：名 + 参数个数），并且**只主张单层、只主张可读字符串键**。

## 1 本卡做 / 本卡不做

| 做 | 不做 |
| --- | --- |
| 读形态 `obj[k]` → `obj.get(k)`；写形态语句 `obj[k]=v` → `obj.set(k,v)` | 方案 B（按参数类型选 `get`） |
| 九条诊断 L52-1–L52-9 + L52-10（`get` 跨单元私有） | 指针接收者进协议（`p[k]` 保持 C 语义） |
| C 数组/指针/`Vec`/`Map` 透传零变化 | `x[k].field = v`、`x[k].m()` —— 仍落 `cc`，列范围外 |
| 单层字符串键验收（`v["k"]`） | **`v[0]` 不主张、不验收、不诊断**（已知洞，D52-6） |
| 数字下标若 `get` 参数为 `char*` → 静默空，文档禁止 | 其他运算符重载 |

## 2 前置依赖

v0-PH-34（固有 `impl`）、v0-PH-31（`Vec`/`Map` 下标糖与写保护）、v0-PH-51（连写验收）。

## 3 现状（实测）

```sh
mkdir -p /tmp/p52 && cd /tmp/p52
# ci.ct: struct X { int n; } + int get(char *k)
"$work/ct-ast" ci.ct -o ci.c ; echo "ct=$?"      # 0（原样发射 C 下标）
cc -std=c99 -c ci.c -o ci.o                      # 1
# x[0]   -> subscripted value is not an array, pointer, or vector
# x["k"] -> array subscript is not an integer
```

**`v[0]` 的实测事实（裁决席）**：方案 A 下 `v[0]` 会展开成 `get(0)`；`0` 是空指针常量，
`cc -Wall -Wextra` 零告警；`Map<char*,V>::get` 有 `if (k == 0) return 0;`，故**静默返回空**，rc=0。
→ 数字下标不是「会硬错」，而是**静默空值**，本卡不主张它。

代码锚点（已更新）：守卫 `Expr.h.ct:3867-3883`；`[` 后缀 `Expr.h.ct:4083-4162`；实例查找
`ct_inst_find`（不是 `ct_impl_inst`）；发射 `Emitter.h.ct` 的 `N_MCALL` 分支。

## 4 修法方向

| 点 | 位置 | 改法 |
| --- | --- | --- |
| 下标守卫 | `Expr.h.ct:3867-3883` | 用户类型分支进入协议查找，不再直接放行 C 下标 |
| `[` 后缀 | `Expr.h.ct:4083-4162` | 读/写形态分流；写只收语句 + 左值接收者 |
| 实例查找 | `ct_inst_find` | 泛型实例按 `ct_inst_find` 还原类型名 |
| 协议匹配 | 新增小函数 | 名 + 参数个数 + 非 `static`；**不看参数类型**（D52-2） |
| 跨单元可见性 | 同处 | `get`/`set` 在定义单元私有、消费单元不可见 → L52-10 |

**D52-2（冻结）**：方案 A；同类型不能同时有 `get(char*)` 与 `get(int)`。
**D52-5（冻结）**：缺协议一律硬错，**不回退 C 下标**。
**D52-6（冻结，已知洞）**：数字下标会展开成 `get(0)` 并静默返回空（若 `get` 接受 `char*`）。
文档必须写「JSON 数字下标用 `get_idx`，禁止写 `v[0]`」；本卡不修此洞。
后续需求已登记为 [REQ-JSACCESS-1](../../planning/requirements-pool.md)：它是「JS 风格访问」长期目标的组成部分，
**不得砍掉、不占相号**，等语言特性更新完成后完整实现。

## 5 任务切分

| 切片 | 内容 | 出口 |
| --- | --- | --- |
| S0 | 核对三处锚点、`static_ctype` 覆盖、`ct_inst_find`；复跑红证 | 无提交 |
| S1 | 红证：`x["k"]` 落 `cc`；`x[0]` 记录静默空 | `test: v0-PH-52 红` |
| S2 | 读形态 + L52-1/L52-3/L52-5/L52-10 | ≤150 行 |
| S3 | 写形态 + L52-2/L52-4/L52-6–L52-9 | ≤150 行 |
| S4 | C 透传 + `Vec`/`Map` 零变化 + D52-6 文档句 | 夹具与文档 |
| S5 | 收口 | §6 |

## 6 验收判据

| ID | 命令 / 比对 | 通过条件 | 失败条件 |
| --- | --- | --- | --- |
| E52-1 | `p52_read`：`X x; x["k"]` 运行输出 `cmp` | rc=0 且 `cmp` rc=0 | 落 `cc` 或值错 |
| E52-2 | `p52_generic`：`Box<int>` 实例同样展开，生成 C 无模板名残留 | `grep` 零命中 | 残留 `Box_int_get` 之外的模板名 |
| E52-3 | `p52_write`：`x["k"] = 9;` 后读回 9 | 输出 `9` | 编译失败或值错 |
| E52-4 | `p52_errors.sh`：九条负例的 `file:line:col` 与文案逐字表 | 全命中 | 任一条不符 |
| E52-5 | `p52_c_passthrough`：C 数组/`int*`/`struct X*` 产物快照 `cmp` | rc=0 | 任一 diff |
| E52-6 | `p52_visibility`：`get` 跨单元私有 → rc=1、文案 L52-10 | 命中 | 放行 |
| E52-7 | `p52_str_only`：`v["k"]` 编译运行；**`v[0]` 不在本表** | 输出 `cmp` | 把 `v[0]` 当成功用例 |
| E52-8 | `check-goldens.sh` fixpoint + `check-ast.sh` self-hosting | rc=0 | 任一失败 |
| E52-9 | `bash selfhost/check-all.sh` | 11 green | 任一失败 |

## 7 范围外归属

| 项 | 归属 |
| --- | --- |
| `v[0]` 数字下标（静默空） | D52-6；后续需求 [REQ-JSACCESS-1](../../planning/requirements-pool.md)（参数类型匹配，不占相号） |
| `p[k]` 指针接收者 | 不做（C 指针算术） |
| 连写 `v["a"]["b"]` | 包层 `JsonRef` |
| `x[k].field = v` / `x[k].m()` | 仍落 `cc`；另案 |
| 安全 B（参数类型匹配） | 另立相（U-1 C） |

## 8 风险与回滚

| 风险 | 信号 | 回滚 |
| --- | --- | --- |
| 验收里出现 `v[0]` | 评审/包方按数字下标排期 | 回滚 S4；按 D52-6 只主张字符串键 |
| 不可解析接收者回退 C 下标 | 生成 C 含原样 `[` | 回滚 S2；按 D52-5 硬错 |
| 右值接收者写入丢失 | `make()[0]=1` 通过 | 回滚 S3；L52-8 必须命中 |
| 泛型名还原失败 | 文案出现 `Box_int` | 回滚；用 `ct_inst_find` |
| golden 漂移 | `check-goldens` 红 | 逐字节核对后重生成；否则回滚 |

### 9 收口记录（2026-11-15）

| 项 | 结果 |
| --- | --- |
| E52-1 | `p52_read` 字符串键展开 get，运行匹配 |
| E52-2 | 泛型实例 `Box<int>` 展开，无模板名残留 |
| E52-3 | `p52_write` 语句写形态展开 set，读回 9 |
| E52-4 | 九条诊断夹具命中；另有 L52-10 私有 get |
| E52-5 | C 数组/指针透传产物不变 |
| E52-6 | 跨单元私有 get → L52-10 |
| E52-7 | `p52_str_only` 通过；`v[0]` 按 D52-6 不主张 |
| E52-8/9 | check-ast 1420/0；check-all 11/11 |

tag/push：`v0.52.0` annotated tag 与分支自动 push。
