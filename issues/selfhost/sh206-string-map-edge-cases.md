# SH-206 · `String` / `Map<String,V>` 边界缺陷（live 计数不对称 / 空指针键 / needle 守卫缺失）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core/String.h.ct` |
| 严重度 | P2（runtime 边界缺陷） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 511f7d077（红证）、ee9893fb4（修复）、ac072a78f（goldens 重钉，check-all 15 硬门禁绿）；REV 复核窗签收挂账。
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-10（lib/core 静态审计） |

## 现象

1. `Map<String,V>::at`（String.h.ct:493）拷贝 `k.ptr[j]` 未查 `k.ptr != 0`
   （对照 :470 查找循环有检查）；
2. `Map<String,V>` 直接分配/释放 `ct_str_hdr` 绕过 `ct_str_live_add`
   （:487/541/567/598）——键被提取并 `String::release()` 后 `ct_str_live_count()` 可能下溢；
3. `String::byte_index_of_from`（:631-642）缺 `needle.len < 0` 与
   `needle.ptr == NULL` 守卫（对照 `Str.shim.h:191-193` 有）。

## 修复方向

- `at` 加 `k.len > 0 && k.ptr == 0` 守卫；live 计数对称 `+1/-1`；补 needle 守卫。

## 验收

- 负例：空键提取 → release → `ct_str_live_count()` 不下溢；
- runtime 回归全绿；独立 PATCH。

## 开工调研（2026-12-17，D-28 提前窗）：三处**均非用户可触发**，定性改为防御性加固

按卡内三处逐条核实（源码对照 + 用例实测），**结论与卡的原始定性不同**：

### 1 `Map::at` 未查 `k.ptr`（`String.h.ct:493`）

- 事实成立：`:493` `nk.ptr[j] = k.ptr[j]` 无空检查，而 `:470` 查找循环有；
- **但 `ptr == 0 && len > 0` 在公开 API 下不可构造**：`ct_str_alloc`（`:88-91`）与
  `concat`（`:113-116`）在 `malloc` 失败时**同时**置 `ptr = 0` 与 `len = 0`；
  `release()`（`:296-302`）也是如此。实测用「已 release 的 `Str` 视图再 `put`」未触发
  ASan（借用视图仍指向原内存）；
- **定性**：纵深防御项，非用户可触发的空解引用。

### 2 `Map<String,V>` 直接分配/释放 `StrHdr`，绕过 `ct_str_live_add`（`:487/541/567/598`）

- 事实成立：`:487-489` 分配 `StrHdr` 后未 `ct_str_live_add(1)`，释放处（`:541` 等）
  也未对称 `-1`；对照 `:96`/`:121`（`+1`）与 `:298`（`-1`）；
- **但计数下溢同样不可达**：要触发须把 Map 键的 `StrHdr` 当作 `String` 释放，
  而这需要访问 `.ptr`——**编译器明确拒绝**
  （`grammar/Expr.h.ct:5666`：`'.ptr' is a raw implementation field`），
  仅内建层自身可用；
- 实测探针（`foreach` 取键、wrap 成 `String`、`release`）在 `:26` 被该硬错拦下；
  正常 put/remove/release 周期实测 `ct_str_live_count()` **恒为基线值**（`balanced=1`）；
- **定性**：内建层记账不对称，属卫生缺陷；对外**不可观测**。

### 3 `byte_index_of_from` 缺 `needle.len < 0` / `needle.ptr == NULL` 守卫（`:636-641`）

- 事实成立：对照 `Str.shim.h:191-193`（`!s || !needle`、`nlen < 0`）与 `:634-642` 无守卫；
- **但两条输入均不可构造**：`from < 0` 已在 `:633` 钳制（实测
  `byte_index_of_from(needle, -5)` → `0`，无异常）；`Str.len` 由库维护为 `>= 0`，
  用户无法置负；`ptr` 的空态与 `len == 0` 恒等（同第 1 条）；
- **定性**：防御性加固。

### 结论与建议（交 REQ/REV）

三处**代码事实均成立**，但**都不是用户可触发的缺陷**——这解释了为何卡内「验收」写不出
可失败的负例：不存在能失败的输入。

**建议**：按 **P3 卫生加固**处理，不作为 P2 缺陷：
- 若仍要做，属纯防御性改动，按 AGENTS §6.6 T-7 的 `no-test: <理由>` 路径
  （「输入不可构造」是正当理由），由 REV 签字；
- 若认为不值得做，可 `rejected` 或 `deferred`——**归 REQ/REV 裁定**，DEV 不自行降级。

**本会话未提交任何改动**（未改源码、未留夹具）。

## 红证（2026-12-18，T-7；按 D-43 的受控红证口径）

先前「三处均非用户可触发」的结论**不再成立**：公开构造 `ct_str_view(0, 5)`
（`Str.ptr == 0, len == 5`）与 `ct_str_view("x", -1)` 可直接构造非法句柄，
绕过了「空态与 `len == 0` 恒等」的前提。

**baseline**：`602f56c9d`（修复前）。夹具：
- `test/ast/sh206_str_map_edges/prog.ct`：`Map::at` / `Map::put` /
  `String::byte_index_of_from` 用非法 `Str` 触发（空指针与负长度）；
- `test/ast/sh206_map_live/prog.ct`：空键提取 → retain → remove → release。

```console
$ TMPDIR=/tmp/sh206testtmp sh test/ast/sh206_string_map_edges.sh <ct-ast>
test/ast/sh206_string_map_edges.sh: line 22: ... Segmentation fault: 11 ...
FAIL sh206: str-map-edges: the fixture crashed or did not finish

FAIL sh206: map-live: expected 'live=0'
  live=-1
sh206: 0 passed, 2 failed
```

逐项探针（同一 baseline，公开 API）：
- `Map::at(ct_str_view(0, 5))` → 段错误，`rc=139`；
- `Map::put(ct_str_view(0, 5), 1)` → 在同一复制点（`put` 也会拷贝 `k.ptr`）；
- `String::byte_index_of_from(ct_str_view(0, 5), 0)` → 段错误，`rc=139`；
- `forEach` 键 `retain` → `remove` → `release`：`base=0` → `after_release=-1`
  （`ct_str_live_count()` 下溢）。

红证 fixture/脚本与本节为 `test(ast): SH-206 红` 提交；修复提交随后。

## 处置（DEV，2026-12-18）

修复 `lib/core/String.h.ct`：

1. `Map::at` / `Map::put` 在入口拒绝 `k.len < 0 || (k.len > 0 && k.ptr == 0)`；
2. `String::byte_index_of_from` 增加 `needle.len < 0 || needle.ptr == 0` 返回 -1；
3. Map 的键 StrHdr 分配与此前遗漏的 `ct_str_live_add(1)` / 释放路径的
   `ct_str_live_add(-1)` 对齐（`at`/`put` 的分配、`put` 覆盖旧键、`remove`/
   `clear`/`release` 的最后一个引用释放）。`ct_str_live_add` 提为 `pub`
   （Map 泛型实例会生成到其它单元，需外部链接），并在字符串单元顶部以
   `#ct-raw` 非 static 原型兜住同单元内的生成顺序。

新增回归（红证提交已含）：
- `test/ast/sh206_str_map_edges`：at/put/byte_index_of_from 空针与负长度；
- `test/ast/sh206_map_live`：retain → remove → release 后 live 回到基线；
- 脚本 `test/ast/sh206_string_map_edges.sh`，修复后 **2/2**；既有 `p47_map`
  **0 failure**；`check-seed` 两轮逐字节。

版本动作：按 D-43 的打包节奏随 M1 批归置；卡状态保持 `open`，待 REV 复核。

**全量门禁**：修复 + 预期/golden 重钉提交 `ac072a78f` 后
`selfhost/check-all.sh` → **OK (15 hard gates green)**。
