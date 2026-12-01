# ct-lang 安全修复排期（2026-12-01）

| 项 | 值 |
| --- | --- |
| 依据 | [2026-12-01 安全评审报告](2026-12-01-security-review.md)（评审方所有）+ [主张方评估结论](2026-12-01-security-assessment.md)（定级以评估结论为准） |
| 基线 | `47dc6e71`（报告基线 `d6a59781` 仅差 docs 提交） |
| 范围 | 报告中全部 `confirmed` 项（SEC-01…SEC-17）与需闭环的疑似项（SEC-11）、第 4/6 节加固项 |
| 原则 | 只改代码与测试；`bootstrap/` 只能由 `selfhost/gen-seed.sh` 重建；每个修复必须有 red→green 探针 |
| 交付 | 任务卡 `F00`…`F20`；按批次合并，每批结束统一过门禁并 bump 种子 |
| 立案 | [issues/security/](../../issues/security/)（`SEC-01`…`SEC-26`，26 张卡；清单见 [映射索引](2026-12-01-security-issues.md)） |

## 1. 执行规则

1. **顺序**：按 §3 的批次顺序执行；同批次内任务可并行，但合并前必须 rebase 到批次基线。
2. **一个任务卡一个 PR**：PR 标题带任务 ID（如 `F01 SEC-01`），描述里贴验收命令与输出。
3. **先红后绿**：先提交能在当前 HEAD 稳定失败的探针（`test/security/`），再提交修复；禁止只改实现不补探针。
4. **种子**：任何 `selfhost/ct-ast/**` 修改后，由 `selfhost/gen-seed.sh` 生成 `bootstrap/ct-ast`，再跑 `selfhost/check-seed.sh`；禁止手改 `bootstrap/`。
5. **兼容性**：除安全语义外不得改变合法程序的行为；修复若必须拒绝某类输入，需在任务卡“兼容性”中写明并补负向用例。
6. **诊断**：新增错误必须有稳定诊断码与源码位置，禁止 `abort`/静默截断代替诊断。
7. **不引入新依赖**；需要哈希表/签名库时优先复用仓库现有实现或标准库。
8. **文档产出不包含 git commit**；执行方按各自仓库流程提交，提交信息引用任务 ID。

## 2. 统一门禁（每批次结束必须全绿）

```sh
bash selfhost/check-all.sh
bash selfhost/check-warnings.sh
bash selfhost/check-sanitizers.sh
bash test/security/run.sh          # F00 新增
bash selfhost/gen-seed.sh && bash selfhost/check-seed.sh   # 有 selfhost 改动时
```

门禁失败即阻断合并，不允许“先合后补”。

## 3. 批次、顺序与依赖

| 批次 | 任务 | 目标 | 依赖 | 合并后动作 |
| --- | --- | --- | --- | --- |
| B0 | F00 | 安全回归探针框架 | 无 | 无 |
| B1（P0） | F01、F03、F16、F02a、F02b | 编译期越界写、flags 注入、发布加固、安装链完整性 | F00；F02b 依赖 F02a + F16 | bump 种子 + 全门禁 |
| B2（P1） | F04、F05、F06、F07 | 包路径穿越、生成 C 注入、句柄伪造、git 参数注入 | F00；F04/F07 与 F03 共享 `Pkg.h.ct`，按序合并 | bump 种子 + 全门禁 |
| B3（P2） | F08…F14 | 缓存/符号链接/递归/复杂度/链接/打印/安装 | F00；F12 与 F03/F04/F07 共享 `Pkg.h.ct`；F14 依赖 F02a 的 install.sh 基线 | bump 种子 + 全门禁 |
| B3+（本迭代收口） | F17 | 种子整型溢出 | F00 | bump 种子 + 全门禁 |
| B3++（本迭代） | F19a | 语言 fail-closed、mangle 碰撞诊断、C 保留标识符 | F10（Parser）、F05/F13（emit）合并后 | bump 种子 + 全门禁 |
| 下一迭代（P3） | F15、F18、F19b、F20 | CI 下载校验、门禁插桩、API 边界 | — | — |

**批次是合并序列，不是开工闸门。** 除 §8 列出的真实文件/依赖冲突外，后续批次的卡可以在前一批合并前并行开发；合并时按批次 rebase，不要求“等上一批全绿才动工”。

依赖图（`→` 表示前置）：

```
F00 → 全部卡
F02b → F02a + F16
F14 → F02a（同一 install.sh；F14 后置并在其 helper 上改）
F06 → 无（先落；LANG-45 后落并保留 F06 的守护）
F04 → F03（同为 Pkg.h.ct，按此文序合并）
F07 → F03（同为 Pkg.h.ct；可与 F04 并行开发，合并串行）
F12 → F07（同为 Pkg.h.ct；B3 内串行合并）
F09 ↛ F14（F09 是 C 侧写入，F14 是 shell 安装器，不存在共享代码）
本迭代范围：B0–B3 + F17 + F19a；F15/F18/F19b/F20 下一迭代
```


## 4. 任务卡

### B0 基础设施

#### F00 安全回归探针框架

- **目标**：把报告 PoC 变成仓库内、可离线、可重复的探针，作为其余任务的 red→green 依据。
- **改动**：新增 `test/security/run.sh` 与 `test/security/cases/`；接入 `selfhost/check-all.sh`（软接入，先不阻断）。
- **必须覆盖**：SEC-01、SEC-03、SEC-04、SEC-07、SEC-09、SEC-10、SEC-13、SEC-17、SEC-05、SEC-11/12 的离线用例。
- **依赖**：无。
- **验收判据**：
  1. `bash test/security/run.sh` 在当前 HEAD 退出非 0，逐条打印 `EXPECTED-FAIL <ID>`。
  2. 用例不联网、不写仓库外路径（全部 `mktemp -d`），单次运行 ≤ 5 分钟。
  3. 修复对应项后，该 ID 转为 `PASS`；未修复项保持 `EXPECTED-FAIL`。
- **兼容性**：无。

### B1（P0）

#### F01 SEC-01 作用域表越界写

- **目标**：任何嵌套深度都不越界；超限时给稳定诊断。
- **改动**：`selfhost/ct-ast/backend/mem/Memory.h.ct`、`selfhost/ct-ast/frontend/parse/ParseSupport.h.ct`。
- **实现要点**：
  - 首选把 `own_base` 改为与 `Symbols::push_scope` 同源的动态数组；或加显式上限并在 `push_scope`/`pop_scope` 双向校验。
  - 确认 `own_decl/own_kind/own_var` 由 `nowner < 4096` 保护，不需要一并扩容，但要在注释说明。
  - 解析器错误路径不得继续写入。
- **依赖**：F00。
- **验收判据**：
  1. ASAN 构建的种子跑 `nested_loop150.ct`：退出非 0、输出 Ct 诊断、**无** `AddressSanitizer`/UBSAN 文本。
  2. 255 层嵌套仍可编译；256/257 层按设计报错（若选动态方案则均可编译）。
  3. `bash selfhost/check-all.sh`、`check-sanitizers.sh` 全绿。
  4. `gen-seed.sh` 后 `check-seed.sh` 两轮重建字节一致。
- **兼容性**：若选硬上限，必须验证 `test/ast` 与 `test/cases` 无超过上限的合法用例。

#### F02a SEC-06 安装器强制校验（无签名部分）

- **目标**：先建立“下载即校验、默认不可漂移”的 fail-closed 链路。
- **改动**：`install.sh`、`selfhost/make-dist.sh`；必要时新增 `bootstrap/SHA256SUMS`。
- **实现要点**：
  - 脚本顶部固定 `CT_DEFAULT_REF=v1.1.0`（当前仓库最新且唯一可下载的 tag；`v1.2.0` 尚未打）。`v1.2.0` tag 落地时，在同一发布 PR 把它改成 `v1.2.0` 并重出 dist，写进 release checklist，禁止“打到哪个算哪个”。
  - 对外参数保持 `-V/--version`，并加 `--ref` 作为同义别名；两者都只接受 `vX.Y.Z` tag 或 40 位 commit SHA。分支名（含 `main`）一律拒绝，错误信息给出 `--version <sha>` 示例。
  - 下载归档后先校验 sha256，再解包；校验失败立即退出且不写 prefix。
  - prefix 写入统一走 `install_file()` helper（同目录临时名 + `mv -f`，写前 `lstat` 拒绝符号链接），供 F14 复用。
  - `CT_SOURCE_DIR` 本地源码路径保持可用（跳过下载校验，打印“未验签”警告）。
  - 下载 URL 只允许 `https://`；`http://` 直接拒绝，不提供绕过开关。
- **依赖**：F00。
- **验收判据**：
  1. 不带参数安装时落在 `v1.1.0`；日志打印实际 ref 与归档 sha256。
  2. 篡改归档一个字节 → 安装器非 0 退出，prefix 无新增文件，无编译动作。
  3. `-V main`、`--ref main`、任意分支名均被拒绝；`-V v1.1.0` 与 `-V <40-hex>` 正常；`check-install.sh`、`check-dist-install.sh` 绿。
- **兼容性**：删除 `--allow-floating`；`--prefix/--version/--ref` 其余语义不变；默认值从 `main` 改为固定 tag 属于有意的行为变更，README 与安装提示同步。


#### F02b SEC-06 发布签名（依赖 F02a/F16）

- **目标**：建立可验证的信任根，安装器验签失败即拒绝。
- **改动**：`dist/` 发布流程、`.github/workflows/release.yml`、`install.sh`、`keys/release.pub`。
- **实现要点**：
  - **采用 OpenSSH `ssh-keygen -Y`（Ed25519），不引入 minisign/cosign 或任何新库。** 已验证本机 OpenSSH 10.5p1 可用：`ssh-keygen -Y sign -f key -n ct-release SHA256SUMS` → `SHA256SUMS.sig`；`ssh-keygen -Y verify -f allowed_signers -I release -n ct-release -s SHA256SUMS.sig < SHA256SUMS` 返回 0。
  - 只签 `SHA256SUMS`，不逐文件签；namespace 固定 `ct-release`，signer identity 固定 `release`。
  - 公钥内置 `install.sh` 并同步 `keys/release.pub`；安装器在临时目录生成 `allowed_signers`（`release <pubkey>`），验签通过后才解包。
  - 私钥放 GitHub `release` environment secret（`CT_RELEASE_SSH_KEY`，可选 passphrase 走 `CT_RELEASE_SSH_KEY_PASSPHRASE`）；工作流写入 0600 临时文件并在结束时删除。
  - 运行环境没有 `ssh-keygen` 或不支持 `-Y` 时 **fail-closed**，提示安装 OpenSSH ≥ 8.0；不静默降级到“只校验 sha256”。
  - 开发/验收用测试密钥；仓库内测试公钥标注 `TEST KEY - DO NOT SHIP`，正式发布前由 Owner 注入生产公钥；轮换步骤写入 `docs/`。
  - `CT_INSECURE_SKIP_VERIFY=1` 仅本地且醒目告警，CI 禁止。
- **依赖**：F02a、F16。
- **验收判据**：
  1. 替换 `SHA256SUMS` 或 `SHA256SUMS.sig` 任一字节 → 安装失败，prefix 无新增。
  2. 测试密钥签名的 `SHA256SUMS` 验签通过并完成安装。
  3. 把 `ssh-keygen` 从 PATH 移除 → 安装失败并给出明确提示，不落到仅 sha256。
  4. `keys/release.pub` 与 `install.sh` 内置公钥逐字节一致；轮换文档包含旧钥保留/新钥生效步骤。
- **兼容性**：无签名旧版本安装明确提示，不静默降级。


#### F03 SEC-02 `cflags/ldflags` 二次注入

- **目标**：包元数据永远不能改变命令结构。
- **改动**：`selfhost/ct-ast/tool/pkg/Pkg.h.ct`（建议命令）、`selfhost/ct-ast/frontend/module/Module.h.ct`、`ModuleBoundary.h.ct`（`ct_cmd_raw`）。
- **实现要点**：
  - `ct build --cflags` 接收结构化 token 列表，按空白切分后**逐 token** 做 shell 引用；拒绝含 `; | & $ \` > < \n` 等元字符的 token（或整体拒绝）。
  - `ct install` 打印建议命令时同样逐 token 引用，不再把整串塞进一个单引号。
  - 保留 `-D`/`-I`/`-L`/`-l` 常见形式。
- **依赖**：F00。
- **验收判据**：
  1. 恶意包 `cflags = -O1 ; touch /tmp/x; #`：`ct install` 输出不含可执行的分号结构；执行建议命令后 `/tmp/x` 不存在，且 `-O1` 生效。
  2. `--cflags "-DFOO=1 -Iinclude"` 正常编译；`--ldflags "-Llib -lfoo"` 正常链接。
  3. `bash selfhost/check-all.sh` 与 `test/pkg/run.sh` 绿。
- **兼容性**：含空格的单参数（如 `-I"inc dir"`）若无法安全切分，明确报错并给替代写法。

#### F16 SEC-16 Release 加固

- **批次**：B1（F02b 的前置）。
- **改动**：`.github/workflows/release.yml`。
- **要点**：`environment: release`（required reviewers）、细化 `permissions`（默认 `contents: read`，仅发布 job 提权）、禁止 `--clobber`、已存在 release 拒绝覆盖、签名（与 F02b 同一 OpenSSH `ssh-keygen -Y` + `ct-release` namespace）；`workflow_dispatch` 的 tag 必须存在于受保护 ref。
- **验收**：同一 tag 二次发布失败；未审批无法发布；测试密钥签名可验。
- **依赖**：F02b 复用本卡的签名设施。

### B2（P1）

#### F04 SEC-05 `version` 路径穿越

- **目标**：store 写入永远限制在 `$CT_HOME/pkg/` 内。
- **改动**：`selfhost/ct-ast/tool/pkg/Pkg.h.ct`（`read_manifest`、`pkg_store_dir`、`ct.lock` 解析）。
- **实现要点**：`version` 仅允许 `[0-9A-Za-z._+-]`，拒绝空、`..`、`/`、`\`；计算目标路径后 `realpath` 前缀校验；lock 行同样校验。
- **依赖**：F00。
- **验收判据**：
  1. `version = ../../../../../escaped` → 在 mkdir 前报错，`$CT_HOME` 外无任何新增文件/目录。
  2. `1.2.3`、`1.2.3-rc.1`、`1.2.3+build.5` 正常。
  3. 手工篡改 `ct.lock` 的 version 含 `..` → `ct build --locked` 拒绝。
- **兼容性**：现有合法版本号全部保留。

#### F05 SEC-09 生成 C 注释注入

- **目标**：源路径进入注释时不可闭合注释。
- **改动**：`selfhost/ct-ast/backend/emit/EmitShell.h.ct`。
- **实现要点**：把 `*/` 替换为 `* /`，或只打印 basename 并做字符白名单；其他生成位置一并排查 `/* … */`。
- **依赖**：F00。
- **验收判据**：
  1. 目录名 `d*/` 可正常编译；生成的 `.c` 首行注释结构完整，注入函数不存在。
  2. `check-goldens-ast.sh` 更新后全绿（仅允许注释文本变化）。
- **兼容性**：生成的注释文本可变，不影响二进制语义。

#### F06 SEC-17 聚合字面量伪造句柄

- **目标**：不能通过聚合字面量伪造 `String`/`Vec` 等句柄的内部头。
- **改动**：`selfhost/ct-ast/frontend/parse/*`（聚合初始化）、`selfhost/ct-ast/frontend/sym/Symbols.h.ct`（句柄字段守护），必要时 `backend/emit`。
- **实现要点**（O3 已定）：
  - `use Drop` 句柄类型的**命名字段**聚合一律拒绝（`String{ .ptr=… }`、`Vec{ .h=… }`），给稳定诊断 `E-TYPE-001`。
  - **位置聚合**对非容器句柄（String/Box 等）拒绝；`Vec`/`Map` 元素列表字面量保留；全零 `{0}` 若现有语料在用则保留。
  - 普通结构体/联合的命名字段聚合不受影响。
  - **与 LANG-45 的次序：F06 先落，LANG-45 后落。** F06 独占 `E-TYPE-001` 并在聚合初始化检查器入口落守护；LANG-45 复用同一入口与 `tool/diag/Diag.h.ct` 映射，使用 `E-TYPE-002` 表示“该形态暂不支持”，且不得放宽 F06 的守护。两个码都按 `docs/diagnostics/codes.md` 的追加规则登记（当前 `E-TYPE` 域为空，`001/002` 可用）。
- **依赖**：F00。不依赖 LANG-45；LANG-45 反过来以 F06 为前置。
- **验收判据**：
  1. `String s = { .ptr = buf, .len = 4 };` 与 `String s = { buf, 4 };` 均编译失败，`--diag-codes` 输出 `[E-TYPE-001]`；ASAN 探针不再产生越界。
  2. `Person p = { .name = "x", .age = 1 };`、`Vec<String> v = { "a".to_string() };` 仍可编译运行。
  3. `check-ast.sh`、`check-semantics.sh`、`test/docs/check-docs.py` 全绿（码表与源码字面量一致）。
- **兼容性**：这是唯一会拒绝既有写法的 P1 项；若仓库/示例中存在命名字段构造句柄，先迁移再启用诊断。LANG-45 若先于 F06 合入，F06 rebase 后在结构化通道入口加同一守护，诊断码顺延为下一个空闲号并同步码表。


#### F07 SEC-11/12 git URL 与索引校验

- **目标**：URL 只能是数据，不能变成 git 选项；索引与依赖走同一校验器。
- **改动**：`selfhost/ct-ast/tool/pkg/Pkg.h.ct`（`git_url`、`fetch_git`、`get_spec`、`index_row_check`）。
- **实现要点**（O4 已定）：
  - 统一 `pkg_url_validate()`：允许 `https://`、`ssh://`、`file://` 与 POSIX 本地绝对/相对路径；拒绝 scp-like（`git@host:path`）、前导 `-`、`ext::`、空串、控制字符；`http://`、`git://` 默认拒绝，仅 `CT_ALLOW_INSECURE_GIT=1` 放行并告警。
  - 所有 git 子命令在 URL 前加 `--`（先在目标 git 版本验证 `git clone -- <url> <dir>` 可用）。
  - `index_row_check` 调用同一校验器。
  - 交付 SEC-11 端到端探针 `test/security/sec11-real-git.sh`（真实 git + 受控 ssh 远端）。
- **依赖**：F00。
- **验收判据**：
  1. `dep = --upload-pack=…`、索引行 `--upload-pack=…`、`git@host:path` 均被拒绝并给出迁移示例。
  2. `https://`、`ssh://`、`file://`、本地 `./pkg` 正常；`http://`/`git://` 未设开关时拒绝。
  3. 真实 git 日志/执行证明 URL 前有 `--`，且无选项形态；SEC-11 探针按 §7 规则出结论。
  4. `test/pkg/run.sh` 绿。
- **兼容性**：不再接受 `ext::`、scp-like、明文 `http`/`git`；README/文档同步迁移说明。

### B3（P2）

#### F08 SEC-03 缓存产物完整性

- **目标**：缓存命中必须验证产物未被篡改。
- **改动**：`selfhost/ct-ast/tool/cache/Cache.h.ct`、`selfhost/ct-ast/frontend/module/Module.h.ct`。
- **实现要点**：key 增加产物摘要（生成 C 的 sha256/FNV），命中时重算并比对；不一致则重建。
- **依赖**：F00。
- **验收判据**：保留 key、改写 `.ctbuild/hello.c` → 必须重建；源码不变时仍命中（可观测“cache hit”日志）。
- **兼容性**：缓存格式变化，首次构建全量重建可接受。

#### F09 SEC-04 安全写产物

- **目标**：`.ctbuild` 或其内文件为符号链接时拒绝写入。
- **改动**：`selfhost/ct-ast/frontend/module/Module.h.ct`、`selfhost/ct-ast/backend/emit/Emitter.h.ct`、`ModuleBoundary.h.ct`。
- **实现要点**：目录与目标文件均 `lstat`；目标存在且非普通文件 → 报错；用 `open(O_CREAT|O_EXCL|O_NOFOLLOW)` 或临时文件 + `rename`。
- **依赖**：F00；与 F14 不存在共享代码（F09 是 C 侧写入，F14 是 shell 安装器）。
- **验收判据**：`.ctbuild -> /tmp/x`、`.ctbuild/hello.c -> victim` 均报错且 victim 不变；普通构建不受影响。
- **兼容性**：无。

#### F10 SEC-07 表达式递归深度

- **目标**：深嵌套返回诊断，不 SIGSEGV。
- **改动**：`selfhost/ct-ast/frontend/parse/Expr.h.ct`（`parse_unary`/`parse_postfix`/`parse_primary`）。
- **实现要点**：解析器上下文增加统一 `depth` 计数，进入/退出成对；上限可配置且默认覆盖现有 corpus；错误带位置。
- **依赖**：F00。
- **验收判据**：`p_5000.ct` 退出非 0、无信号；1000 层可编译；`check-ast.sh` 绿。
- **兼容性**：上限取 corpus 最大深度的 ≥ 2 倍。

#### F11 SEC-08 struct 查找复杂度

- **目标**：5 万链式 struct 从分钟级降到秒级。
- **改动**：`selfhost/ct-ast/frontend/sym/Symbols.h.ct`。
- **实现要点**：`find_struct` 改为哈希索引；`add_struct` 复用索引；保持“后声明覆盖/遮蔽”语义。
- **依赖**：F00。
- **验收判据**：50k 链 ≤ 5s（参考机）；25k/12.5k 时间比 ≤ 2.5×；输出与基线一致。
- **兼容性**：符号查找结果必须逐字节一致。

#### F12 SEC-10 包树符号链接

- **目标**：包内链接不得把包外文件带进 store。
- **改动**：`selfhost/ct-ast/tool/pkg/Pkg.h.ct`（`copy_tree`/`copy_file`）。
- **实现要点**：`lstat`；拒绝符号链接（或只复制链接本身并做目标前缀校验）；拒绝绝对/`..` 目标。
- **依赖**：F00。
- **验收判据**：`leak -> ~/.ssh/id_rsa` 的包被拒绝或链接不跟随；store 内无 secret；正常包安装不变。
- **兼容性**：合法的包内相对链接若需支持，必须限制在包根内并补用例。

#### F13 SEC-13 `--emit-c` 打印引用

- **目标**：打印的命令可安全复制执行。
- **改动**：`selfhost/ct-ast/frontend/module/Module.h.ct`。
- **实现要点**：所有路径与 flag 走 `ct_text_quote`；一行一条命令。
- **依赖**：F00；F03 的引用工具可复用。
- **验收判据**：outdir/文件名含空格、`;`、`$()` 时，打印命令执行后行为正确且无额外命令。
- **兼容性**：无。

#### F14 SEC-14 安装器符号链接

- **目标**：`cat > "$prefix/ct"` 不跟随预置链接。
- **改动**：`install.sh`。
- **实现要点**：写前 `test ! -L "$prefix/ct"`；写临时文件后 `mv -f`（rename 替换链接本身）；所有 prefix 写入统一走 helper。
- **依赖**：F00、F02a（同一 `install.sh`，必须后置；复用 F02a 的 prefix 安全写 helper）。
- **验收判据**：预置 `prefix/ct -> victim` → 安装报错且 victim 不变；正常安装成功；`check-install.sh` 绿。
- **兼容性**：无。

### B3+（本迭代收口）

#### F17 SEC-S1/S3 整型溢出

- **改动**：`bootstrap/ct-ast/Vec.c`（经 selfhost 源修正后重建）、`selfhost/ct-ast/**/Vec.h.ct`、`lib/core/Vec.h.ct`。
- **要点**：容量与 `n*sizeof` 用 `size_t` + 上界检查；失败返回错误/受控 abort，不死循环。
- **验收**：`set(INT_MAX)`、`Vec::from(a, INT_MAX)` 不挂起、UBSAN 无 `signed-integer-overflow`；正常路径不变。
- **依赖**：F00。

### B3++（本迭代）：F19a 语言 fail-closed（§6.1/§6.2）

- **改动**：`Lexer.h.ct`、`Expr/Stmt`、`ParseSupport.h.ct`、`Symbols.h.ct`、`backend/emit/*`、`Diag.h.ct`、`docs/diagnostics/codes*.md`。
- **要点**：
  - 内嵌 NUL、未闭合块注释、整型字面量溢出、trigraph、字符串裸换行 → 稳定诊断（已完成部分见交付记录）。
  - **不改 mangle/ABI**：`stable-subset` 冻结生成 C 名；长度前缀/转义/`__ct_ns_` 均需 ADR+MAJOR，本迭代不做。
  - **`E-PARSE-022`**：build 级 `CNameRow` 登记 `cname → src/file/line/space/linkage/unit`，同一次 `ct build` 内同 C 名不同源名即硬错；`ns_src` 保存 `a::b` 源名。
  - **`E-PARSE-021`**：`__attribute__`、`__asm__`、`__typeof__`、`__inline__`、`__restrict`、`__volatile__` 在所有声明名引入点硬错；**`W-NAME-002`** 对其余 `__*`/`_[A-Z]*` 告警；属性语法与 `#ct-raw` 不动。
- **验收**：`b2_ns`/`b2_root` 同一次 build 在调 `cc` 前报 `E-PARSE-022`；同单元根声明在 namespace 前同样报错；`b2_id_inline` 与 `__attribute__` 报 `E-PARSE-021`；`__foo`/`_Bar` 报 `W-NAME-002`；`54_attribute`/raw 绿；正常产物逐字节不变；跨进程同名残余写卡。
- **依赖**：F00；与 F10 共用 `Parser.h.ct`，与 F05/F13 共用 emit，按 F10→F19a、F05/F13→F19a 合并。

### 下一迭代（P3）：F15、F18、F19b、F20

#### F15 SEC-15 CI 下载校验

- **改动**：`.github/workflows/ci.yml`。
- **要点**：Renode/FreeRTOS 固定 URL + sha256，校验失败即 job 失败；禁止 `latest`。
- **验收**：篡改/缺失校验和 → job 红；正常 job 绿。
- **依赖**：F00。

#### F18 SEC-S5 与门禁插桩

- **改动**：`selfhost/check-sanitizers.sh`、`selfhost/check-tsan.sh`、`test/fuzz/run.sh`。
- **要点**：fuzz 构建加 `-fsanitize=address,undefined`；TSan 不可用改为非 0（或显式 `--allow-skip` 才 0）；负向用例校验诊断码；至少一个 job 开 leak detection；UAR 语料级编译插桩（clang）或明确记录仅单夹具。
- **验收**：注入已知越界/泄漏 → 门禁红；正常运行时间 ≤ 15 分钟。
- **依赖**：F00。

#### F19b 包/store 与安装（§6.3/§6.4）

- **改动**：`Pkg.h.ct`、`install.sh`、`.github/workflows/*`。
- **要点**：
  - digest 纳入权限位与空目录；store 目录 0700、文件 0600；`ct.lock` URL 脱敏。
  - `install.sh` 破坏性操作前完成全部输入校验；顶层目录必须唯一；`wget` 加超时；`tar --no-same-owner`。
  - workflow `uses:` 钉 commit SHA，所有 workflow 声明最小 `permissions`。
- **验收**：`chmod` 后 digest 不等；store 权限为 0700/0600；lock 无 token；多顶层目录安装拒绝；CI 权限审计通过。
- **依赖**：F00。

#### F20 §4 API 边界（文档 + 数据 API）

- **改动**：`lib/core/Str.shim.h`（/`Str.h.ct`）、文档。
- **要点**（O5 已定）：新增数据-only `write`/`puts`；`print` 文档显著标注 `%n` 风险；**不改** `print` 语义；`ct_str_view`/`Vec::from` 本迭代保留公开，只在文档标注“按契约调用”。
- **验收**：文档含安全警示；新增 API 有测试；`print` 与既有公开 API 行为不变。
- **依赖**：F00。

## 5. 验收证据格式

每个任务卡在 PR 描述中附：

```text
任务：F01 / SEC-01
基线失败证据：bash test/security/run.sh → EXPECTED-FAIL SEC-01（附日志）
修复后：bash test/security/run.sh → PASS SEC-01
门禁：check-all/check-warnings/check-sanitizers/check-seed 全绿（附末行）
兼容性：test/ast 全量通过；新增负向用例 N 条
```

## 6. 完成定义（DoD）

1. `SEC-01…SEC-17` 全部有对应任务卡；本迭代完成 P0/P1/P2 + F16 + F17 + F19a，其余 P3（F15、F18、F19b、F20）排入下一迭代并保留 ID。
2. `test/security/run.sh` 全绿，且每个 ID 都有“修复前失败、修复后通过”的记录。
3. 最终 HEAD 上统一门禁全绿；`bootstrap/` 与 `MANIFEST` 一致。
4. 所有新增/变更行为有文档（README、spec 或本排期关联章节）。
5. 无 `TODO`/`FIXME` 遗留；无静默降级路径。
6. 报告第 10 节的“未验证”项在任务卡中显式标注，不当作已完成。

## 7. 已定决策（无阻塞）

| 编号 | 结论 | 理由 | 影响任务 |
| --- | --- | --- | --- |
| O1 | **OpenSSH `ssh-keygen -Y`（Ed25519）**，namespace `ct-release`，只签 `SHA256SUMS`；公钥内置 `install.sh` 并同步 `keys/release.pub`；私钥进 `release` environment secret；缺 `ssh-keygen`/不支持 `-Y` 时 fail-closed | 本机无 minisign/cosign，且规约不许引入新依赖；`ssh-keygen` 随 OpenSSH 提供，已实测 10.5p1 可签可验，签验均为单命令、离线 | F02b、F16 |
| O2 | `CT_DEFAULT_REF=v1.1.0`（当前最新且唯一可下载 tag；`v1.2.0` 未打）；`-V/--version` 与 `--ref` 同义，只收 tag 或 40 位 SHA；分支名（含 `main`）拒绝；`v1.2.0` tag 落地时同 PR 改默认值并重出 dist | 默认值必须指向真实存在的产物；写死版本可复现，避免 `main` 漂移 | F02a |
| O3 | **F06 先落，LANG-45 后落**；F06 独占 `E-TYPE-001`，LANG-45 用 `E-TYPE-002`；两者共用聚合初始化检查器入口与 `Diag` 映射，LANG-45 不得放宽 F06 守护 | F06 小、可独立验收；LANG-45 是 L 规模特性，若反向依赖会让安全修复被特性卡住 | F06、LANG-45 |
| O4 | 不接受 scp-like；默认只允许 `https/ssh/file/本地`；`http/git` 需 `CT_ALLOW_INSECURE_GIT=1` | 显式 scheme 才能白名单校验 | F07 |
| O5 | 不做破坏性拆分；只加数据-only API + 文档 | spec 已声明，破坏性变更需语言提案 | F20 |
| O6 | 本迭代 B0–B3 + F17 + F19a（F16 已进 B1）；下迭代 F15/F18/F19b/F20 | F16 解 F02b 依赖；F17 是种子内存安全；F19a 于 2026-12-01 改判进本迭代 | 批次终点 |
| O7 | **批次只约束合并顺序，不约束开工**；无 §8 所列真实冲突的卡可并行开发，合并时 rebase | 避免把“批次编号”误当硬阻塞；执行方可以提前并行 | 全部 |
| O8 | **实施阻塞不等待项目组**：执行方开 subagent 做一次 battle，按结论推进，并把结论与依据送主张方判定；不认可则按主张方替代口径改 | 减少等待；主张方保留语义与风险裁定权 | 全部 |
| O9 | F14 后置到 F02a 之后（同一 `install.sh`，复用其安全写 helper）；F09 与 F14 无共享代码，取消原“共享封装”说法 | C 侧写入与 shell 安装器无法共用实现；先避免同文件双改 | F09、F14 |
| SEC-11 | F07 合并前提交真实 git 探针；证明则升 S2，超期未证则降 S3 加固关闭；修复不等待 | 不以假 git 证据定级，同时不阻塞修复 | F07 |

> 报告原文的 `minisign/cosign` 修复建议由 O1 取代；执行方一律以本节为准，不因报告措辞回退。

**迭代终点**：B3 与 F17 合并、统一门禁全绿、seed 双轮重建一致。

## 8. 并行/串行矩阵

### 8.1 必须串行（真实文件或语义冲突）

| 串行链 | 共享物 | 原因 | 允许的并行边界 |
| --- | --- | --- | --- |
| F02a → F02b → F14 →（下迭代）F24 | `install.sh` | 同文件；F02b 依赖 F02a 的下载/校验形态，F14 复用 F02a 的 prefix 安全写 helper | F14 可在 F02a 分支上先写补丁，合并后置；F02b 可用测试密钥先开发 |
| F16 → F02b | `.github/workflows/release.yml`、签名 secret | F16 先定 environment/permissions 与密钥注入点，F02b 消费 | F02b 的验签逻辑可先落地，workflow 合并后置 |
| F03 → F04 → F07 → F12 | `selfhost/ct-ast/tool/pkg/Pkg.h.ct` | 同一文件；F07 的 `pkg_url_validate()` 被 F12 复用 | 各自分支可并行开发，合并按此序 rebase；合并后重跑探针 |
| F06 → LANG-45 | 聚合初始化检查器、`tool/diag/Diag.h.ct` | 同一入口与诊断码追加；F06 先占 `E-TYPE-001` | LANG-45 可先做设计与夹具，代码待 F06 |
| 所有改 `selfhost/ct-ast/**` 的卡 | `bootstrap/ct-ast/**`、`bootstrap/MANIFEST.sha256` | 生成物只能由 `gen-seed.sh` 产出，手工解冲突必错 | 开发完全并行；合并串行，每次合并后重生成并跑 `check-seed.sh` |
| F10 ↔ LANG-45 | `frontend/parse/Expr.h.ct`（compound literal） | 同文件不同函数，文本冲突可解但需重跑 | 谁先合谁后 rebase，不构成开工阻塞 |

### 8.2 可以并行（只是批次编号不同）

| 并行组 | 卡 | 说明 |
| --- | --- | --- |
| B1 四条流 | F01、F03、F16、F02a | 文件互不重叠；F01/F03 仅在合并时共享 seed 生成物 |
| B2 四条流 | F04、F05、F06、F07 | F05/F06 文件独立；F04/F07 与 F03 共享 `Pkg.h.ct`，合并串行 |
| B3 六条流 | F08、F09、F10、F11、F12、F13、F14 | F09 独立；F12 等 F07；F14 等 F02a；其余可立即开发 |
| 跨批次 | B1 与 B2/B3 | 批次只是合并列车；文件空闲即可开工，合并按 B0→B1→B2→B3→B3+→B3++ |
| P3 | F15 与 F16 | `ci.yml` 与 `release.yml` 不同文件 |
| B3++ | F19a | 与 F10 共用 `Parser.h.ct`、与 F05/F13 共用 emit；按 F10、F05/F13 之后合并 |
| P3 | F18、F19b、F20 | 门禁脚本、安装器、`lib/core` 互不重叠 |

### 8.3 合并规则

1. 每个 PR 只含本卡改动；禁止夹带 README、示例或其他卡的文件（当前工作区已出现的 `README*` 改动必须拆出）。
2. 合并前 rebase 到最新合并列车；同文件链按 8.1 的顺序。
3. 任何 `selfhost` 改动后：`gen-seed.sh` → `check-seed.sh`；生成物冲突一律重新生成，不手工编辑。
4. 同文件后合者必须重跑先合者的探针与门禁，防止语义回退。

## 9. 阻塞排查与兜底（B0–B3 + F17 + F19a）

| 场景 | 处理方案 | 兜底 | 影响卡 |
| --- | --- | --- | --- |
| 本机/CI 无 ASAN/UBSAN 工具链 | `run.sh` 探测 `-fsanitize=address,undefined`，不可用则标记 `SKIP-ENV` 继续其余探针；CI 以 clang+ASAN 为权威 | 用 UBSAN-only 或 release 构建 + 手工 ASAN 复跑，结果附 PR | F00、F01 |
| 探针单次 > 5 分钟 | 两个编译器只构建一次，探针共享；提供 `--fast` 复用已有二进制 | 拆分 `--fast` 与全量两档，CI 跑全量 | F00 |
| 冻结 seed 在干净树构建失败 | 先修 seed/构建脚本，再跑探针；用 `CC` 显式指定 clang | 回退到 `bootstrap/ct-ast/*.c` 直接 cc 构建（ASAN 路径已如此） | F00 |
| 基线已有 PASS（如 SEC-01） | 按“未修复项全红、已修复项 PASS”记录，不要求全红 | 在 F00 证据中单列 PASS 项，作为已修证明 | F00、F01 |
| F01 动态扩容破坏 seed/ABI | 以 `gen-seed.sh` 重建为准；只改 selfhost 源 | 改用固定上限 4096 + 稳定诊断（原计划允许的第二路线） | F01 |
| F01 上限与 `own_var[4096]` 不一致 | `nowner` 先受 4096 保护，`own_base` 上限 ≥ 4096；注释写明 | 统一两个上限为 4096，超限报 E-MEM | F01 |
| F03 cflags 含空格/引号无法安全切分 | 实现最小 shlex（空白分隔 + 单/双引号）；不支持的形态明确报错 | 提供 `--cflags-file`（每行一个 token）作为逃生口 | F03 |
| F03 合法宏值含 shell 元字符被误杀 | 先 token 化再逐 token 校验，只拒绝分号、管道、`&`、`$`、反引号、重定向与换行 | 用 `--cflags-file` 传原始 token | F03 |
| F16 environment/reviewers 只能仓库设置，PR 无法自证 | PR 改 workflow，合并后由 Owner 按清单配置；附配置项与截图 | 至少保留 `contents: read`、tag protection、禁 `--clobber`，残余风险记入卡 | F16 |
| F02a 的 v1.1.0 没有 `SHA256SUMS` 资产 | F02a 生成并上传；安装器内置该 tag 归档的预期 sha256 | 若旧 tag 无法补资产，默认改指首个带校验和的 tag（v1.2.0），在它未打前要求显式 `-V` | F02a |
| 目标机无 `shasum`/`sha256sum` | 探测两者，都缺则 fail-closed 并提示 | 用 `openssl dgst -sha256`；再缺则拒绝安装 | F02a |
| 目标机无 `ssh-keygen -Y`（< OpenSSH 8.0） | fail-closed，提示安装 OpenSSH ≥ 8.0；不静默退化为仅 sha256 | 仅允许 `CT_SOURCE_DIR` 本地构建（打印“未验签”警告），CI 禁止 | F02b |
| F02b 私钥 secret 缺失/无权限 | release workflow 预检 secret，缺失即失败；开发用测试密钥 | 手动发布用本地密钥签，仍跑同一 `-Y verify` | F02b |
| F02b 私钥带 passphrase，CI 无法非交互签名 | 发布钥使用无 passphrase 的专用密钥，只存 environment secret；本地发布用 `ssh-agent` | workflow 用 `ssh-agent` + `SSH_ASKPASS` 注入 passphrase；仍失败则手动签名上传 | F02b |
| 公钥轮换导致旧安装器不认新签名 | `allowed_signers` 同时放新旧两把钥，保留一个发布周期 | 发布说明要求重跑最新 `install.sh` | F02b |
| F04 合法版本号含 `/` 或其他字符 | 明确拒绝并给允许字符集 `[A-Za-z0-9._+-]`；不做静默归一化 | 提供 `ct pkg migrate-version` 迁移工具（可下迭代） | F04 |
| F05 转义改变既有 goldens | 更新 goldens，只允许注释文本变化 | 改为 banner 只写 basename，路径不进入注释 | F05 |
| F06 句柄识别漏掉用户 `use Drop` | 以“是否有析构/vtable”判定句柄，不硬编码类型名 | 先覆盖 `String/Vec/Map` + 用户 `use Drop` 类型标记；漏项按 bug 补 | F06 |
| F06 与 LANG-45 同文件/同入口冲突 | 按 O3：F06 先合，LANG-45 rebase 并保留守护 | 若 LANG-45 意外先合，F06 在结构化通道入口加守护，诊断码取下一个空闲号 | F06 |
| F07 拒绝 scp-like 引发迁移抱怨 | 错误信息给 `ssh://` 示例，README/文档同步 | 提供 `ct pkg migrate-url`（下迭代），不恢复 scp-like | F07 |
| F07 受限环境做不出真实 git 端到端 | 用本地 sshd 或 `git daemon` 构造受控远端 | 按 SEC-11 规则：超期未证降 S3 关闭，修复照常合入 | F07 |
| 目标 git 不支持 `clone -- <url>` | 探测 git 版本；支持则加 `--` | 用严格 URL 校验 + `-c protocol.ext.allow=never`，不把 URL 当选项 | F07 |
| F08 产物摘要成本高 | 用 FNV/快速摘要 + size/mtime，必要时只摘要生成 C | `CT_NO_CACHE=1` 默认关闭缓存，正确性优先 | F08 |
| 缓存格式变更导致旧缓存被误用 | key 加格式版本前缀，旧缓存自动失效 | 删除 `.ctbuild/.ctcache` 后全量重建 | F08 |
| F09 `O_NOFOLLOW` 平台差异 | `lstat` 目标 + `open` 后 `fstat` 校验同一 inode；目录用 `openat` | 临时文件 + `rename`（替换链接本身，不跟随） | F09 |
| F10 深度上限误伤合法深层表达式 | 上限取 corpus 最大深度 2×，提供 `--max-depth` | 默认 4096，超限给稳定诊断；不改递归结构 | F10 |
| F11 哈希索引改变遮蔽语义 | 保留插入顺序链，哈希只做加速；命中后按原规则消歧 | 线性查找 + 最近命中缓存，先消除重复全扫 | F11 |
| F12 合法包内相对链接被误杀 | `realpath` 前缀校验，只允许包根内目标 | 默认拒绝所有链接并文档说明，需要时再加白名单 | F12 |
| F13 跨平台引用差异 | 只承诺 POSIX shell；Windows 不在 `install.sh` 范围 | 打印命令同时提供 `--print-cmd=json` 结构化输出 | F13 |
| F14 原子替换在 macOS/Linux 行为差异 | 同目录临时文件 + `mv -f`；写前 `lstat` 拒绝链接 | `install -m 0755` 到临时名再 rename | F14 |
| F17 `n*sizeof` 仍可能溢出 | 先查 `n > SIZE_MAX / sizeof(T)` 再分配；统一 `ct_alloc_array` | 失败返回错误/NULL 并给诊断，禁止静默截断与 UB | F17 |
| 生成物（seed/MANIFEST）合并冲突 | rebase 后重新 `gen-seed.sh`，不手工解冲突 | 冲突无法自动消除时，以最终 selfhost 源为准整份重生成 | 全部 selfhost 卡 |
| 新增诊断码被 docs 门禁拒绝 | 同一 PR 更新 `docs/diagnostics/codes.md` 与源码映射，跑 `check-docs` | 取该域下一个空闲号；不得复用或改号 | F06、F19a |
| 参考机性能不达标（F08/F11） | 用相对倍率（如 25k/12.5k ≤ 2.5×）而非绝对秒数，记录机器型号 | 放宽到“不劣于基线 2×”并在卡中记录，功能正确优先 | F08、F11 |
| issue 台账 g6 校验失败 | 按仓库字段/状态闭集修正，保持 `open` 直到 REV 复核 | 先修卡片再改代码，禁止绕过 g6 | 全部 |

## 10. 协作规则：阻塞即 battle，不等待

1. **触发**：遇到 §9 未覆盖的阻塞、规格歧义、验收冲突、工具/环境缺失、上游行为不明，或存在两个以上可行实现路径。
2. **动作**：执行方**不向项目组等待确认**，立即开一个 subagent 做一次 battle：
   - 给出至少两个方案、各自证据（代码/实测/文档）、影响面、回滚方式；
   - 限时一轮（≤30 分钟），结论必须可执行；
   - battle 只允许在临时目录验证，不得改仓库。
3. **推进**：按 battle 结论实现并提交 PR，不因等待裁定而停摆。
4. **上报**：把以下内容发给主张方（贴到会话或 issue 卡“处置”段）：

```text
阻塞：<一句话>
选项：A ... / B ...
证据：<命令、输出、文件行号>
结论：<选哪个，为什么>
影响：<行为/兼容性/风险>
回滚：<如何撤回>
```

5. **裁定**：主张方接受 → 记录并继续；不接受 → 给出替代口径，执行方按替代口径改（必要时补一个 PR）。
6. **边界**：battle 不得降低严重度、不得跳过门禁、不得手改 `bootstrap/`、不得改变卡片的对外验收语义；超出实现路径的变更仍由主张方裁定。
7. **兜底**：battle 无结论时按 §9 对应行的“兜底”执行，并在卡上标“待追认”；不因此停工。

