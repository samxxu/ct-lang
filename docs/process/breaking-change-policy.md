# 破坏性语法变更弃用窗政策（LANG-63）

> 状态：proposed（待 EDITOR 签收）。  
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
- `--deny-warnings` 可把 warning 变红；
- warning 文本固定，便于迁移脚本匹配；
- 同一文件同一旧写法只报一次，避免刷屏；
- warning 不得静默关闭，除非显式 `--allow-deprecated`。

## 3 迁移配方

每个 breaking change 必须提供：

```text
旧写法:
新写法:
sed / ct migrate 命令:
不能自动迁移的情况:
```

- 简单替换给 `sed`；
- 结构变化给 `ct migrate` 或 AST 配方；
- 配方必须可复跑、幂等；
- 迁移后旧 warning 清零。

## 4 测试

每个 breaking change 必须有：

- 旧写法 fixture：warning、仍可编译；
- 新写法 fixture：无 warning；
- 移除后 fixture：下一个 MAJOR 才红；
- `--deny-warnings` 负例：旧写法红；
- CHANGELOG/迁移文档锚点。

## 5 验收

```sh
# 旧写法 warning，不 error
ct check old.ct 2>&1 | grep -q 'deprecated'

# --deny-warnings 变红
ct check --deny-warnings old.ct; test $? -ne 0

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
