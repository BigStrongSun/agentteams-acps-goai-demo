# Demo 录屏指南

本任务不强制生成视频；后续录屏应以打包后二进制的真实运行作为画面来源。

## 推荐顺序

1. 展示归档名称、SHA-256、`version-lock.json` 和 `verify.ps1` 静态通过结果。
2. 展示 `start.ps1` 启动一个 Runtime/MCP，但遮挡用户目录、Token 文件和数据库路径。
3. 展示标准 MCP initialize、tools/list、`acps.runtime.manifest` 成功，以及错误认证 401；不要展示 Authorization header。
4. 在 Element/Matrix 展示用户任务、Domain Worker 的任务拆解/约束、Team Leader 的协同执行和 TeamHarness 状态追踪。
5. 展示 Team Leader 使用 Skill 完成 Discovery、Start/Get 和外部 Product 返回；保留 task/session/room/event 的脱敏关联 ID。
6. 展示 Verifier 的结果验证和 `PASS`。
7. 再运行失败输入，展示 HTTP 405、拒绝或超时的最后边界、非 completed 状态、空 Product 和 `BLOCKED`/`FAIL`。
8. 展示 evidence 摘要、审批/回滚/审计说明和经验沉淀位置。
9. 运行 stop/reset，证明只停止/清理本包资源。

## 必须遮挡的敏感信息

MCP Token、Authorization header、模型/API Key、Cookie、私钥、证书正文、真实个人信息、完整数据库、本机用户路径和未脱敏 Product。可以展示受控的 AgentTeams task、Matrix room/event、ACPs task/session 和 Partner AIC 摘要。

若现场网络或模型失败，视频必须标注“历史真实运行录屏”及日期；静态 evidence、录制结果和端口 health 不得冒充本次现场成功。
