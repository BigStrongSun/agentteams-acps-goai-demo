# AgentTeams × ACPs Adapter GOAI Demo

`r2` 公开评审包：AgentTeams `v1.2.2` 三角色协同 + ACPs Adapter `0.3.143` 闭源 Runtime。

## 运行边界

- Windows x64、PowerShell 7+
- AgentTeams `v1.2.2` / `849182af8e017168a5a200a87b1062142caf462d`
- 三角色 Worker/Team 与 `acps-collaboration` Skill
- 带 Bearer 认证的标准 Streamable HTTP MCP `/mcp`
- 每套 Demo 独立 Runtime、MCP 和 SQLite

## 校验

`agentteams-acps-demo-0.3.143-agentteams-v1.2.2.zip`

SHA-256: `e4d81666afe36383640f4af60376f72c205f4ca0ba605f5a9a79988ed44eea35`

包内包含脱敏的历史真实成功/失败 evidence。历史结果不能冒充现场运行；完整场景仍需评委自己的模型凭据和外部 ACPs profile/证书。

## r2 开源与闭源边界

YAML、Identity、Skill、Schema、脚本、样例、脱敏 evidence 和文档按 Apache-2.0 开源，精确范围见 `LICENSE-SCOPE.md`。Release 中的 ACPs Adapter Runtime 被明确排除于 Apache-2.0，是专有 Nuitka 二进制，不包含 Adapter Python 源码，也不宣称绝对不可逆向。归档不包含 Token、Cookie、私钥、真实数据库或证书私钥。AgentTeams 及其他第三方组件仍受各自许可证约束。
