# 指引：RAM 子账号 + 专用 AccessKey（ecs-ci 专用，最小权限）

> 目的：把 ecs-ci（临时 CI ECS 创建/销毁）从主账号 AK 迁到 RAM 子账号，
> 权限面缩到最小。按顺序操作约 5 分钟。
> 现状：主账号 AK（root 级）当前有效，切换完成后主账号 AK 保留或封存均可。

## 1. 创建 RAM 用户

1. 阿里云控制台 → **RAM 访问控制** → 用户 → **创建用户**；
2. 登录名：`ct-ci-runner`（显示名随意）；
3. 访问模式：**只勾选「OpenAPI 调用访问」**（不要控制台登录）；
4. 创建完成后**立即复制** AccessKey ID / Secret（Secret 只显示一次）。

## 2. 授权（最小权限）

为该用户创建自定义策略 `ct-ci-ephemeral-runner`（JSON 直接粘贴）：

```json
{
  "Version": "1",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecs:RunInstances",
        "ecs:DeleteInstance",
        "ecs:DescribeInstances",
        "ecs:DescribeImages",
        "ecs:DescribeInstanceStatus"
      ],
      "Resource": "*"
    }
  ]
}
```

路径：RAM → 权限策略 → 创建策略（脚本编辑器）→ 粘贴 → 然后
**用户 → ct-ci-runner → 权限管理 → 新增授权 → 自定义策略 → 选中 `ct-ci-ephemeral-runner`**。

> 说明：Resource 收紧到具体 VSwitch 需要列 Resource 列表，`*` 在此 5 个 Action
> 下已无横向风险（无授权 = 只能创建/删除/查询实例）；若后续要更严可把
> Resource 限为 `acs:ecs:cn-shanghai:*:instance/*` 与对应 vswitch。

## 3. 本机配置

```bash
# 写入 shell 配置（或直接 export 测试）
cat >> ~/.zshrc <<'EOF'
export ALIBABA_CLOUD_ACCESS_KEY_ID="<新 AK ID>"
export ALIBABA_CLOUD_ACCESS_KEY_SECRET="<新 AK Secret>"
EOF
source ~/.zshrc
```

验证（应返回 RAM 用户身份而非 root）：

```bash
aliyun sts GetCallerIdentity | grep -o '"Arn":"[^"]*"'
# 预期：acs:ram::1837...:user/ct-ci-runner 或 ram 用户路径
```

## 4. ecs-ci.py 的凭据优先级

`tools/ecs-ci.py` 读取顺序：**环境变量 → `~/.aliyun/config.json` 后备**。
设置环境变量后自动走 RAM AK；CLI 配置文件不动（其他用途继续用主账号）。

## 5. 收尾

- 主账号 AK 若不再需要：控制台 → RAM → 用户/AccessKey 管理 → 禁用或删除；
- 本指引不涉及：OSS（试行报告若需回传大日志再补 `oss:*` 于特定 Bucket）。
