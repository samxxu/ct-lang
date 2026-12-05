# REF-1 W6d 回滚预案

> 本轮未 push、未 tag，所有提交只在 `issue/ref1w6d` 本地。回滚以
> **`git revert` 单批**为主；整体放弃用 `git reset --hard cc48bdff5`。
> 迁移与 R6-fn 两片互不依赖，单独回退任一片，另一片与门禁保持绿。

## 0 本轮提交

```console
$ git log --oneline cc48bdff5..HEAD
96b343110 refactor(ref1): R6-fn pkg_index_refresh 450→≤250
70318d2de test(ref1): R6-fn 函数 ≤250 红（pkg_index_refresh）
f82909167 refactor(ref1): R6-tree 物理迁移 19→14 模块目录
86fa61d71 tools(ref1): 迁移脚本修正 namespace 词元与 shim 文件
b1b731bbf tools(ref1): module_check 支持 root 声明 + types.tsv 移到 selfhost/
8e9c84385 tools(ref1): 14 模块物理迁移脚本
90c25916a test(ref1): R6-tree 14 目录迁移红
54ec7c43a docs(ref1): D-048/D-049 记录式签收（D-048 选 B）
```

## 1 R6-fn 单独回滚

```console
$ git revert --no-edit 96b343110
$ python3 tools/fn_size.py --all --max 250 | grep pkg_index_refresh
fn_size: FAIL: pkg_index_refresh in pkg/Pkg.h.ct is 450 lines (cap 250), at line 425
```

`git revert` 会同时恢复 `bootstrap/` 的对应字节与 `docs/history/p88_metrics.md`
的 `emitted_after`；无需再跑 `gen-seed.sh`。

## 2 迁移单独回滚

```console
$ git revert --no-edit 86fa61d71 b1b731bbf 8e9c84385 f82909167
$ python3 tools/module_check.py --tree ; echo rc=$?
rc=1
$ find selfhost/ct-ast -maxdepth 1 -mindepth 1 -type d | sort
selfhost/ct-ast/backend
selfhost/ct-ast/build
selfhost/ct-ast/frontend
selfhost/ct-ast/program
selfhost/ct-ast/runtime
selfhost/ct-ast/semantics
selfhost/ct-ast/tool
```

回退顺序必须 **`f82909167` 先于其工具/脚本前置提交**，或反向一次性
revert 四个提交（如上）；否则 `module_check` 会暂时读不到 `root` 键。
回退后 `bootstrap/` 由同一 revert 恢复为 W6c 的 seed；若手工改过 seed，
用 `git checkout cc48bdff5 -- bootstrap` 再 `check-seed.sh`。

## 3 文档签收单独回滚

```console
$ git revert --no-edit 54ec7c43a
$ grep -n "状态：" docs/decisions/D-048.md docs/decisions/D-049.md
docs/decisions/D-048.md:4:- 状态：**proposed ...
docs/decisions/D-049.md:4:- 状态：**proposed ...
```

## 4 整体放弃

```console
$ git reset --hard cc48bdff5
$ bash selfhost/check-seed.sh
check-seed: OK (...)
```

未 push，无需远端回滚；工作树内的 `.temp/` 证据日志不随 reset 删除，
可保留作本轮红证。

## 5 回滚后的验收

任何单批回滚后至少复核：

```console
$ python3 tools/module_check.py --check --recursive   # 回滚迁移后为 19 声明
$ sh test/ref1/run.sh
$ bash selfhost/check-seed.sh
$ bash selfhost/check-ast.sh
```
