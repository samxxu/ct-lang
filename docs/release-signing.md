# 发布签名密钥：生成、注入、备份、轮换与失效

`install.sh` 只安装经过验签的归档：`SHA256SUMS` 由 OpenSSH（Ed25519，namespace
`ct-release`）签名，公钥内置在安装器与 `keys/release.pub` 中，发布作业用
`CT_RELEASE_SIGNING_KEY` 这个 release environment secret 完成签名。

私钥只在两处存在：你的本机与 GitHub 的 environment secret。它**不进仓库、不进
对话、不进 CI 日志**。

## 1. 生成（在你自己的机器上执行）

```sh
ssh-keygen -q -t ed25519 -N '' -C 'ct-release signing key' -f ~/.ssh/ct-release
```

`-N ''` 是刻意的：签名作业无人值守，私钥不带 passphrase。因此 `~/.ssh/ct-release`
必须放在有磁盘加密与登录口令的机器上。

生成后确认公钥形状（一行，`ssh-ed25519 AAAA...`）：

```sh
cat ~/.ssh/ct-release.pub
```

## 2. 注入 release environment secret

在仓库里建好 `release` environment（Settings → Environments → release，配置
required reviewers），然后：

```sh
gh secret set CT_RELEASE_SIGNING_KEY --env release < ~/.ssh/ct-release
```

secret 的内容是私钥文件全文（`-----BEGIN OPENSSH PRIVATE KEY-----` 起的整段）。
发布作业会把它写到 `$RUNNER_TEMP` 的临时文件、签名后立即删除。

## 3. 把生产公钥换进仓库

两处必须一致：安装器里的内置公钥与 `keys/release.pub`。

```sh
pub=$(cat ~/.ssh/ct-release.pub)
printf '%s\n' "$pub" > keys/release.pub
python3 - "$pub" <<'PY'
import sys, pathlib
pub = sys.argv[1]
p = pathlib.Path('install.sh')
src = p.read_text()
head, sep, tail = src.partition("release_pubkey=${CT_RELEASE_PUBKEY:-'")
assert sep, 'the embedded key line moved'
body, sep2, rest = tail.partition("'}")
assert sep2, 'the embedded key line moved'
p.write_text(head + sep + pub + sep2 + rest)
PY
git diff --stat install.sh keys/release.pub
```

改完之后 `grep -n 'ssh-ed25519' install.sh keys/release.pub` 的两行应完全相同，
且不再出现 `TEST KEY - DO NOT SHIP`。

## 4. 离线备份

- 私钥离线保存两份：一份在密码管理器（1Password/Bitwarden 附件），一份在离线介质
  （U 盘或纸质二维码），放在两个物理位置。
- 备份内容就是 `~/.ssh/ct-release` 文件本身；不要额外加密成只有单一工具能读的格式。
- 记录创建日期、指纹（`ssh-keygen -lf ~/.ssh/ct-release.pub`）与保管人，写在团队
  密钥台账里；公钥指纹也应写进 `keys/release.pub` 旁边的提交说明。
- 备份后做一次恢复演练：在临时目录还原私钥，跑第 6 节的本地验证命令。

## 5. 轮换与失效

轮换触发点：每年一次、保管人变更、任一备份介质疑似泄露、或私钥所在机器重装。

步骤（顺序不能颠倒）：

1. 生成新键（第 1 节），先注入 secret（第 2 节），确认 `release` 环境已能看到。
2. 用新公钥替换 `install.sh` 与 `keys/release.pub`（第 3 节），提交。
3. 打一个新 tag 并走一次发布，验证新签名能被新安装器验证通过。
4. 旧私钥：从 environment secret 覆盖后即失效；从所有机器与备份介质删除，并在
   台账里标注吊销日期与原因。

失效（疑似泄露）时：立即执行第 4 步、把 `keys/release.pub` 换成新公钥并发版；
已发布 tag 的旧签名仍可被旧公钥验证，因此**不要**改写历史 tag，改为在 release
说明里标注该版本已停止推荐，并让新安装器只认新公钥。安装器没有“跳过验签”开关，
`CT_INSECURE_SKIP_VERIFY=1` 仅供本机调试，CI 与发布流程不得设置。

## 6. 本地验证（不接触私钥也能跑）

签名与验签各一条，用来确认密钥对与 namespace 正确：

```sh
ssh-keygen -Y sign   -f ~/.ssh/ct-release -n ct-release SHA256SUMS   # 生成 SHA256SUMS.sig
ssh-keygen -Y verify -f <(printf 'ct-release namespaces="ct-release" %s\n' "$(cat ~/.ssh/ct-release.pub)") \
  -I ct-release -n ct-release -s SHA256SUMS.sig < SHA256SUMS
```

第二条输出 `Good "ct-release" signature for SHA256SUMS with ED25519 key ...` 即成功；
安装器执行的是同一条检查，缺少 `ssh-keygen` 时直接拒绝安装。
