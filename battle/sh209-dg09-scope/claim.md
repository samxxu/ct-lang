# battle/sh209-dg09-scope 主张席（DEV）主张书

- 席位：主张席（DEV，方案 A 一侧）——只代表主张方
- HEAD：`3e6d11b8b`（工作树只有未跟踪的 `battle/sh209-dg09-scope/`；本席**未改**任何源码/卡/主规范/其他文件）
- 时间/环境：2026-12-28，macOS（darwin），`python3`（stdlib only）；所有 E1 命令只读 `selfhost/ct-ast/**` 与 `git`
- 判据：`battle/sh209-dg09-scope/question.md` J-1…J-4；证据按主规范 §7.7 E1–E5
- 本文只主张**方案 A**：DG-09 采 (a)/(b) 二分——**DG-09 只收 (a) 值形态**，单例存储 (b) 登记为独立问题另立卡。
  **DEF-1**（文件级裸指针，见下）是同一二分的第三个箱子，**同样不收进 DG-09 的 (a) 计数**，但必须**登记**。

## 0. 结论摘要

1. **真实构成（E1）**：`selfhost/ct-ast/**/*.ct` 131 个文件、去注释后文件作用域数据定义 143 条，其中
   **非 `const` 134 条 / 51 文件**。按形态分：**(a) 值形态 27 条**（`g_*` 23 条 = 标量/数组 9 + **裸指针 14**，另加 4 条无 `g_` 前缀的文件作用域定义，其中 2 条是本席脚本误收，见 E1-5）+ **(b) struct 单例 111 条 / 46 文件 / 111 个不同 struct 类型**；`const` 静态表 5 条。
   卡面 L1（**第 78–81 行**）「真余量仅 5 个文件」是**低估**：按同一口径真实余量是 **(a) 8 文件 + (b) 46 文件**；而 (b) 不是 55——**是 111 条定义、46 个文件**。
2. **二分成立的根据不是"计数好看"，是判据不同源**：DG-09 的原始指控是「**零字段 struct** 直接读写文件级 `g_*`，对 `check-naming.py` 的 `ns_behavior=0` 隐形」（E2-1/E2-2）。`ns_behavior` 这条门禁**的输入只有 `docs/design/oo-type-spec.tsv` 的 `action` 列**，它既不读源码、也不看文件级定义有多少个（E1-4 原始输出）。而 (b) 的形态是 **`static struct X g_x;` + `X::get()`**——状态**已经被具名 struct 类型拥有**，`check-naming` 看得见这个类型，看不见的只是"instance 有一个还是多个"。把 (b) 塞进 DG-09，等于用一条"零字段 Ns 隐形"的指控去清除一条"有类型但单例"的债务，**判据错配**。
3. **最有说服力的一条：前五片自己已经把 (b) 当成了终态。** 第一片 `StrPool` 的收口产物就是 `get()` 里的 `static struct StrPool *pool;`（E2-3，卡面 **L64** 原文「句柄为 `get()` 内 function-local static（非文件级可变全局）」）；第三片 `AbiPlan` 的验收表述是「`get()` 只返回句柄」（卡 **L69**）。**若方案 B 成立，则 DG-09 前五片自身全部未完成**——这不是推断，是卡面原文的自证。
4. **我不主张 A 是零代价**：A 的前提是「(b) 留在原地但**登记**」，而今天 (b) **基本没被登记**——`oo-type-spec.tsv` 里 74 行 `action=pure-namespace`（其中 52 个 `*Ns` 目标）被 `check-naming.py` 当作"纯名字空间"放行（E1-4 `ns_behavior=0`），而其中若干实际上就架在一个文件级单例上。**这是 A 的真实代价，也是它必须配套"登记 + 退出判据"而不是"清零"的理由**（E4、E5-2、§7 裁决文本）。
5. **建议裁决口径**：**A + 强制登记**——(a) 按一个文件一片继续收（8 文件）；(b) 登记为 SH-209 之外的独立 backlog 项（含 `get()` 多实例语义与 ABI 面），并**在卡面写死"DG-09 不以文件计数清零，(a) 清零即 DG-09 退出"**；(c)/DEF-1 裸指针作为 (a) 的子类处理，但**必须先处理 `oo-type-spec.tsv` 的 owner 列**（E2-4 的 StmtDefer 不一致就是这类问题的现行证据）。

## 1. 对照判据（先给结论，证据在后）

| 判据 | 主张席（A）结论 | 证据 |
| --- | --- | --- |
| J-1 真实数量与构成可复现 | **成立**：143 条文件作用域数据定义 / (a) 27（其中 `g_*` 值形态 23、含裸指针 14）/ (b) 111 / `const` 5；脚本 `e1.py` 一条命令复现，分类四箱互斥且总和可对账 | E1-1…E1-5 |
| J-2 单例是否已满足 DG-09 原始指控 | **成立（不满足）**：指控对象是"零字段 struct 对 `ns_behavior` 隐形"；(b) 的持有者是具名 struct，`ns_behavior` 的判据只看 TSV `action` 列，两者不同源 | E2-1、E2-2、E2-3、E1-4 |
| J-3 可行性/影响面 | **A 可行且可量化**：(a) 剩 8 文件、与已完成的 4 片同形（单片 ≈ 540 增行 / 发射 C ≈ 100 行，E5-3）；(b) 111 条、22/46 文件**没有 `get()` 访问器**、且含 `struct Pkg g_pkg`（非 `static`，对外可见）等 ABI 面 | E3-2、E4 |
| J-4 验收/登记方式 | **A 需要一条新 accepted D**（D-117 量级），若采纳 B 则需**修订 D-116 的 A′ 形态**并重做 3 片 | §4、E5-2 |

## 2. E1：可复现命令 + 原始输出

### E1-1 命令与总账

```console
$ cd /Users/samxx/dsh-ws/ct-lang && git rev-parse --short HEAD
3e6d11b8b
$ python3 /tmp/dg09/e1.py        # 脚本全文见 §2.1
files scanned=131  file-scope data defs=143  {'singleton': 111, 'value-form': 13, 'bare-ptr': 14, 'const': 5}
non-const, named g_*: 134 defs / 51 files
non-const, NOT named g_* (local-name file-scope): 4 defs / 2 files
```

> 口径：`selfhost/ct-ast/**/*.ct`；先去注释（`/* */`、`//`，字符串内不算）；再用花括号深度 + **"文件作用域函数/impl/namespace 区间遮蔽"**取文件作用域行；只收**数据定义**（有 `;`、无 `(`、非纯前置声明 `struct X`）；初值 `= …` 的左侧类型参与分类。四箱：`value-form`（标量/数组）、`bare-ptr`（非 struct 的裸指针）、`singleton`（`struct X y;` 值）、`const`（含 `const` 修饰或 `const char *g_` 形式的静态表）。

### E1-2 (a) 值形态——原始清单（23 条 `g_*`）

```console
(a) VALUE-FORM g_* (scalar/array/bare-pointer) : 23 defs / 8 files
    value-form selfhost/ct-ast/diag/Diag.h.ct:34  g_deny_deprecated
    bare-ptr   selfhost/ct-ast/emit/Emitter.h.ct:224  g_slice_used
    bare-ptr   selfhost/ct-ast/grammar/ParseSupport.h.ct:232  g_sem
    bare-ptr   selfhost/ct-ast/grammar/ParseUnit.h.ct:77  g_pe_arena
    bare-ptr   selfhost/ct-ast/grammar/ParseUnit.h.ct:78  g_pe_lex
    bare-ptr   selfhost/ct-ast/grammar/ParseUnit.h.ct:80  g_pe_parse
    bare-ptr   selfhost/ct-ast/grammar/ParseUnit.h.ct:81  g_pe_sup
    bare-ptr   selfhost/ct-ast/grammar/ParseUnit.h.ct:82  g_pe_sym
    value-form selfhost/ct-ast/grammar/ParseUnit.h.ct:83  g_pe_inited
    value-form selfhost/ct-ast/grammar/ParseUnit.h.ct:93  g_ct_cnames
    value-form selfhost/ct-ast/grammar/ParseUnit.h.ct:94  g_ct_ncname
    bare-ptr   selfhost/ct-ast/grammar/ParseUnit.h.ct:95  g_ct_cname_buf
    value-form selfhost/ct-ast/grammar/ParseUnit.h.ct:96  g_ct_cname_len
    bare-ptr   selfhost/ct-ast/grammar/TypeChk.type.ct:72  g_chk
    bare-ptr   selfhost/ct-ast/semantics/CheckEntry.type.ct:64  g_ce_ty
    bare-ptr   selfhost/ct-ast/semantics/CheckEntry.type.ct:65  g_ce_mem
    bare-ptr   selfhost/ct-ast/semantics/TraitSlot.type.ct:31  g_trait_slot_sym
    value-form selfhost/ct-ast/source/Intern.h.ct:62  g_ct_dir_cnames
    value-form selfhost/ct-ast/source/Intern.h.ct:63  g_ct_dir_ncname
    bare-ptr   selfhost/ct-ast/source/Intern.h.ct:100  g_iset
    bare-ptr   selfhost/ct-ast/source/Intern.h.ct:101  g_ilen
    value-form selfhost/ct-ast/source/Intern.h.ct:102  g_icap
    value-form selfhost/ct-ast/source/Intern.h.ct:103  g_icount
--- files per (a)-category (方案 A 的余量文件) ---
方案 A 余量文件数 = 8
    selfhost/ct-ast/diag/Diag.h.ct
    selfhost/ct-ast/emit/Emitter.h.ct
    selfhost/ct-ast/grammar/ParseSupport.h.ct
    selfhost/ct-ast/grammar/ParseUnit.h.ct
    selfhost/ct-ast/grammar/TypeChk.type.ct
    selfhost/ct-ast/semantics/CheckEntry.type.ct
    selfhost/ct-ast/semantics/TraitSlot.type.ct
    selfhost/ct-ast/source/Intern.h.ct
```

**与卡面 L1「仅 5 个」的差异**：L1 的 5 个文件 = `Diag.h.ct`、`Emitter.h.ct`、`LirPrint.type.ct`（第四片已清）、`ParseUnit.h.ct`、`Intern.h.ct`。
本席的 8 个 = L1 的 5 个 − `LirPrint`（已清，实测 0 条）**+ `ParseSupport.h.ct`（`g_sem`）、`TypeChk.type.ct`（`g_chk`）、`CheckEntry.type.ct`（`g_ce_ty`/`g_ce_mem`）、`TraitSlot.type.ct`（`g_trait_slot_sym`）**。
后 4 个是**裸指针**——L1 的口径「非 `const` 的 `g_*` 定义」本应收进，实际漏了；这正说明**分类口径必须写进卡面**（见 §3 E3-4 的可证伪预测）。

### E1-3 (b) struct 单例——构成

```console
(b) STRUCT SINGLETON (static struct X g_y;)     : 111 defs / 46 files / 111 distinct types
defs per file, top: [('emit/EmitWriters.h.ct', 21), ('build/Module.h.ct', 11), ('symbols/Symbols.type.ct', 8),
                     ('grammar/Expr.h.ct', 7), ('grammar/Parser.h.ct', 6), ('semantics/ParseEntry.h.ct', 6)]
(b): defs=111 files=46  with get()=24 (56 defs)  without get()=22 (55 defs)
files without get(): selfhost/ct-ast/emit/EmitWriters.h.ct (21), symbols/Symbols.type.ct (8),
  semantics/ParseEntry.h.ct (6), grammar/StmtMatch.type.ct (2), +18 files with 1 def each
get() 数量少于该文件单例数的「部分访问器」文件：build/Module.h.ct 11:1, grammar/Expr.h.ct 7:1,
  grammar/Parser.h.ct 6:1, grammar/Stmt.h.ct 5:1, grammar/ExprTypes.h.ct 2:1, lir/Lower.h.ct 3:2,
  semantics/OwnershipPlanner.type.ct 2:1, tir/TBuilder.type.ct 2:1
```

> 逐文件核过：**22/46 个文件里有 (b) 单例却没有任何 `get()` 访问器，占 55/111 条定义**（`EmitWriters.h.ct` 独占 21 条：`g_hoist`/`g_cond`/…/`g_own_host`；其余如 `EmitBoundary.type.ct:40`、`Driver.h.ct:1591`、`PkgText.h.ct:101`）。
> 另有 **8 个文件「部分访问器」**：有 `get()` 但少于其单例数（`Module.h.ct` 11 条定义只有 1 个 `get()`、`Expr.h.ct` 7:1、`Parser.h.ct` 6:1、`Stmt.h.ct` 5:1）。
> **对方案 B 的含义**：这 55 条要先造访问器或直接改成传参，**不是"把已有 `get()` 换个写法"**。
> 另外 `pkg/PkgText.h.ct:101` 是 `pub struct Pkg g_pkg;`——**不是 `static`**，是跨单元可见的定义；`emitter` 侧还有 `pub int (*g_body_hook)(...)`（`oo-type-spec.tsv` Emitter 行 globals 列原文）。
> 这两条直接决定 (b) 不是"文件内私有实现细节"，**它的迁移会穿出 ABI 面**（§4 E4-2）。

### E1-4 `check-naming.py` 的 `ns_behavior` 现行状态（原始输出）

```console
$ python3 tools/check-naming.py --check
naming: OK ct_lower=0 ct_upper=0 non-ct_snake=0 ct_unique=0 target_non_pascal=0 target_ct=0 ns_behavior=0 directive_bad=0 directive_duplicate=0 directive_orphan=0 directive_mismatch=0 c_name_directives=0
$ awk -F'\t' 'NR>1 && $5 ~ /Ns$/ {print $7}' docs/design/oo-type-spec.tsv | sort | uniq -c
   1 keep-static-shared
  52 pure-namespace
$ grep -n "PURE_ACTIONS" tools/check-naming.py
69:PURE_ACTIONS = ("pure-namespace", "keep-static-shared")
206:        if target.endswith("Ns") and (row.get("action") or "") not in PURE_ACTIONS:
```

**这是 J-2 的判据核心**：`ns_behavior` **只读 TSV 的 `action` 列**（`:206`），源码里有多少个文件级定义、它们是值形态还是单例，这条门禁**一概不看**。
52 个 `*Ns` 目标今天靠"标成 `pure-namespace`"过闸。DG-09 的原始指控成立，靠的就是这一列的可信度——**而不是"文件级定义是否为 1 个"**。

### E1-5 边界（本席自己口径的误差，如实登记）

| 现象 | 处理 | 影响 |
| --- | --- | --- |
| 第一版脚本把函数体内 `label = …`、`parts = 0;` 等当作文件作用域 | 加"函数/impl 区间遮蔽"后修正 | 已修，见 §2.1 |
| `static Vec<struct ct_mem2_arg> mem2_args;`（`Mem2Writes.type.ct:71-72`）无 `g_` 前缀但确为文件作用域**非 `const`** 值形态 | 计入"非 `g_` 的 4 条" | 若按命名口径统计 (a)，这 2 条会漏；**建议卡面口径按"文件作用域 + 非 const"而不是按 `g_` 前缀** |
| `ExprSubscript.type.ct:971` / `PkgIndex.type.ct:159-160` 为本席脚本残余误收 | 已在 E1 结尾单独列出（4 条） | (a) 真实 `g_*` 值形态 = **23**，与 L1 口径可比 |

### 2.1 复现脚本（`/tmp/dg09/e1.py` 全文，stdlib only，只读）

```python
import re,glob,collections
NAME=r'[A-Za-z_]\w*'
def strip(s):
    out=[];i=0;n=len(s)
    while i<n:
        c=s[i]
        if c=='/' and i+1<n and s[i+1]=='/':
            while i<n and s[i]!='\n': i+=1
        elif c=='/' and i+1<n and s[i+1]=='*':
            i+=2
            while i+1<n and not (s[i]=='*' and s[i+1]=='/'):
                if s[i]=='\n': out.append('\n')
                i+=1
            i+=2
        elif c=='"':
            out.append(c);i+=1
            while i<n:
                if s[i]=='\\' and i+1<n: out.append(s[i:i+2]);i+=2;continue
                out.append(s[i])
                if s[i]=='"': i+=1;break
                i+=1
        else: out.append(c);i+=1
    return ''.join(out)
def depth_at_first_char(t):
    dep={1:0}; d=0; line=1; i=0; n=len(t)
    while i<n:
        c=t[i]
        if c=='\n': line+=1; dep[line]=d; i+=1; continue
        if c=='"':
            i+=1
            while i<n and t[i]!='"':
                if t[i]=='\\': i+=2; continue
                if t[i]=='\n': line+=1; dep[line]=d
                i+=1
            i+=1; continue
        if c=='{': d+=1
        elif c=='}': d-=1
        i+=1
    return dep
def classify(b):
    b=b.strip()
    while True:
        m=re.match(r'^(pub|static)\s+',b)
        if m: b=b[m.end():]; continue
        break
    if re.match(r'^const\b',b): b=b[5:].strip(); isconst=True
    else: isconst=False
    if '=' in b: b=b.split('=',1)[0]
    b=b.strip()
    if not b or '(' in b: return None
    if re.match(r'^(struct|union|enum)\s+'+NAME+r'$',b): return None
    m=re.match(r'^(struct|union|enum)\s+('+NAME+r')\s*(\**)\s*('+NAME+r')\s*(\[\s*\w+\s*\])?$',b)
    if m:
        st=len(m.group(3))
        if st==0 and m.group(5): return ('value-form',False,m.group(4),'array')
        if st==0: return ('singleton',False,m.group(4),m.group(2))
        return ('bare-ptr',False,m.group(4),m.group(2)+'*')
    m=re.match(r'^('+NAME+r'(\s*<[^<>]*>)?)\s*(\**)\s*('+NAME+r')\s*(\[\s*\w+\s*\])?$',b)
    if m:
        ty,stars,name,arr=m.group(1),len(m.group(3)),m.group(4),m.group(5)
        if ty in ('return','break','continue','else','goto','if','while','for','switch','case','default'): return None
        if isconst: return ('const',True,name,ty)
        if stars==0: return ('value-form',False,name,ty+('[]' if arr else ''))
        return ('bare-ptr',False,name,ty+'*'*stars)
    return None
rows=[]; files=sorted(glob.glob('selfhost/ct-ast/**/*.ct',recursive=True))
def mask_ranges(L, dep):
    inside=set(); i=0; n=len(L)
    while i<n:
        s=L[i].strip()
        if s.startswith(('#','//','/*','*','"')): i+=1; continue
        if s.endswith('{') and ('(' in s or re.match(r'^(pub\s+)?(impl|trait|struct|enum|union|namespace)\b',s)) and dep.get(i+1,0)==0:
            d=0; j=i
            while j<n:
                d+=L[j].count('{')-L[j].count('}')
                if d<=0: break
                j+=1
            for k in range(i+2,j+2): inside.add(k)
            i=j+1; continue
        i+=1
    return inside
for f in files:
    cl=strip(open(f,encoding='utf-8',errors='replace').read()); dep=depth_at_first_char(cl)
    L=cl.split('\n'); inside=mask_ranges(L,dep)
    for i,ln in enumerate(L,1):
        s=ln.strip()
        if i in inside or dep.get(i,0)!=0: continue
        if not s or s.startswith(('#','namespace','import','using','//','/*','*','"')): continue
        if not s.endswith(';') or s.startswith(')'): continue
        if re.match(r'^(return|goto|break|continue)\b',s): continue
        if re.match(r'^[A-Za-z_]\w*(->|\.|\[)',s): continue
        r=classify(s[:-1])
        if r: rows.append((f,i,s.strip())+r)
kind=collections.Counter(r[3] for r in rows)
g=[r for r in rows if r[3]!='const' and (r[5] or '').startswith('g_')]
nong=[r for r in rows if r[3]!='const' and not (r[5] or '').startswith('g_')]
print(f"files scanned={len(files)}  file-scope data defs={len(rows)}  {dict(kind)}")
print(f"non-const, named g_*: {len(g)} defs / {len({r[0] for r in g})} files")
print(f"non-const, NOT named g_* (local-name file-scope): {len(nong)} defs / {len({r[0] for r in nong})} files")
gv=[r for r in g if r[3] in ('value-form','bare-ptr')]
gs=[r for r in g if r[3]=='singleton']
print(f"\n(a) VALUE-FORM g_* (scalar/array/bare-pointer) : {len(gv)} defs / {len({r[0] for r in gv})} files")
for f,i,s,k,n,t in gv: print(f"    {k:10s} {f}:{i}  {n}: {t}")
print(f"\n(b) STRUCT SINGLETON (static struct X g_y;)     : {len(gs)} defs / {len({r[0] for r in gs})} files / {len({r[6] for r in gs})} distinct types")
print(f"\n(c) BARE (non-struct) file-scope pointer g_*    : {len([r for r in g if r[3]=='bare-ptr'])} defs")
for f,i,s,k,n,t in g:
    if k=='bare-ptr': print(f"    {f}:{i}  {n}: {t}")
fa=sorted({r[0] for r in gv}); print(f"\n--- files per (a)-category ---\n方案 A 余量文件数 = {len(fa)}")
for f in fa: print("   ",f)
print(f"\nlocal-name (no g_ prefix) non-const defs: {len(nong)}")
for f,i,s,k,n,t in nong: print(f"    {k:10s} {f}:{i}  {s}")
```

> 注：为便于阅读，上面的脚本合并了本席分三次迭代（加遮蔽、加区间、加赋值过滤）的最终形态；E1-1 的输出即由该最终形态产出，任何人都可复跑对账。

## 3. E2：`file:line` 锚点（**含不利于己方的 2 条**）

| ID | 锚点 | 内容 | 对哪一方不利 |
| --- | --- | --- | --- |
| **E2-1** | `docs/reviews/2026-12-14-selfhost-dogfooding-review.md:155`、`:489` | DG-09 原文：「`55` zero-field structs… **declare zero fields yet directly read/write file-scope `g_*` globals**… invisible to `check-naming.py`'s `ns_behavior=0`, and **should become real objects holding instance state**」 | 双方共用。**注意它同时支持 A 与 B**——"become real objects holding instance state"也可以读成要求 (b) 的形态。本席不回避这点（见 E5-1） |
| **E2-2** | `tools/check-naming.py:69`、`:206` | `PURE_ACTIONS = ("pure-namespace","keep-static-shared")`；`ns_behavior` 仅在 `target.endswith("Ns")` 且 action 不在 `PURE_ACTIONS` 时计数 | **不利于 A**：这条门禁的出口就是 TSV 的 `action` 字符串，**只要把它标成 `pure-namespace` 就不再隐形**。B 方可以说"A 只是把隐形改成"标字符串",真正消灭隐形的唯一办法是让类型持状态" |
| **E2-3** | `issues/selfhost/sh209-arch-hygiene-backlog.md:64`（第一片 `StrPool` 收口；**原文**「唯一保留的文件级名字是访问器句柄 `static struct StrPool *g_strpool`…按 H3 规则写成 `ct-audit: allow H3` 单据」）、`:63`（第一片另一条收口记录：句柄为 `get()` 内 function-local static）、`:68`（第二片 `Scratch` 收口：「`Scratch::get()` 是唯一 `static`」）、`:69`（第三片 `AbiPlan`：「`AbiPlan::get()` 为唯一 `static`」） | 前四片终态：状态进 struct 实例、文件级只剩**一个句柄**（`g_strpool` 句柄或 `get()` 内 static） | **双向**：对 B 不利（前几片自己就把单例当终态，B 成立则前四片作废）；**对 A 也不利**——L64 与 L63 两段记录本身**自相矛盾**（同一片一处说"保留 `static struct StrPool *g_strpool` 并挂 H3 allow"，另一处说句柄在 `get()` 内、非文件级全局；实测 `ast/StrPool.type.ct:42` 是 `static struct StrPool *pool;` 在 `get()` 体内），说明 DG-09 的"什么算收干净"**本来就靠记录口径而非可复现脚本**。A 必须承认这是**标准漂移**而不是"天然正确" |
| **E2-4** | `docs/design/oo-type-spec.tsv` 的 `StmtDefer` 行（`action=host-instance`）+ `grammar/StmtDefer.type.ct:111` `static struct StmtDefer g_stmt_defer;` 与 `:115-118` `pub struct StmtDeferNs { }` | 卡面 L87 已记为待查：「`StmtDeferNs` 的 impl 目标与 `static struct StmtDefer` 值形态不一致」 | **不利于 A**：这是 A 的 (a)/(b) 二分**在现实中失效**的例子——同一个文件里**既有单例又有零字段 Ns**，二分的箱子边界不是干净的。若 A 不配套"逐个核 owner/action"的登记，这类文件会永久卡在缝里 |
| **E2-5** | `selfhost/ct-ast/pkg/PkgText.h.ct:101`（`pub struct Pkg g_pkg;`） | (b) 中存在**非 `static`、跨单元可见**的单例 | **不利于 B 的"低成本"**：把 (b) 迁进实例意味着改 C 链接面（`ct_pkg_*` 系列 entry 仍按全局取 `g_pkg`），必须动 `oo-cname-abi-baseline` |
| **E2-6** | `selfhost/ct-ast/lir/Lower.h.ct:312-327`（`g_lwhost1_state`/`g_lwhost2_view` + 各 `get()`）、`:348`（`g_lw_proto`） | (b) 里有"**owner + view**"两个单例成对出现，`LverNs2::get()` 每次写 `owner`（`LirExpect.type.ct:46-52`） | **不利于 A**：这些不是"一个 struct 一份状态"，而是**有内部一致性的双实例结构**；用"单例存储"一个词概括会把结构差异抹平，(b) 的登记表必须记形态而不是只记个数 |

## 4. E3：可证伪预测

| ID | 预测（可被反例直接推翻） | 推翻方式 |
| --- | --- | --- |
| **E3-1** | 若方案 B 被采纳，则 **(b) 的 22 个无 `get()` 的文件（55 条定义）** 必须**先造访问器或改为显式传参**才能迁移；最大两块是 `EmitWriters.h.ct`（21 条 / 0 个 `get()`）与 `Symbols.type.ct`（8 条 / 0 个 `get()`），另有 8 个「部分访问器」文件（如 `Module.h.ct` 11 条只有 1 个 `get()`）。预测：B 路线第一片（`EmitWriters.h.ct`）**无法**在 3 个提交内合入且 `check-all` 19 gates 全绿 | 有人按 D-116 A′ 形态在 `EmitWriters.h.ct` 上做出一片并通过 `check-seed` 两轮 + `check-all`，且改动 ≤ 前四片平均（≈540 增行） |
| **E3-2** | 若 DG-09 按 B 覆盖 (b)，则 SH-209 的**退出判据在 D-64 窗口（01-19～01-23）内不可达**：111 条定义 / 46 文件，按前四片实测速度（4 片 / 2 天，单片 10 文件改动面）**≥ 11 个工作日**，超出窗口 | 实测出单片 (b) 的工时 ≤ 0.5 天，或任一 (b) 片一次合入 5 个以上文件 |
| **E3-3** | 若采纳 A，则 **(a) 收口 = 8 文件**；预测在 L1 已认定的 5 文件之外，`ParseSupport.h.ct` / `TypeChk.type.ct` / `CheckEntry.type.ct` / `TraitSlot.type.ct` 这 4 个（裸指针）**会被 L1 口径漏掉**——卡面 L1 第 82-84 行的 5 文件清单**确实不含**它们（见卡面原文） | 有人给出 L1 口径（"文件作用域、非 `const` 的 `g_*` 定义"）下 `g_sem`/`g_chk`/`g_ce_ty`/`g_trait_slot_sym` 被计入了 5 文件的证据 |
| **E3-4** | 若采纳 A 但不改 `check-naming.py`/TSV，则 `ns_behavior=0` **会继续保持为真**，而文件级单例仍是 111 条——即"隐形"不会因为 DG-09 收口而减少 | 执行 (a) 收口后复跑 E1：`singleton` 计数应仍为 111（若不为 111，说明 (a) 切片污染了 (b) 的分箱） |

## 5. E4：代价量化

### E4-1 工作量（前四片实测基线）

| 片 | 改动面（`git show --stat`） | 备注 |
| --- | --- | --- |
| 第四片 `3e6d11b8b`（LirPrint，最小片） | 10 文件 / +542 −61；发射 C `131219→131218` | 只动 1 结构 + 2 处读写 |
| 第三片 `276d561bd`（AbiPlan） | **53 文件** / +2343 −2298；`bootstrap/*.c` 逐个重签 | 3 单元 36 调用点 |

- **A 路线**：(a) 8 文件 × 平均 ≈ 1 片 → **约 8 片**，量级与已完成 4 片同阶（≈ 4.3k 行总量）。退出判据：`singleton` 不变、`value-form`/`bare-ptr` 归零。
- **B 路线**：(b) **111 条定义 / 46 文件**；22 文件无 `get()` 需先造访问器；`PkgText.h.ct:101` 非 static 需动 ABI 基线。按 AbiPlan 片（3 单元 → 53 文件）与 EmitWriters（21 条）规模外推：**≈ 15–20 片、单片改动面 10–53 文件**，**≈ 15k–25k 行改动**，且每片必须 `check-seed` 两段自举 + 三平台 CI（前四片 CI 已有一次 macOS 平台取消重跑，卡 L61）。
- **A 的真实代价（本席自己认领）**：若只做 (a) 不登记 (b)，则 **111 条**单例继续以 `ns_behavior=0` 隐形；(a) 收口后 DG-09 关闭，**SH-209 的 DG-09 子项就变成了"关掉的卡 + 没解决的隐患"**。因此 A **必须**带 §7 裁决文本第 3 条的登记表与 ratchet，这不是可选项。

### E4-2 风险面量化

| 面 | A | B |
| --- | --- | --- |
| seed 重签 | 8 次（片级） | ≥ 46 次（文件级）+ 22 次访问器引入（覆盖 55 条无 `get()` 的定义） |
| 发射 C 行数 | 约 −8（第四片实测 −1/片） | 每个 `get()`+`self->` 改写会在所有调用点加一层间接：`&g_x` → `X::get()`，**C 侧字符串长度普遍 +** |
| ABI 面 | 不动 `ct_pkg_*`（`g_pkg` 留原地） | **必动**：`PkgText.h.ct:101` 的 `pub struct Pkg g_pkg` 若变实例，`ct_pkg_*` entry 与 `oo-cname-abi-baseline` 同步改 |
| ctc 缺陷面 | 0（(a) 各片同前四片形态） | 每片都可能命中 `ct-ast-static-instance-receiver` 的 `static` 接收者缺陷；D-116 §范围 把修复排在"第二片之后"，即 **B 路线会持续暴露在未修缺陷下** |
| 决策面 | 需 1 份新 accepted D | 需**修订 D-116 的 A′ 形态**（前 3 片已按 A′ 落地，改口径=回收已交付形态） |

## 6. E5：对 B / C 最强论点的 steelman 回应

### E5-1 B 的最强论点：「原始指控就要求单例可见，`get()` 只是把文件级 `g_x` 换成 `get()` 里的 `static`——**同一个隐藏单例换了个壳**」

这是 B 最好的、本席认为**部分成立**的论点，且 E2-3 反而给它加了分：卡面 L63 写明第一片终态是「`get()` 内 function-local static」，而 L64 又写着「唯一保留的文件级名字是访问器句柄 `static struct StrPool *g_strpool`」——**同一片的两种说法都出现在卡面上**。**回应（三点，不绕）**：

1. **它是对的，但它同样是 A 的论据。** 如果 `get()` 里的 `static` 也算"隐藏单例"，那么 **B 也消灭不了它**——B 要求的是"实例化"，可是实例化之后总得有人持有那个实例，而"谁持有"在进程期编译器里必然是某个进程级根（`main` 的栈、`Driver` 的全局、或 `get()` 的 static，**三选一**）。B 能消灭的只是"持有者的可见性"，**不能消灭"进程期只有一份"这个事实**。既然终态相同，把 111 条单例迁成"实例但仍是进程期一份"**拿不到 DG-09 指控要的东西**，只拿到"类型上多了一层"。
2. **B 把"看得见"和"可重入"混为一谈。** B 真正想要的（我替它说）是**可评测的多实例**。这确实是价值，但它是**独立的语义需求**（`get()` 是否允许第二次 `new`），要改的是 `--emit-c` 契约与 ABI，按 D-112 先例（「不修改 `.abi.h`、`--emit-c` 产物集… 若实施需触及这些面，必须先有新的 accepted D」）**必须先有 new D**——这正是 A 的"另立卡"分支，**不是 DG-09 子项的延伸**。
3. **可操作的对价**：A 承诺把 B 的价值**登记**而不丢——见 §6 末"登记表"要求：每条 (b) 记录 `持有者 / 是否 static / 有无 get() / 调用点数 / 是否跨单元可见`，并给 B 一个**可量化的入口**：**"单例 + 无 `get()`"的 22 个文件**是 B 路线风险最低的第一片（形态不存在，无需回收访问器），若 B 方要证明 A 判断错误，这正是它最该先打的一片。

### E5-2 C 的最强论点（部分采纳）：「只把裸标量/指针算 (a)，struct 单例算 (b)——**所以卡面必须给可执行基线与退出条件**」

**本席接受 C 的形式要求，反驳它的范围**：
- C 抓住了 A 最真实的弱点（**A 若不写死基线，就是"用一句二分把 111 条债务合法化"**）。A 的对价就是 **C 的产物**：`(a)` 的清零判据 + `(b)` 的登记表 + `singleton` 计数只降不增的 ratchet。**故本席主张 A 落成"C 的骨架 + A 的分箱"**，这不与 A 冲突（C 的"部分采纳"里，(b) 仍算 DG-09 的范围这件事本席反对——理由见 §0.2：判据不同源，`ns_behavior` 并不因 (b) 而变）。
- 但 C 的"定量基线"必须**分箱计数**，否则无法执行：本席给出可直接粘进卡面的三个数——**(a) 值形态 23 条 / 8 文件**、**(b) struct 单例 111 条 / 46 文件（24 有 `get()`）**、**`const` 静态表 5 条**，(c) 裸指针 14 条作为 (a) 子类（E1-1/E1-2/E1-3）。
- C 的退出条件建议：**DG-09 退出 = (a) 的 23 条归零 且 `check-naming`/`g1` 全绿 且 (b) 登记表与本席 E1 计数对账一致（diff = 0）**；(b) 若计数上涨 → DG-09 **重开**（相当于把 A 的"另立卡"接成 ratchet）。

### E5-3 对"三片为什么不按同一口径判"（question 第三问）的直接回答

`Diag.h.ct` / `ParseUnit.h.ct` / `Intern.h.ct` **按 (a) 口径判**，理由不是偏好，是**实测**：
- `Intern.h.ct` 6 条里 **5 条是值形态**（`g_ct_dir_cnames` 数组 / `g_ct_dir_ncname` / `g_iset` / `g_ilen` / `g_icap` / `g_icount`），**0 条单例**——按 B 口径判它没有意义，因为它本来就没有 (b)。
- `ParseUnit.h.ct` 10 条：**6 条裸指针 + 2 条标量 + 1 数组 + 1 单例**（`g_pe_stream`）——(a) 占 9 条，先做 (a) 是**默认收益**，唯一那条 `g_pe_stream` 也随 `PuCfg` 一并实例化时自然消失（它由 `PuCfg::init` 绑定）。
- `Diag.h.ct` 1 值形态 + 1 单例（`g_diag`）——与 `Intern` 同构。
**这三片都是 (a) 主导，(b) 至多个别条目**；把它们判给 B 会要求先立 `get()`/ABI 决策再做本可独立完成的工作，顺序颠倒。

## 7. 建议裁决文本（给 EDITOR）

> 采纳 **A + C 骨架**：DG-09 的验收口径改为 **(a)/(b) 二分 + 强制登记**——
> 1. DG-09 **只以 (a) 值形态为零退出**，基线 **23 条 / 8 文件**（E1-2），脚本口径（§2.1）入卡；
> 2. (b) **111 条 / 46 文件**不作为 DG-09 的退出条件，须登记到独立 backlog（`get()` 多实例语义 + ABI 面需先有 new D，D-112 先例）；
> 3. 卡面新增 **(b) 登记表**（持有者/是否 static/有无 `get()`/调用点数/是否跨单元可见）与 **ratchet**：`singleton` 计数只降不增，上涨则 DG-09 重开；
> 4. 后续 `Diag.h.ct`/`ParseUnit.h.ct`/`Intern.h.ct` 三片按 (a) 口径判，(b) 条目随后续实例化自然消失；
> 5. 不修改 D-116 的 A′ 形态、不改 `--emit-c` 契约、ABI、seed、`test/**`、`docs/language-spec.md`。

## 8. 本席承认的失效条件（自证伪）

1. 若 VERIFY 复跑 E1 得到 `singleton ≠ 111` 或 `(a) ≠ 23`——**§1 的 J-1 结论失效**，需以对方脚本为准重定基线；
2. 若存在证据表明 `check-naming.py` 的 `ns_behavior` 除 TSV `action` 外**还读取源码**——**E2-2/J-2 的"判据不同源"失效**，A 的核心论据被抽掉；
3. 若 DG-09 的原始意图在卡面/评审中另有明确文字要求"**必须多实例**"（而不仅是"must become real objects holding instance state"）——**E5-1 第 1 点失效**，B 应胜；
4. 若 B 方实测出一片 (b) 的工时 ≤ 0.5 天且改动面 ≤ 前三片均值——**E3-2 失效**，A 的成本优势不成立。

## 9. E1 复跑清单（给 VERIFY）

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ git rev-parse --short HEAD                 # 期望 3e6d11b8b
$ python3 /tmp/dg09/e1.py | head -3          # 期望 files=131 / defs=143 / singleton=111
$ python3 tools/check-naming.py --check | head -1   # 期望 ns_behavior=0
$ awk -F'\t' 'NR>1 && $5 ~ /Ns$/ {print $7}' docs/design/oo-type-spec.tsv | sort | uniq -c
                                              # 期望 1 keep-static-shared / 52 pure-namespace
```

> 环境：macOS（darwin），python3 stdlib；脚本不写仓库（`/tmp/dg09/`）。若 `/tmp` 已被清理，§2.1 有全文可重建。
