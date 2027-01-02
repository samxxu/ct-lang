# CTC 缺陷：`impl` 内 `static` 方法经实例句柄调用时，原型/定义/调用点对接收者判据不同源

| 项 | 值 |
| --- | --- |
| 模块 | ctc emitter（`DeclWriter` / `EntryWriter` / `ShellWriter`） |
| 严重度 | P2（生成 C 直接编译失败，但 `.ct` 层全绿，静默） |
| 状态 | **open** |
| 触发 | 2026-12-28 DG-09 第二片（`ScratchNs` 迁移）实测 |
| 锚点 | main `c615e9393` |
| owner | DEV（emitter），排在 DG-09 第二片 A′ 重做之后，不占 SH-209 窗口 |
| 立项 | battle `sh209-dg09-receiver` / [D-116](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-116.md) |

## 现象

```ct
pub struct Pool { Vec<char *> g_scratch; }
impl Pool {
    pub static struct Pool *get(void) { ... }
    pub static int text(int n) { ... }
}
// 消费单元
Pool::get()->text(n)
```

生成的 `.h` 是 `int ct_Pool_text(int n);`（无接收者），调用点却是 `ct_Pool_text(_ct_tmp0, n)`，
`cc` 报 `too many arguments to function call`；`.ct` 层全部通过。

## 已复现的边界（HEAD `febff7b2a`，EDITOR 复跑）

1. **触发键是 `impl` 体内的 `static` 关键字本身**；与方法名无关、与 `impl` 块数无关。
2. **位置无关**：赋值 / `return` / 实参 / 静态体内部四处全错；条件位置被 ctc 提前拒绝。
3. **私有 helper 同样中招**（`static void note()`），无需跨单元。
4. 实例方法（无 `static`）三处一致，是正确的形态（A′）。

## 根因方向

「接收者是否进签名」被三处分别读取：原型（`DeclWriter.type.ct:415/:433-441`）、定义
（`:1383/:1419/:1464`）、调用点物化（`EmitWriters.h.ct:1677` 的 `_ct_tmpN` 路径），调用点走「有实例句柄就带首参」，
原型/定义走「`static` 位」。修法二选一并写入规范：① 三处读同一个「是否实例方法」位；② `static` 方法调用点直接按
静态调用发射、不再物化接收者。

## 验收

- 红：最小夹具（`Pool::get()->text(n)`）先红落 `test/ast`（T-7）。
- 绿：夹具 `cc` 通过；`check-seed` 两轮逐字节、`check-all` 19 gates、p88/census/charstr、`test/ast`/`test/goldens` 逐字节。
- **用 `gen-seed.sh` 两段自举后的编译器验收**；单二进制复跑结果不作验收（见 battle 记录 J1-4）。
- 不包含：`--emit-c` 产物契约、ABI/runtime、`lib/core`、`StrPool` 形态。

## 并行发现

条件位置的临时接收者形态不统一（`.` 形态不触发 `cond_receiver_check`），可另开 issue。


## 处置（DEV，2027-01-02，随 CTC-FWD-METHODS）

- **修法选②**：`static` 方法调用点直接按静态调用发射、不再物化接收者。`grammar/Expr.h.ct` 的 `pf_call_inherent` 读取 `N_METHOD.c`；命中 `static` 时调用节点转为 `aux=11`、`a=-1`、`text=ibase`、`text4=返回类型`，原型/定义/调用点三处同读同一个 `static` 位。
- **红证**：`test/ast/ctc_fwd_methods.sh` B（S2 多单元 `Pool::get()->text(n)`）与 C（S5b 私有 `static void note`）在基线 `5056d58d4` 上 rc=1（`cc: too many arguments`）；红提交 `02c52ea65`。
- **绿证**：修复后 B/C 通过且生成 C 无 `_ct_tmp` 接收者；`Pool::text(3)` 静态路径与普通实例方法（`sh182_static_recv.sh`）不回退。
- **验收**：两段自举 seed 重签（`gen-seed.sh` + `CT_BOOTSTRAP_CT` 新编译器），`check-seed` 两轮逐字节；`check-ast` 全量；`docs/language-spec.md` §4.3/§4.48 记录判据。
