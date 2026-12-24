---
id: SH-229
title: "GCC 构建的编译器在全树 --emit-model-all 构建下间歇性崩溃（rc=-6 堆损坏 / rc=-11 SIGSEGV），打红 ubuntu-gcc CI"
status: open
area: selfhost
severity: P1
opened: 2026-12-24
confirmed-by: 红证核实（2026-12-24，两次独立 CI 复现，D-63④ 红必查）
---

# SH-229 · GCC 构建 ct-ast 在 S5 审计构建路径间歇性崩溃

## 红证（两次独立复现，同一签名）

| run | commit | 批次 | 信号 | 日志摘录 |
|---|---|---|---|---|
| [51401524349](https://github.com/samxxu/ct-lang/actions/runs/51401524349) | `1dd9848fa`（SH-195 D3③） | 2026-12-24 凌晨 | **rc=-6** | `ct audit: the compiler did not produce a document (rc=-6)` + `free(): corrupted unsorted chunks` |
| [51488249342](https://github.com/samxxu/ct-lang/actions/runs/51488249342) | `de461697b`（SH-195 D3⑧ + D-68 排期） | 2026-12-24 | **rc=-11** | `ct audit: the compiler did not produce a document (rc=-11)`（SIGSEGV） |

- 崩溃位：check-all 阶段 8 的 **SOURCE-AUDIT S5 H ratchet**；包装器
  [ct_audit_all.py:157-165](../../../tools/ct_audit_all.py) 调
  `ct build --emit-c -o <dir> --emit-model-all <doc> -I <inc> <131 单元>`
  （全树 + lib/core 内建层），编译器进程被信号杀死（负 rc）
- **GCC-only**：同 commit 的 macos-clang / ubuntu-clang-smoke 双 job 全绿
- **间歇性**：中间多个 run 全绿（D4⑲ `51335375405`、D3② `51380599391`、
  D3⑥ `51434394844`），非确定性复现
- 附带发现（不阻塞）：SOFT-FAIL `G2 greeter/T: 10 > baseline 9`（soft 模式不挡绿，
  随本卡顺手核对基线）

## 定性

`free(): corrupted unsorted chunks`（glibc 堆损坏）+ SIGSEGV 同点交替出现，
指向真实内存越界/UAF，被 GCC 的布局/优化差异暴露；clang 布局下未触发不代表无 UB。
触发表面是**缓存未命中时的全树 model 发射**（`ctaudit-cache` 命中则不进编译路径，
这解释了间歇性：unit 集或编译器字节变化 → hash 变 → 偶发重算）。
770dc0f68（S5 gate TMPDIR）与本卡无关，勿混。

## 排查路径（假设驱动）

1. **ASan 取栈**（首选）：clang `-fsanitize=address,undefined` 构建 seed，跑同一
   `ct_audit_all.py` 路径至崩，UB 与构建器无关，大概率直接拿到越界栈
2. GCC 侧复现：`CC=gcc` 构建 seed，循环 `ct_audit_all.py --no-cache`（或清
   `.temp/ctaudit-cache`）N 次直至崩溃，确认输入集敏感面
3. 依据栈定位：嫌疑面 = model-all 发射的缓冲管理（scrach/intern/`ct_scratch_fmt`
   族）与 D3 改动的 snprintf 域交集（D3③⑧ 均为 emit/格式化切片——**首崩与复现
   都落在 D3 批次之后**，优先对 D3 触碰面做 ASan 回放）
4. 修复后回归夹具：崩溃输入最小化入 `test/`（红→绿）

## 验收

- A1：ASan 构建复现并取得栈，根因定位成文
- A2：最小修复 + 回归夹具（红→绿），修复不依赖构建器
- A3：GCC 构建 `ct_audit_all.py --no-cache` 循环 ≥100 次零崩溃
- A4：ubuntu-gcc job 连续 ≥3 个 run 全绿（含缓存命中与未命中两种路径）
- A5：`G2 greeter/T` soft 基线随修复核对（10 vs 9，确认是新常量还是漂移）

## 关联

[SH-195](sh195-dogfooding-d2d3d4-remainder.md)（D3 批次为嫌疑变更面，不阻塞其推进，
但 ubuntu-gcc 红按 D-63① 不计收口）·
[source_audit_gate](../../tools/gates/source_audit_gate.py)（S5 消费方）·
[ct_audit_all.py](../../tools/ct_audit_all.py)（崩溃路径包装器）
