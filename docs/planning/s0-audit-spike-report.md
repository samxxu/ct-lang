# SOURCE-AUDIT S0 spike 报告（前置完成，12-17）

> 中文 · 对应 D-075 的 S0（排期 12-22～23）与 battle `s0-audit-json-schema`
> 交付物：`ct audit --json <unit>` 的**可运行形态** + 判定与数字

## 0 结论

**S0 的两半都已验证**，命令形态以 `tools/ct_audit.py` 交付：

```sh
python3 tools/ct_audit.py --unit selfhost/ct-ast/grammar/Parser.h.ct --ct ./ct
# -> {"schema":"ct.audit","schema_version":0,"unit":..., "structs":[...], "functions":[...],
#     "features":[{"fid":"F-44","feature":"字段级可见性","via":"PH-73"}]}
```

**为什么不是 `ct audit` 子命令**：加子命令要改 `Driver.h.ct` 并重签种子（`check-seed`
两轮逐字节），属编译器改动，不在 spike 的验证范围。包装层的作用是**证明契约可行**；
子命令化留给 12-22 窗口（见 §6）。

## 1 裁定要点（battle `s0-audit-json-schema`）

| # | 裁定 |
| --- | --- |
| 一 | 输出必须来自源码，不得读 `coverage.tsv` |
| 二 | S0 必须**演示一次** F 编号与代码的关联（F-44） |
| 三 | schema 最终形态归 S1；S0 只证明可行（当前 `schema_version: 0` 是草案） |
| 四 | 验收三条：合法 JSON / 输出随源码变 / 至少一个可人工核对为真的 F 关联 |

## 2 混合方案（实测得出结论）

| 事实 | 来源 |
| --- | --- |
| struct / enum / function | `--emit-model`（已有，结构完整） |
| **字段可见性** | **扫源码**（模型恒 `unknown`） |
| F 编号关联 | 扫源码里的 `PH-nn` / `LANG-nn` 标签 |

**模型不采集字段可见性**（`pub` 与私有都报 `unknown`），这是硬事实，
所以 S0 不是「复用模型」，而是「模型 + 一块源码扫描」。

## 3 覆盖率数字（S1 必须知道）

| 视角 | 数字 | 含义 |
| --- | --- | --- |
| F 编号侧 | **9/57 = 16%** | 多少 F 编号能找出对应文件 |
| 单元侧 | **72/131 = 55%** | 多少 `.ct` 文件带 phase 编号注释 |

- 三条 join 路径测过：phase 编号 **16%**；feature 关键词对代码符号 **0%**；
  夹具路径对代码路径无结构对应。
- **`feature_usage` 的粒度是 unit 级**（`selfhost-source-audit-gate.md:83`
  「按 unit 统计」）——所以单元侧的 55% 是真正相关的数字，
  但「哪个特性用在哪里」仍只有 16%。
- **空 `features` 的意思是「关联不到」，不是「未使用」。** S1 不能反着读。

## 4 顺带发现（已登记）

- **SH-222**：`--emit-model` 三处缺陷——`-` 与 `cc` 命令混流、字段可见性恒 unknown、
  跨单元类型的 `loc.file` 归到入口文件。
- **扫描器踩过**：指针字段（`const char *name;`）第一版被漏掉，修后字段数
  1171 → 1692（+521）；`impl` 不会被误判为 struct。
- **`--emit-model` 导出的单元是最后一个输入**（`Module.h.ct` 的
  `want = r->inputs[r->ninput-1]`），并且要 `--emit-c -o <dir>` 才不碰 C 编译阶段。
  这些都要 oracle 才摸出来，已写进 `tools/ct_audit.py`。

## 5 回归

`test/audit/ct_audit.sh <ct>`：

```console
ok   Field.type.ct: 7 fields, private, F-44 linked
ok   Parser.h.ct: a document with structs and functions
ok   a missing unit: rc=1, empty stdout
ct_audit: 3 passed, 0 failed
```

## 6 12-22 窗口剩下的活

1. **把 `ct audit` 做成子命令**（或 REQ 认可包装层即 S0 交付）；
2. **schema v1 的形状**（S1 定）——当前 `schema_version: 0` 的草案是：
   `unit` / `compiler` / `structs[{struct, model_name, fields[{name,type,public,visibility}]}]`
   / `enums` / `functions` / `features[{fid, feature, via}]`；
3. **SH-222 的修复**（模型修好后，`ct_audit` 可以不再依赖扫描器）；
4. **覆盖率 16% 的应对**：S1 若要求每条 fact 带 F 编号，需要新增标注机制
   （如 `/* @fid F-44 */`）。

- 报告：DEV（2026-12-17）
