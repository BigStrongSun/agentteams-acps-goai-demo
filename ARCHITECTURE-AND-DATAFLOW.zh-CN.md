# 架构与数据流

```text
业务任务 / Element
  -> AgentTeams v1.2.2 TeamHarness + Matrix
     -> Domain Worker：规范输入、约束、expectedProduct
     -> Team Leader：拆解与编排
        -> acps-collaboration Skill
           -> 认证标准 MCP Streamable HTTP /mcp
              -> 闭源 AdapterRuntime + McpToolRouter
                 -> 包内 SQLite 共享任务状态/审计
                 -> ACPs Discovery + AIP Direct
                    -> 外部 ACPs Partner
     -> 原 AgentTeams task/room 收到 Product 和双侧关联 ID
     -> Verifier Worker：结果验证与 PASS/BLOCKED/FAIL
```

## 角色编排与任务拆解

Domain Worker 只处理域内输入、约束和验收规则；Team Leader 是唯一拥有 ACPs MCP 权限的 Worker，负责选择外部能力和精确 task 生命周期；Verifier Worker 只读结果和执行证据并给出裁决。Team 的 `workerMembers` 和 TeamHarness 任务承担角色编排、任务拆解和状态追踪。

## 上下文传递

Team Leader 从真实 Matrix/TeamHarness 取得 `teamName/workerName/role/matrixRoomId/matrixEventId/agentTeamsTaskId`。六字段通过 Discovery 和 Direct Start 进入 Adapter task/evidence，随后与 ACPs `taskId/sessionId/partnerAic` 关联。`sourceContext` 只用于 lineage，不是身份或授权来源。

## MCP 契约

- 协议入口：标准 Streamable HTTP `/mcp`。
- 鉴权：首次启动生成的本机 Bearer；缺失/错误为 401。
- MCP Schema：构建时从现有 `TOOL_SPECS` 导出到 `contracts/mcp-tools.schema.json`，不维护第二套路由。
- 错误处理：Origin、请求大小、并发、超时、速率、Schema、profile/readiness、策略和 Partner 错误均 fail-closed。
- 幂等：Direct 操作按 ACPs `taskId` 和既有任务账本恢复；超时不自动再次 Start。
- 审计：SQLite 任务账本、sourceContext、Product 摘要、evidence、Matrix/TeamHarness 和 Verifier 形成双侧审计链。
- 降级：外部条件不可用时只展示明确标记的历史证据/录屏；不切换 Echo 或 `/mcp/call` 冒充真实 MCP。
- 迁移边界：MCP 传输和工具 Schema 可替换客户端；Adapter 业务路由、ACPs 协议状态机和 AgentTeams Controller 均不需重写。

## 状态恢复

MCP Session ID 属于一次 MCP 连接，进程重启后由客户端重新 initialize；ACPs task/profile/evidence 属于 SQLite 持久状态，按精确 taskId 恢复。二者不能混为同一个“会话恢复”。每套包只有一个数据库，不能与 Codex daemon 或另一 Runtime 共享。
