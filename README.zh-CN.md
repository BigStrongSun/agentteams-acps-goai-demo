# AgentTeams × ACPs Adapter GOAI 本地 Demo

本包用于 GOAI Agent Infra 复赛本地部署和决赛现场演示。它把已验证的 AgentTeams `v1.2.2` 三角色 Team、`acps-collaboration` Skill、认证标准 MCP `/mcp` 和闭源 Adapter Runtime 放进一个可复核目录。每套包只启动一个 Runtime、一个 MCP 和一个独立 SQLite；不启动 Codex daemon，也不承载多个互不相关的 Agent。

## 可摘入初赛材料的 Demo 摘要

<!-- DEMO-SUMMARY-START -->
本 Demo 以 AgentTeams v1.2.2 为协同基点，由领域 Worker 定义约束和预期产物、Team Leader 通过 acps-collaboration Skill 与认证标准 MCP 调用 ACPs Adapter、Verifier Worker 核验 Product、证据和双侧关联 ID。Adapter 完成真实外部 ACPs Partner 的 Discovery 与 AIP 生命周期，并把结果返回原 Matrix/TeamHarness 上下文。系统以 SQLite 维护共享任务状态，以来源上下文、任务账本和 evidence 提供轨迹可观测；真实成功分支由 Verifier 判定 PASS，HTTP 405 失败分支保持非 completed 并判定 BLOCKED。
<!-- DEMO-SUMMARY-END -->

## 本包实际覆盖的比赛能力

- 3 个不同职能 Agent：Team Leader、领域 Worker、Verifier Worker。
- AgentTeams 映射：角色编排、任务拆解、上下文传递、协同执行和状态追踪均落在 Worker/Team、Matrix 与 TeamHarness。
- Agent Identity：见 `agentteams/agent-identities.yaml`。
- Skill：见 `agentteams/acps-collaboration/SKILL.md`，包括名称、用途、输入输出、调用条件、依赖工具、失败处理、安全边界、复用价值和协同关系。
- MCP：认证标准 Streamable HTTP `/mcp`；完整 MCP Schema 见 `contracts/mcp-tools.schema.json`。
- 上下文能力：实际覆盖“共享状态”和“轨迹可观测”两项。共享状态来自包内 SQLite、TeamHarness/Matrix 任务状态；轨迹可观测来自 `sourceContext`、ACPs task/session、evidence 和 Verifier 裁决。本包不实现 RAG，也不把静态说明包装成 Agent 记忆。

## 许可证与源码边界

本 Demo 的 YAML、Identity、Skill、Schema、配置模板、脚本、样例、脱敏 evidence 和文档按 Apache License 2.0 开源，详见 `LICENSE` 与 `LICENSE-SCOPE.md`。该授权**不适用于** `adapter/acps-adapter-runtime.exe`，也不改变 ACPs Agent Adapter 私有源码仓库的许可状态；闭源 EXE 仅按 `PROPRIETARY-NOTICE.md` 供赛事评审运行。第三方依赖继续遵循 `THIRD-PARTY-NOTICES.md` 所列上游许可证。

## 本轮打包 EXE 验收状态

本代码包状态为 **READY FOR SUBMISSION**。固定 SHA-256 的 Nuitka Runtime 已由 AgentTeams `v1.2.2` 三角色 Team 经认证标准 `/mcp` 实际调用：成功链路 `task_0c48d06a0197` / `session_819132184888` 返回 73 字节 `normalized.csv`，独立 Verifier `PASS`；失败链路 `task_1195b339945b` / `session_133d1309beaa` 保持 `accepted`、Product 为空并保留 HTTP 405，独立 Verifier `PASS (fail-closed)`。TeamHarness 的 assignment、submission、Leader check/accept、项目完成和请求者报告事件见 `evidence/packaged-exe-verifier.json`，Adapter/Partner 双侧摘要见 `evidence/packaged-exe-e2e.json`。

上述文件是脱敏历史真实运行证据，只证明该二进制和集成链路在记录时通过；它们不能冒充现场成功。评委现场仍需配置自己的模型与 ACPs profile，并运行本 README 的启动、MCP 验证和新任务流程。

## 依赖和预计耗时

- Windows x64。
- PowerShell 7+；本包不声称支持 Windows PowerShell 5.1。
- AgentTeams 固定 `v1.2.2` / `849182af8e017168a5a200a87b1062142caf462d`，已按 `config/demo-config.json` 配置可核验的 `agt` 或 WSL 工作区。
- Docker CLI 和 AgentTeams 运行所需容器环境。
- AgentTeams 模型凭据和真实 ACPs profile/证书通过带外方式配置，不进入本包。
- 首次 MCP 冷启动通常少于 1 分钟；完整外部 Partner 链路取决于模型和网络，建议预留 5–10 分钟。

## 从零运行

1. 解压到只包含英文、数字、空格或连字符的本机目录。
2. 阅读 `SECURITY-AND-OPEN-SOURCE-BOUNDARY.zh-CN.md`，确认第三方和闭源边界。
3. 不要编辑清单内文件。通过当前 PowerShell 会话设置 AgentTeams checkout 路径；WSL 名称不是 `openclaw` 时再设置可选覆盖。路径只存在于当前进程环境，不写入归档、日志或 evidence：

```powershell
$env:ACPS_AGENTTEAMS_REPOSITORY_PATH = '/path/to/agentteams-v1.2.2'
$env:ACPS_AGENTTEAMS_WSL_DISTRO = 'openclaw' # 可选
```
4. 在 AgentTeams 中带外配置模型；在包内独立 SQLite 中完成真实 ACPs profile/onboarding。不要把 Token、Cookie、私钥或证书正文写进配置模板。
5. 启动闭源 Adapter：

```powershell
pwsh -NoProfile -File scripts/start.ps1 -PackageRoot $PWD -RequireFullDemo
```

6. 对二进制执行真实标准 MCP initialize、tools/list、`acps.runtime.manifest` 和错误 Bearer 拒绝：

```powershell
pwsh -NoProfile -File scripts/verify.ps1 -PackageRoot $PWD -LiveMcp
```

7. 把 `agentteams/acps-collaboration/` 分发到 Manager Worker skill library，再创建三角色资源：

```bash
agt apply -f agentteams/goai-agentteams-demo.yaml
agt get workers
agt get teams
```

8. 从 `examples/success-input.md` 建立 TeamHarness/Matrix 任务。Domain Worker 写入约束和 `expectedProduct`；Team Leader 以完全相同的六字段 `sourceContext` 完成 profile、Discovery、Start/Get/必要的 Continue/Complete；Verifier 在原任务中给出裁决。
9. 运行 `examples/failure-input.md`，确认错误分支未投影为 `completed`。
10. 使用 `scripts/collect-evidence.ps1` 输入本次真实 task/session/room/event/task ID，生成不含数据库、Token 和完整 Product 的关联摘要。

## 成功判据

- AgentTeams tag、commit、镜像和三个 Worker 均与 `version-lock.json` 一致，Team 为 Active。
- 只有 Team Leader 能调用标准 `/mcp`；缺失或错误 Bearer 返回 401。
- Domain Worker、Team Leader、Verifier 的任务拆解与结果验证在同一 Matrix/TeamHarness 上下文可见。
- 外部非 Echo ACPs Partner 返回 Product；ACPs task/session 与六字段来源上下文可关联；Verifier 为 `PASS`。
- 失败分支保留最后已验证边界，Product 为空或不完整，Verifier 为 `BLOCKED`/`FAIL`，Adapter 不伪造 completed。

## 状态、审批、回滚和经验沉淀

Adapter 把协议状态写入包内 SQLite，TeamHarness/Matrix 保存团队共享状态，evidence 保存执行证据。高风险动作必须使用 AgentTeams/本地既有审批边界；没有授权时 Skill 返回 `BLOCKED`。协议任务回滚使用精确 task 的 cancel/失败状态，Demo 环境回滚则先运行 `stop.ps1`，再运行受目录边界保护的 `reset-demo-state.ps1`。成功/失败模式通过 Skill、样例、Schema 和 evidence 固化为可复用经验，而不是把一次聊天当状态机。

## 停止和重置

```powershell
pwsh -NoProfile -File scripts/stop.ps1 -PackageRoot $PWD
pwsh -NoProfile -File scripts/reset-demo-state.ps1 -PackageRoot $PWD
```

`stop.ps1` 只停止 PID 元数据指向且可执行路径完全匹配的本包进程。`reset-demo-state.ps1` 只删除带本包 ownership marker 的 `state/` 和 `.demo-run/`；默认保留 MCP Token，显式 `-RemoveToken` 才删除 `.demo-secrets/`。

## 常见失败

- AgentTeams 版本不匹配：回到 `version-lock.json` 固定 tag/commit，禁止改用 `main`。
- `host.docker.internal` 不可达：在 AgentTeams Docker/WSL 层配置 host-gateway；不要改成非标准接口。本包为容器访问监听 `0.0.0.0:18766`，避免与默认 Adapter Runtime 的 `8766` 冲突；必须保留强 Bearer，并由主机防火墙限制到本机/容器网络。
- 401：重新运行 `start.ps1` 生成/读取包内安全 Token；不得把 Token 贴进 Prompt 或 YAML。
- profile 未就绪、Discovery 为空、mTLS/Partner 拒绝或超时：保留错误和关联 ID，按 fail-closed 分支处理。
- 模型或外部 Partner 不可用：可展示 `evidence/` 中已脱敏的历史真实运行和录屏，但必须明确为历史证据，不能冒充本次现场成功。

完整比赛条款映射见 `SUBMISSION-CHECKLIST.zh-CN.md`，架构与 MCP 数据流见 `ARCHITECTURE-AND-DATAFLOW.zh-CN.md`。
