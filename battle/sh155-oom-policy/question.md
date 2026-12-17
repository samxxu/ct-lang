---
id: sh155-oom-policy
head: 58750a46b
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, lib/**
---

# battle/sh155-oom-policy — OOM 到底 fail-fast 还是降级

## 争点

SH-155 说「core OOM 行为不一致」，目标是「统一策略」。但**策略本身没定**，
而 pass-3 注入给出了数据（`oom_inject.so`，258 点）：

| 行为 | 点数 |
| --- | --- |
| **静默 rc=0 降级** | **128（79 build + 49 check）** |
| SIGABRT | 3 |
| SIGSEGV | 2 |
| 干净 rc=1 | 125 |

**「静默降级」是最大类（近半），而且它最危险**：编译成功、退出码 0、输出却是错的。

## 一个具体例子（本席实查）

`selfhost/ct-ast/emit/DeclWriter.h.ct:1945`：

```c
char *res = (char *)malloc(TEXT_LIMIT);
if (res && self->ctx->host->env.sym->adt()->regs->inst.ct_inst_resolve(ft, res, TEXT_LIMIT) == 0) {
    const char *pooled = source::InternNs::intern(res);
    if (pooled) ft = pooled;
}
free(res);
...
fprintf(self->ctx->host->env.out, "%s %s%s;\n", ft, ...);   /* 用的是未解析的 ft */
```

**`malloc` 失败 → 短路 → `ft` 保持未解析 → 生成的 C 输出错误的类型拼写，但 rc=0。**

这不是「行为不一致」，是**编译器在内存不足时静默产出错误代码**。前者是风格问题，
后者是正确性问题。

## 两种策略

| 策略 | 含义 | 代价 |
| --- | --- | --- |
| **S1 fail-fast** | OOM 一律 `abort()` 或返回明确错误，绝不继续 | 内存紧张时编译器直接死；但绝不产出错代码 |
| **S2 降级可恢复** | 分配失败返回空句柄/零值，调用方判断后跳过该功能 | 引擎可继续；但**每个调用点都必须检查**，漏一个就是静默错误 |

**现状是 S2 的半成品**：68 处 `malloc`，至少 4 处是「失败即跳过」的静默模式，
其余多数连检查都没有。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 编译器对「产出错代码」的容忍度 | 查项目规约与既有实践：编译器出错时是 abort 还是尽力而为 |
| J-2 | 68 处 `malloc` 的实际检查率 | 统计多少处检查了 NULL |
| J-3 | S2 的可执行性：给每个调用点补检查的成本 | 68 处的量级能否在 M1 窗口内完成 |
| J-4 | `lib/core` 与 `selfhost/ct-ast` 的策略是否应不同 | 库给用户用 vs 编译器自己用 |
| J-5 | 与 SH-188（Vec 容量倍增上限）、SH-190（scratch 无界增长）的边界 | 三张卡都在说内存，别互相踩 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不改任何代码**，只裁定策略。
- **单会话偏离**：三席同源，不得宣称独立复核。
