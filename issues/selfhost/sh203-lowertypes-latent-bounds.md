# SH-203 · `LowerTypes` 三处潜在越界（当前被 `nitem < 64` 掩蔽）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/lir/LowerTypes.h.ct` |
| 严重度 | P2（latent：边界解除即触发；write-then-advance 反模式家族，SH-196 之外的又一处） |
| 状态 | verified |
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-07（248 文件反模式全量扫查：59 处 offset-snprintf，经典型仅 SH-196 两处） |

## 现象

一处函数内三个缺陷（LowerTypes.h.ct:874-898）：

1. `:874` 预算把 `(e0 - fs)` 计一次，但 `t + fs` **写两次**（memcpy + snprintf），且
   `used += snprintf(...)` 无返回值检查；
2. `:883` `pl = strlen(prefix) + 10`，实际 `"ct_%s_retain(&"` 静态 12 字节，少留 2 字节；
3. `:896-898` 追加 `" }"` + NUL 共 3 字节，前置检查只保证剩 1 字节。

当前被 `LowerTypes.c:1806`（`nitem >= 64` 提前返回）与 `cap = 3*len + 4096` 掩蔽。

## 修复方向

- 预算改 `2*(e0-fs)`；`+10` → `+12`；`used + 3 >= cap` 前置检查；
- 统一检查 `snprintf` 返回值 `< 0 || >= cap - used`。

## 验收

- 压制解除负例：临时放宽 `nitem < 64`，`nf=140..180` 结构体过 ASan 无越界；
- 恢复掩蔽后 seed 两轮逐字节；`check-all` 绿；独立 PATCH。

## 开工准备：静态核对已证实，运行时红证**未取得**（2026-12-16，D-28 提前窗）

**未改工作树源码**。本段如实分列「证实的」与「未证实的」，不把推断写成结论。

### 1 已证实：三处算术缺陷逐条成立

对 `LowerTypes.h.ct` 的 `lw_rewrite_struct_init`（`:709`）逐点核对：

| # | 位置 | 事实 |
| --- | --- | --- |
| 1 | `:874` | 预算 `used + ll + (e0-fs) + 64 >= cap` 只计一次 `t+fs`，但 `:877` memcpy 与 `:879` snprintf 各写一次；`used += snprintf(...)` 也未查返回值 |
| 2 | `:883` | `pl = strlen(prefix) + 10`；实测模板 `ct_%s_retain(&` 的**非可变部分为 12 字节**，故少留 **2 字节** |
| 3 | `:896-898` | 追加 `" }"` + NUL 共 **3 字节**，前置检查只保证 1 字节，少留 **2 字节** |

算术已用脚本核对（`template='ct_%s_retain(&'` → `literal bytes: 12`）。

### 2 **未证实：运行时越界未复现**

按验收「临时放宽 `nitem < 64`，`nf=140..180` 结构体过 ASan」，在 `git archive HEAD`
的副本上尝试，**未取得 ASan 越界报告**。尝试与发现：

- 放宽 `nitem >= 64` 两处 → 用种子编译放宽版 → ASan 构建 → 喂 64/65/100/180 字段用例；
  **`nitem` 恰在 64/65 处切换**（n=64 进 rewrite，n=65 不进），但放宽后仍不进；
- 查到 `MAX_FIELDS = 64` 存在**两处独立定义**：`symbols/Limits.h.ct:53` 与
  `grammar/Parser.h.ct:55`（后者是解析器实际使用的）；两处都放宽后仍不进 rewrite；
- 说明还有**第三个闸**未定位。两处掩蔽在源码中的实际位置是
  `LowerTypes.h.ct:751` 与 `:759`（`if (nitem >= 64) return 0;`）——卡内写的
  「`LowerTypes.c:1806`」是**生成 C 的行号**，与源码行号不同（同 SH-205 的行号教训）。

### 3 结论与建议（交 REV/REQ）

- **静态缺陷成立**（三处算术），修法明确：预算改为按两次写入计、`+10`→`+12`、
  尾部检查 `+1`→`+3`；
- **运行时红证缺口未闭合**：验收要求「解除掩蔽后 ASan 无越界」，但本会话未能构造出
  触发路径。第 2 节的「第三闸」需先定位，否则无法证明修复真的消除了越界；
- 建议：本条**不按「红证已具」推进实现**，先补定位第三闸（可能还有其它字段数上限），
  再按 T-7 走红→绿。这属于需要 REQ/ARCH 裁量的取证路径问题。

顺带登记（不另立卡，供 REQ 判断是否立案）：`MAX_FIELDS` 在 `Limits.h.ct` 与
`Parser.h.ct` **各定义一次且值相同**，改一处不生效——这是两处 64 闸未被同时发现的根因。

### 4 第三闸已定位：`LowerTypes.h.ct:720` 的**硬编码 64**

上一节说「还有第三个闸未定位」。本轮已定位：

```console
$ sed -n '718,721p' selfhost/ct-ast/lir/LowerTypes.h.ct
    if (!t || len < 2 || t[0] != '{' || t[len - 1] != '}') return t;
    if (!self->lw_spelling_struct_row( type, &s)) return t;
    if (s->nfields <= 0 || s->nfields > 64) return t;      <-- 此处
    nitem = 0;
```

**它是字面量 `64`，不是 `MAX_FIELDS` 宏**——因此放宽 `symbols/Limits.h.ct:53` 或
`grammar/Parser.h.ct:55` 的宏**都不会**改变这里的行为。这是「改宏无效」的真正原因。

闸门顺序（由上到下，任一命中即返回原文本 `t`）：

| 序 | 位置 | 条件 |
| --- | --- | --- |
| 1 | `:720` | `s->nfields > 64`（**硬编码字面量**）|
| 2 | `:763` | `s->nfields < nitem` |
| 3 | `:836` | `!changed`（无 owned 字段则不进重写）|
| 4 | `:751` / `:759` | `nitem >= 64`（两处）|

**它同时解释了卡内 `nf=140..180` 的口径**：想触发越界必须先越过 `:720`，
因此验收写的是「**临时放宽 `nitem < 64`**」——但实际必须放宽的是**四处**，
其中 `:721` 是最外层、最容易被漏掉的一处。

**仍未能构造越界**：本轮在归档副本上把 `:720`、两处 `nitem`、`starts/ends[64]→[512]`
全部放宽、并以 ASan 构建后，150/180 字段用例仍**未**报越界；插桩显示进入函数后
在 `:788`/`:791` 一带返回（「noEq / noField」路径），未抵达重写循环。
即**越界触发还需要构造满足全部前置的初始化形态**（字段名精确匹配、带 `=`、
无 `[` 下标项等）。

**结论**：闸门拓扑已完全查清（本轮成果），但**能触发越界的用例仍未造出**。
后续只需按上表构造一个同时越过四闸、且走上重写循环的用例即可，属机械工作；
建议在同一张卡里接续，不必另立。

## 红证取得（DEV，2026-12-17，D-28 提前窗续）

**结论**：通过「压制解除」在受控副本上取得**运行时 ASan 红证**；
`lw_rewrite_struct_init` 的 `snprintf` 未检查返回值 + 尾部未检查 → heap-buffer-overflow。

### 副本改动（不改工作树；基线 `02cb64cb4`）

`git archive 02cb64cb4` → `.temp/sh203`，只改 `lir/LowerTypes.h.ct` 的四处掩蔽：

| 位置 | 原 | 放宽后 |
| --- | --- | --- |
| 六个局部数组 | `[64]` | `[512]` |
| `s->nfields` 闸 | `> 64` | `> 512` |
| 两处 `nitem >= 64` | 64 | 512 |

### 探针（180 字段，`len = 804`，`cap = 3*len + 4096 = 6508`）

```python
n = 180
fields = "\n".join("    String f%d;" % i for i in range(n))
items = ", ".join(['"x"'] * 148 + ['"' + 'a' * 58 + '"'])   # 148 短 + 1 长(60)
open("probe180.ct", "w").write(
    "struct Big {\n%s\n}\n\nint main(void) {\n    struct Big b = { %s };\n    return 0;\n}\n"
    % (fields, items))
```

（148 个短字面量把 `used` 推到 6364；长字面量 L=60 时守卫
`used + 13 + L + 64 = 6501 < cap 6508` 通过，但 `snprintf` 需要 `L+22`
而剩余只有 71，**截断并返回 82** → `used` 到 6519，尾部再写 → 越界。）

### ASan 原文（关键行）

```console
$ ./bb/ctasan build --emit-c -o /tmp/probeout2 /tmp/probe180.ct
==1781==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x623000005279 ...
WRITE of size 1 at 0x623000005279 thread T0
    #0 ... ct_lir_LowerSession_lw_rewrite_struct_init LowerTypes.h.ct:2011
    #1 ... lw_stmt_decl LowerStmt.h.ct:1045
...
0x623000005279 is located 13 bytes after 6508-byte region [0x623000003900,0x62300000526c)
allocated by thread T0 here:
    #0 ... malloc
    #1 ... ct_lir_LowerSession_lw_rewrite_struct_init LowerTypes.h.ct:1928
rc=134
```

**6508 正是 `cap = 3*804 + 4096`**——区域大小与静态推算逐字节对上。
（ASan 打印的生成 C 行号 2011/1928 与源行 709 不同，是生成 C 的行号口径。）

### 修复后对照（同副本加修复）

应用本次修复后重编 ASan：**同一探针 `rc=0`，无 AddressSanitizer 报告**。

## 处置（DEV，2026-12-17）

`lir/LowerTypes.h.ct` 的 `lw_rewrite_struct_init`：

- litmode 预算按**两次**写入计（`2*(e0-fs) + 32`），并检查 `snprintf` 返回值
  `< 0 || >= rem`；
- retmode `+10` → `+12`（按实际 `ct_%s_retain(&` 的固定 12 字节），同样检查返回；
- 尾部 `" }"`+NUL 前补 `used + 3 >= cap`；
- 所有这些早退改经 `bail` 标志集中 `free`（避免新增 `free` 调用，`libc` 棘轮保持）。

**关于第②条**：复算后发现原 guard `pl = prefix+10` 再加 `+3` 恰好覆盖了
`ct_%s_retain(&`（12）+ `)`（1）；「少留 2 字节」在单次 item 上并不成立。
真正的缺口是 **#1 的 snprintf 截断**（红证命中）与 **#3 的尾部无检查**。
本次仍把 `+10` 提到 `+12`（更保守）并统一检查返回。

**回归**：check-seed 两轮逐字节；`p88_metrics` 9/9、goldens 33/33 + 4/4；
libc 棘轮 OK（free 536 ≤ 540）；type cap OK；g0/g1/g6/g8、docs 通过。

**全量门禁**：修复提交 `eeeafb2ac` 后 `selfhost/check-all.sh` → **OK (15 hard gates green)**。

## REV 复核签收（2026-12-18 窗，D-43）

- **红证合规**（battle `t7-red-evidence-1` / T-7 先红后绿）：受控副本（基线 `02cb64cb4`）四处掩蔽放宽 → 180 字段探针 ASan `heap-buffer-overflow`（WRITE of size 1，区域 6508 = `3*804+4096` 静态推算逐字节一致，`rc=134`）；修复后同探针 `rc=0`。红证在修复 commit 之前入卡 ✓。
- **验收逐条**：压制解除负例（比卡面 `nf=140..180` 口径更强，180 字段实取）✓；恢复掩蔽后 seed 两轮逐字节 ✓；`check-all` 15 门绿 ✓；独立 PATCH（`eeeafb2ac`）✓。
- **第②条复算修正认可**：原「少留 2 字节」判据在单 item 上不成立，真缺口为 #1 snprintf 截断 + #3 尾部无检查；保守化 `+12` 处理认可。
- **附带发现处置**：`MAX_FIELDS` 双定义（`Limits.h.ct:53` / `Parser.h.ct:55` 值相同）与 `:720` 硬编码字面量 64 —— **不另立卡**；段 0 已交付的 `:720` 行号口径教训已入 SH-205 同款教训链，字面量闸若未来再掩蔽新缺陷由 pass-4 审计统一扫（不占窗）。
- **版本动作**：按 V-3/D-20④，修复已入库但 CHANGELOG/tag 未落——随 M1 批收口（12-25～01-02）由 DEV 补发版动作，与 SH-155/165/217 同批取号（见 D-43）。
- 签收：REV（`review-p42` 席位，2026-12-18）。
