# 破坏性语法变更弃用窗政策（LANG-63）

> 状态：proposed（2026-12-12 EDITOR 复核未签，缺口见 §7）。
> 适用：Ct 源语言语法、语义、ABI 的 breaking change。  
> 版本：维护工作，不 bump。

## 1 规则

### 1.1 标准弃用窗

破坏性变更必须：

1. 在 MINOR 引入新写法，同时保留旧写法；
2. 旧写法至少 **一个完整 MINOR** 可用；
3. 旧写法产生 warning，默认可见；
4. 下一个 **MAJOR** 才硬切；
5. CHANGELOG 标 breaking；
6. 提供迁移配方。

### 1.2 时序

```text
v1.8.0: 新写法 + 旧写法 warning
v1.9.0: 旧写法仍 warning
v2.0.0: 旧写法删除
```

MINOR 内不得直接删旧写法。

### 1.3 例外

只有以下情况可缩短：

- 安全漏洞；
- 编译器错误导致旧写法不可保留；
- 用户明确书面裁定。

例外必须有 decision：

```text
decision: D-<n>
reason:
scope:
signer: USER
expiry:
```

没有 decision 的硬切一律拒绝。

## 2 warning 语义

- 默认 `ct check`/`build` 输出 warning；
- `ct build/compile --deny-deprecated` 可把 deprecated 变红（已实现，见 [LANG-63 最小机制](../planning/lang63-implementation.md)）；
- warning 文本固定，含 `deprecated:` 前缀，便于迁移脚本匹配；
- 同一文件同一旧写法只报一次，避免刷屏；
- warning 只能通过 `--check-level=off` 关闭；该模式不得用于 release。

## 3 迁移配方

每个 breaking change 必须提供：

```text
旧写法:
新写法:
sed 配方（不能自动时写手工步骤）:
不能自动迁移的情况:
```

- 简单替换给 `sed`；
- 结构变化给手工迁移步骤；
- 配方必须可复跑、幂等；
- 迁移后旧 warning 清零。

## 4 测试

每个 breaking change 必须有：

- 旧写法 fixture：warning、仍可编译；
- 新写法 fixture：无 warning；
- 移除后 fixture：下一个 MAJOR 才红；
- `--check-level=error` 负例：旧写法红；
- CHANGELOG/迁移文档锚点。

## 5 验收（deny-only）

```sh
# 旧写法：默认 build 仍 warning，rc=0
ct build old.ct
test $? -eq 0

# 旧写法：--deny-deprecated 变 error，rc=1
ct build --deny-deprecated old.ct
test $? -eq 1

# 新写法：无 denylisted deprecated
ct build new.ct
test $? -eq 0

# ct check 不参与 LANG-63 的 warning 断言（其既有 severity 不变）
```

- 默认 warning 文案保持 `warning: ... is deprecated`，**不强制** `deprecated:` 前缀；
- deny 形态固定 `error: deprecated: ...` 与 `W-DEPRECATED`；
- 旧写法至少跨一个 MINOR；
- 硬切只在 MAJOR；
- 例外有 decision。

## 6 不做什么

- 不追溯改写 v1.5.0 历史；
- 不为所有变更强制 deprecation；
- 不允许“MINOR 直接硬切”作为默认；
- 不允许无 decision 的例外。

## 7 EDITOR 复核（2026-12-12，未签）

结论：**仍保持 proposed；LANG-63 保持 open。** 已收窄的弃用窗方向（1 个 MINOR warning、下个 MAJOR 硬切、例外 decision+USER；`--deny-warnings`/`--allow-deprecated`/`ct migrate` 已删除）可接受；但 §5 负例仍不可运行，不能签 `accepted`。

| 缺口 | 实测 | 影响 |
| --- | --- | --- |
| `ct check` 不接受 `--check-level` | `ct check --check-level=error old.ct` → `ctc: --check-level is only valid with 'ct build' or 'ct compile'`，rc=1 | §5 第 2 条不是 warning 变红，而是参数错误 |
| deprecation warning 不被 `--check-level=error` 升级 | `ct build --check-level=error /tmp/lang63_dep.ct`（`int f(int a[])`）→ `warning: 'T a[]' is deprecated…`，rc=0 | §5 第 2 条无法证明旧写法红；`--check-level` 对 `deprecated_warn` 无效果 |
| `deprecated:` 前缀未实现 | 实际输出 `…: warning: 'T a[]' is deprecated; write …`；`grep -rn 'deprecated:' selfhost/ct-ast` 无命中 | §2/§5 的固定文本与 grep 前提不成立 |
| 旧写法在 `ct check` 下直接 error | 同一 `T a[]` 夹具 → `error: 'T a[]' is deprecated…`，rc=1 | §5 第 1 条「warning、不 error」也失败 |
| §5 第 3 条不是断言 | `grep -v deprecated` 在任意非空输出上 rc=0 | 不能证明新写法无 warning |

**解除条件**：

1. 明确 warning 升级由哪条命令承载：`ct build --check-level=error` 需要真正把 `deprecated_warn` 升级为 error，或另设专用 flag；`ct check` 不支持 `--check-level` 就不要写它；
2. 让实际 deprecation warning 输出固定 `deprecated:` 前缀（或按稳定诊断码匹配），并用真实 fixture 贴出 warning/error 两种输出；
3. §5 的负例改为可失败的断言（`! ct …` / `test $? -ne 0` + 明确 stderr），不能用 `grep -v` 冒充；
4. 旧写法 fixture 在所选命令下必须是 warning 而非 error（或明确 §5 改用 `ct build` 并给出理由）；
5. 上述 1–4 完成后，EDITOR 复签 `accepted`，再由 REV 按台账规则关闭 LANG-63。
