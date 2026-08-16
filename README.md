# AgentTeams × ACPs Adapter — GOAI Demo

这是 GOAI Agent Infra 赛道的公开评审入口。仓库本身只保存交付说明、闭源边界和校验信息；可运行的 Windows x64 Demo 作为 [GitHub Release](https://github.com/BigStrongSun/agentteams-acps-goai-demo/releases/tag/v0.3.143-agentteams-v1.2.2-goai-demo) 附件提供，不把 Adapter 源码或二进制写入 Git 历史。

## 下载与校验

下载以下两个 Release 附件：

- `agentteams-acps-demo-0.3.143-agentteams-v1.2.2.zip`
- `agentteams-acps-demo-0.3.143-agentteams-v1.2.2.zip.sha256`

在 PowerShell 7+ 中校验：

```powershell
Get-FileHash -Algorithm SHA256 .\agentteams-acps-demo-0.3.143-agentteams-v1.2.2.zip
```

期望 SHA-256：

```text
a21b0a105d2300adba77a6a8c8b756bb16ec18696d42253835154a5115949906
```

解压后从包内 `README.zh-CN.md` 开始，按 `scripts/start.ps1`、`scripts/verify.ps1`、`scripts/stop.ps1` 的顺序运行。包仅声明 PowerShell 7+ 和 Windows x64；完整 AgentTeams 场景还需要 Docker、固定版本 AgentTeams 以及评委自己的模型和 ACPs 配置。

## 交付内容

- AgentTeams 固定为 `v1.2.2`，commit `849182af8e017168a5a200a87b1062142caf462d`，不跟随 `main`。
- 三个不同职能角色：Domain Worker、Team Leader、Verifier Worker。
- 可分发 `acps-collaboration` Skill、Agent Identity 清单和 Team/Worker YAML。
- 带 Bearer 认证的标准 MCP Streamable HTTP `/mcp`，支持真实 `initialize`、`tools/list` 和 Adapter 工具调用。
- 一个独立 Adapter Runtime、一个 MCP、一个独立 SQLite；不启动 Codex daemon，不与其他 Runtime 共用数据库。
- 包内包含成功和 fail-closed 失败分支的脱敏历史真实 evidence、Schema、样例 I/O、部署/录屏/安全说明和完整性清单。

历史验收中，成功任务 `task_0c48d06a0197` / `session_819132184888` 完成并由独立 Verifier 判定 `PASS`；失败任务 `task_1195b339945b` / `session_133d1309beaa` 在外部 HTTP 405 后未被伪装为完成，Verifier 判定 `PASS (fail-closed)`。这些历史 evidence 不能代替评审现场的新运行。

## 开放与闭源边界

公开内容包括 AgentTeams YAML、Identity、Skill、接口契约、脚本、样例和脱敏 evidence。`adapter/acps-adapter-runtime.exe` 是用 Nuitka 构建的专有评审二进制，不包含 Adapter Python 源码，也不宣称“绝对不可逆向”。

归档不包含 Token、Cookie、私钥、真实数据库或证书私钥。MCP Token 在首次启动时由环境或本机安全文件提供/生成，不写入 YAML、Skill、Prompt、Matrix 消息、日志或 evidence。

详见 [PROPRIETARY-NOTICE.md](PROPRIETARY-NOTICE.md) 与 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。

## 版本

- ACPs Adapter Runtime: `0.3.143`
- AgentTeams: `v1.2.2`
- AgentTeams commit: `849182af8e017168a5a200a87b1062142caf462d`
- 平台: Windows x64
- Release tag: `v0.3.143-agentteams-v1.2.2-goai-demo`
