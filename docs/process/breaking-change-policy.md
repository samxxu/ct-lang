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
- 现有 `--check-level=error` 可把 warning 变红；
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

## 5 验收

```sh
# 旧写法 warning，不 error
ct check old.ct 2>&1 | grep -q 'deprecated'

# 现有 check-level 变红
ct check --check-level=error old.ct; test $? -ne 0

# 新写法无 warning
ct check new.ct 2>&1 | grep -v deprecated
```

- 旧写法至少跨一个 MINOR；
- 硬切只在 MAJOR；
- 例外有 decision。

## 6 不做什么

- 不追溯改写 v1.5.0 历史；
- 不为所有变更强制 deprecation；
- 不允许“MINOR 直接硬切”作为默认；
- 不允许无 decision 的例外。

## 7 EDITOR 复核（2026-12-12，未签）

结论：**保持 proposed；LANG-63 保持 open。** 弃用窗本身（1 个 MINOR warning、下个 MAJOR 硬切、例外 decision+USER）可接受；但 warning/迁移/负例的验收命令当前不可执行，不能签 `accepted`。

| 缺口 | 证据 | 影响 |
| --- | --- | --- |
| `--deny-warnings` 未实现 | `grep -rn -- '--deny-warnings' selfhost lib` 只命中本文；`cli/Driver.h.ct` 无该选项 | §5 第 2 条会因 unknown option 非零而“假通过”，不能证明 warning 升级 |
| `--allow-deprecated` 未实现 | 同上只命中本文 | §2 的显式关闭通道不存在 |
| `ct migrate` 不是源码迁移 | `main.ct:190` 调 `pkg::ct_pkg_migrate`；`Pkg.h.ct:1037` 是 `ct.lock` v1→v2 | §3「结构变化给 `ct migrate`」不可执行 |
| warning 文本不固定 | 现有 `deprecated_warn` 调用文案各不相同，无稳定前缀/诊断码 | §2/§5 的 `grep -q deprecated` 不能证明“文本固定” |
| 负例不可执行 | §4 要求 `--deny-warnings` 负例；该 flag 不存在 | 负例要么无法跑，要么因 unknown option 假红 |

**解除条件**：

1. 实现或改写 `--deny-warnings` / `--allow-deprecated`（也可改用现有的 `--check-level=error`），并给出真实红/绿输出；
2. 明确源码迁移入口：删除「`ct migrate` 做源码迁移」的表述，或新增独立命令/AST 配方；
3. 固定 warning 的稳定前缀或诊断码，§5 改为按该标识匹配，不再只 grep `deprecated`；
4. 每条 breaking change 的负例在旧写法上真红、新写法上真绿，并贴命令与退出码；
5. 上述 1–4 完成后，EDITOR 复签 policy `accepted`，再由 REV 按台账规则关闭 LANG-63。

## 7 EDITOR 复核（2026-12-12）

- 弃用窗方向通过；
- 旧版依赖的 `--deny-warnings`、`--allow-deprecated`、`ct migrate` 已删除；
- 改用现有 `--check-level=error`、固定 `deprecated:` 文本、手工迁移配方；
- 负例可运行后才可签 `accepted`。
