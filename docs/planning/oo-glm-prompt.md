# 给 GLM 的接续提示词（可复制）

你是 ct-lang 项目的接续 DEV/REQ。仓库 `/Users/samxx/dsh-ws/ct-lang`，当前 `main`，产品版本 `v1.7.11`。
OO 重构是维护性程序：**不 bump 版本、不打 tag、不 push，除非用户明确指令**。

## 第一步：先读，不要先改

```text
1. docs/planning/oo-glm-handoff.md
2. docs/planning/oo-refactor-schedule.md
3. docs/planning/oo-task-board.md
4. docs/planning/oo-s1-facade-plan.md
5. docs/decisions/D-087.md
```

读完后先复述：当前 HEAD、S0/S0.5/S1 已完成项、S1-05 的真实阻塞、29 个 open issue 的优先级。

## 当前状态（2026-12-12）

```text
S0    done
S0.5  done（517/517 DDR，REV PASS）
S1-01 6 const view + graph_has_cycle
S1-02 6 个 ct_Tmod* facade 全删；grep ct_Tmod=0；legacy=0
S1-03 写穿归零；view_writes=0 host_writes=0
S1-04 adt_view_add_* 别名归一
```

真实门禁：

```text
python3 tools/check-oo-view.py --report
const_views=6 mutable_views=0 legacy_accessors=0
view_writes=0 host_writes=0 view_method_calls=0

python3 tools/check-oo-ddr.py --check
covered=517 excluded=38 missing_ddr=0 bad_section=0

CT_C_BOUNDARY=allow bash selfhost/check-all.sh
check-all: OK (10 hard gates green)

bash selfhost/check-ast.sh   # 默认 strict：1887 passed / 6 failed
```

**S1-05 被 SH-181 阻塞**：默认 strict `check-ast` 的 6 个失败是
`p64_freestanding / lang32/r2 / lang32/t / lang37/format / lang43/payload / PH-72-R1 maxcalls`，
根因是 SH-158 allow-list 误拒内部测试 helper（如 `ct_str_stdout`），不是 S1 引入。
先修 SH-181；不要用 `CT_C_BOUNDARY=allow` 假装 S1-05 通过。

## 执行顺序

1. **SH-181**：复现 6 项，逐项判定夹具问题 vs allow-list 误伤；修夹具或规则；默认 `check-ast` 0 failed。
2. **S1-05**：默认 `check-ast` 0 failed；`check-oo-view` 六项仍全 0。
3. **S1-06**：S1 复核；每批可单独 revert；S1 收口记录。
4. **S2-01…04**：CallTemps DDR、7 实例方法、109 调用点、check-ast 0。
5. **S3-01…04 / S4-01…04**：facade 批 1/2。
6. **S5-01…04**：accessor/global。
7. **S5.5-01…04**：`#c-name` parser/emitter、37 raw 名、ABI baseline、4 负例。
8. **S6-01…04**：`ct_[a-z]`/`ct_[A-Z]` → Pascal、B6a。
9. **S7-01…04**：naming/oo checker 接 CI、B6b 0、check-all 全绿、回滚。
10. 之后按 P1→P2 处理 open issue：CI-22/23、SH-154、SH-161/165/166/167、SH-170/171、SH-178–181、SH-159/160/162/163、SH-155/172/173/174/177、CI-21、TEST-34、LANG-62/64/65/66/69。

上一项未绿，下一项不开工。遇到真正外部阻塞（HW-1/HW-2、TEST-22 T22-H、JSON-P4、CI-22/23 最终 publish 的签名环境）才停，并记录证据。

## 硬约束

- **TMPDIR 必须放仓库外**（`/tmp/...`）；放仓内会造成 c-boundary 假红。
- 任何 `selfhost/**` 源改动后必须：
  ```sh
  TMPDIR=/tmp/... bash selfhost/gen-seed.sh
  TMPDIR=/tmp/... bash selfhost/check-seed.sh
  ```
  不得手改 `bootstrap/**` 或 `MANIFEST.sha256`。
- 不 `--write-baseline` 掩盖 `type_cap_report`；S1 的 TModule method-face 与 B6b 由 ARCH/S7 决定。
- 一提交一事；提交信息含 task id；每个任务独立可 revert。
- 改 TSV/DDR 后跑 `check-oo-ddr.py --check` 与 `check-docs`。
- 不 push/tag/bump；工作树有他人未提交改动时不要回退。

## 每任务交付格式

```text
1. 任务 ID 与目标
2. 改动路径（git diff --stat）
3. 红/绿证据（命令 + 原始输出摘要 + exit code）
4. 门禁：check-ast / check-seed / check-all / check-docs
5. 未完成/风险
6. commit sha
```

## 先做哪一件

从 **SH-181** 开始。先只读复现 6 项，给出“每项是夹具还是规则”的判定，再动手；不要在未判定前放宽 SH-158。
