# GOAI Agent Infra 提交要求映射

官方基线：<https://goaihz.com/tracks?track=infra>、<https://goaihz.com/guide>、<https://goaihz.com/faq>、<https://goaihz.com/terms>。官网说明仍以赛道手册和组委会通知为准。

## 通用技术要求

| 要求 | 本包映射 | 验收证据 |
|---|---|---|
| 至少 3 个不同职能 Agent | Leader、Domain、Verifier 三个 Worker | `agentteams/*.yaml`、Identity、Matrix/TeamHarness evidence |
| AgentTeams 为协同基点 | 固定 v1.2.2 Worker/Team CR | `version-lock.json`、`goai-agentteams-demo.yaml` |
| 角色编排、任务拆解、上下文传递、协同执行、状态追踪 | Team Leader 编排；Domain 定义输入；六字段来源；Leader 调 MCP；Verifier 裁决；TeamHarness/SQLite 状态 | 架构文档、Skill、sourceContext Schema、evidence |
| Agent Identity 清单 | 身份、能力、权限、mustNot | `agent-identities.yaml` |
| 完整闭环 | 任务输入→任务拆解→上下文传递→工具调用→结果验证→执行证据→审批/回滚/审计→经验沉淀 | README、Skill、成功/失败样例与 evidence |
| Skill 必选 | `acps-collaboration` 完整输入输出/调用/依赖/失败/安全/复用契约 | `agentteams/acps-collaboration/SKILL.md` |
| MCP 推荐 | 已实现认证标准 Streamable HTTP `/mcp` | MCP Schema、`verify.ps1 -LiveMcp` |
| 四项上下文能力至少两项 | 共享状态 + 轨迹可观测 | SQLite/TeamHarness/Matrix + task/session/sourceContext/evidence；未实现 RAG |
| 开源协议与知识产权边界 | 公开 Demo 材料为 Apache-2.0；Adapter EXE 明确排除并保持专有 | `LICENSE`、`LICENSE-SCOPE.md`、`PROPRIETARY-NOTICE.md`、`THIRD-PARTY-NOTICES.md` |

## 初赛

- 作品简介：README 中 `DEMO-SUMMARY` 标记内文本不超过 500 字，可直接摘用。
- 方案 PPT/PDF：本包不修改并发中的 GOAI 主 PPT；`ARCHITECTURE-AND-DATAFLOW` 和本表提供可摘入的工程内容。
- 可执行包：初赛可选，本包已提供运行入口、依赖、配置、样例输入输出和历史真实运行证据。

## 复赛主要验收线

| 必交材料 | 本包状态 |
|---|---|
| 更新版项目方案 | 架构、数据流、MCP Schema、部署、失败、权限、审批、回滚、审计、开源边界均在包内；PPT/PDF需由主材料项目另行导出 |
| 可执行 AgentTeams 代码包 | 三角色 YAML、Identity、Skill、配置、脚本、闭源 Runtime、样例和 evidence 齐全 |
| 可运行 Demo / Demo 视频 | 本包选择“本地部署”；视频不是本次硬交付，录制方法见 `VIDEO-RECORDING-GUIDE` |

复赛现场必须重新证明：标准 MCP、三 Agent 协作、真实工具调用、Product、异常处理、执行证据和关键技术亮点。包内历史 evidence 只证明 2026-08-14 已发生的真实链路。

## 决赛兼容

- README、部署说明、Apache-2.0 开源范围、闭源边界、第三方依赖、示例配置和测试方法均随包交付。
- Element/Matrix 展示任务输入、拆解、状态和 Verifier；Adapter 账本/evidence 展示协议侧审计。
- 现场 Demo 优先运行真实外部 Partner；网络/模型不可用时展示签名摘要、历史 evidence 和录屏，并明确“回放/历史证据”，不得冒充现场成功。

## 提交前门禁结论

**READY FOR SUBMISSION（GOAI 可执行代码包 / 本地 Demo）**。主提交表单、作品简介和方案 PPT/PDF 仍由 GOAI 主材料项目组装，本包不覆盖或修改并发中的主 PPT。

- [x] 从最终归档的新解压目录运行 `verify.ps1` 静态门禁。
- [x] 从新状态运行 `start.ps1`，不依赖开发 worktree、PYTHONPATH 或开发 venv。
- [x] `verify.ps1 -LiveMcp` 完成 initialize、tools/list、关键只读调用以及缺/错认证拒绝。
- [x] AgentTeams v1.2.2 Team/Workers 在真实 Matrix/TeamHarness 中运行。
- [x] 使用打包二进制完成外部 Partner 成功链路 `task_0c48d06a0197` / `session_819132184888` 和 fail-closed 链路 `task_1195b339945b` / `session_133d1309beaa`；见 `evidence/packaged-exe-e2e.json`。
- [x] 独立 Verifier 已提交，Leader 已 check/accept，最终项目 completed；完整事件关联见 `evidence/packaged-exe-verifier.json`。
- [x] 运行 stop/reset，确认只影响本包资源；只读 Token ACL 的显式删除分支已有 Windows 回归测试。
- [x] 检查归档 SHA-256、源码/秘密/绝对路径扫描和录屏遮挡指南。

这些勾选是本次构建记录，不是现场运行结果；包内 evidence 不能冒充现场成功。评委机器需重新执行 README 所列命令。
