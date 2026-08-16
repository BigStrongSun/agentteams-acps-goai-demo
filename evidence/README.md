# AgentTeams v1.2.2 第一阶段运行证据

## 打包 EXE 复验（2026-08-14 12:20 轮次）

- `packaged-exe-e2e.json` 记录固定二进制 SHA-256 下的真实成功链路、HTTP 405 fail-closed 链路和保留的输入校验失败；不含数据库、Token 或完整 Product 正文。
- `packaged-exe-verifier.json` 记录独立 Verifier 的 assignment、ack、submission、Leader check/accept、项目完成与请求者报告 Matrix eventId。
- 这两份文件证明本轮曾真实运行，不能冒充评委机器上的现场成功；现场仍需运行包内 `verify.ps1 -LiveMcp` 并按 README 发起新任务。

本目录只接受真实 AgentTeams `v1.2.2`、Matrix/TeamHarness、Adapter 和外部 ACPs Partner 双侧可对账的脱敏证据。单元测试、YAML 解析、容器 health、Echo、memory transport 或人工构造的 ID 均不构成完成证明。

## 2026-08-14 已验证结论

- AgentTeams 源码固定 tag `v1.2.2`，提交 `849182af8e017168a5a200a87b1062142caf462d`；Controller、Manager 和三 Worker 镜像均固定 `v1.2.2`。
- Team `acps-outbound-e2e` 为 `Active`、Ready `2/2`；Leader、Domain Worker、Verifier Worker 均为 `Running`。
- Team Leader 通过认证的标准 MCP Streamable HTTP `/mcp` 调用 Adapter；未认证请求实测为 HTTP 401，没有使用或伪装 `/mcp/call`。
- Matrix Team Room：`!fWrrss0DnWJQfQbfnU:matrix-local.agentteams.io:18080`；来源事件：`$ulByXDy_V4SWsJ_dIaZEqnVBYOlThTJFgmZBtwnnOg0`；AgentTeams 主任务：`acps-e2e-outbound-20260814-0502`；TeamHarness project：`acps-e2e-project-20260814-0502`。
- Domain Worker 对 `acps-e2e-outbound-20260814-0502-domain` 执行真实 ack、文件交付、submit，Leader check/accept；marker 为 `ACPS_AGENTTEAMS_PARTNER_OK_20260814_0502`。
- 成功链路调用非 Echo 外部 Partner `1.2.156.3088.1.0001.00001.UXXA7J.AYRK14.1BXO` / `csv-mcp`：ACPs `task_af94e37ddfcc`、`session_9a2ef0178ccc` 终态 `completed`，返回一个真实 Product `normalized.csv`。原始文件 148 字节，SHA-256 `71a4b860879012c84522d00f08b6e8865c9eeb2bf016e9b88a7ab3082fc56249`，结构化 rows 与文件内容均含 marker。任务直接终态完成，因此 `awaitingCompletion=false`，未调用 Complete 是正确行为。
- 成功 Verifier 任务 `acps-e2e-outbound-20260814-0502-verify-success` 已 ack、读取共享工件并 submit，裁决 `PASS`。
- 失败链路调用外部 Partner `1.2.156.3088.0001.00001.EICKPT.BYKSV8.1.0BIB`：ACPs `task_e25810b0f9ea`、`session_a443d03ba601` 的 Get 多次收到 HTTP 405，保持 `accepted`、Product 为空、未投影 completed、未调用 Complete；失败 Verifier 裁决 `BLOCKED`。
- 三份脱敏工件通过 `--check-only`，随后原子生成 [`evidence-summary.json`](evidence-summary.json)。该结论只覆盖第一阶段 AgentTeams -> ACPs 出站，不包含第二阶段入站 `AgentTeamsExecutionAdapter`。

## 脱敏工件

- [`agentteams-observed.json`](agentteams-observed.json)：固定版本、镜像、Team/Worker、Matrix、标准 MCP 与 Skill 分发观察。
- [`adapter-observed.json`](adapter-observed.json)：成功/失败 ACPs task/session、外部 Partner、来源上下文、Product 摘要与文件摘要。
- [`teamharness-observed.json`](teamharness-observed.json)：Domain/Verifier 任务、Matrix notification/mention 恢复和裁决。
- [`observed-evidence-bundle.json`](observed-evidence-bundle.json)：三侧关联输入及现场工件 SHA-256。
- [`evidence-summary.json`](evidence-summary.json)：门禁验证后生成的有界摘要，不包含完整 Product 或凭据。

## 现场发现与限制

- 固定 tag 安装脚本在 Linux 必须使用 LF；Windows CRLF 会破坏 shell 入口。安装日志和环境文件权限均为 `0600`，日志复扫未发现密钥值。
- 本机容器中的 `host.docker.internal` 解析到不可用的 `198.18.0.70`；WSL 到 Windows Adapter 的实测可达网关为 `192.168.0.1`。该地址只记录在本机 evidence，不得写入可分发 YAML。
- TeamHarness 可报告 `notification.sent=true`，但事件没有标准 `m.mentions` 时 Worker 会记录 `group text not mentioned, cached to history` 并保持 assigned。使用带 `m.mentions.user_ids` 的 Matrix nudge 恢复的是同一 task，没有伪造新任务。
- `csv-mcp` 的第一次输入把换行误写成字面量 `newline`，Partner 真实返回业务失败 `CSV requires a header and 1 to 500 data rows.`；修正为实际换行后使用新的 ACPs taskId 获得 Product。失败任务未被覆盖或改写。
- 公网 SSH 转发在本轮出现 banner timeout/reset；AgentTeams 实际位于本机 WSL，因此最终证据通过 `wsl -d openclaw` 读取同一运行实例，不依赖该公网转发。

## 证据门禁

[`scripts/agentteams/run_agentteams_v1_2_2_e2e.py`](../../../scripts/agentteams/run_agentteams_v1_2_2_e2e.py) 不创建任何 AgentTeams、Matrix 或 ACPs 标识。它只验证操作员从真实运行导出的三份脱敏工件，并要求：

- AgentTeams 精确为 `v1.2.2` / `849182af8e017168a5a200a87b1062142caf462d`；
- Team Leader 使用标准 MCP Streamable HTTP `/mcp`；
- Matrix room/event、TeamHarness task 与六字段 `sourceContext` 完全一致；
- ACPs task/session、外部非 Echo Partner AIC、完整 lifecycle、Product 和 evidence 均存在；
- 结果回到原 TeamHarness 上下文，Verifier 明确 `PASS`；
- 至少一个真实失败分支未投影为 completed，Verifier 明确 `FAIL` 或 `BLOCKED`；
- 三份原始工件的现场 SHA-256 与输入声明一致；
- 输入、命令和输出不含秘密材料。

验证脚本拒绝覆盖已有摘要，避免后一次运行静默改写既有证据。

## 可复现命令

版本、Team 与 Worker：

```powershell
wsl -d openclaw -- git -C <redacted-local-path> describe --tags --exact-match
wsl -d openclaw -- git -C <redacted-local-path> rev-parse HEAD
wsl -d openclaw -- docker exec agentteams-controller agt get teams
wsl -d openclaw -- docker exec agentteams-controller agt get workers
```

重新校验现有脱敏工件（不会重写摘要）：

```powershell
py -3.11 scripts/agentteams/run_agentteams_v1_2_2_e2e.py `
  --input docs/evidence/agentteams-v1.2.2/observed-evidence-bundle.json `
  --agentteams-artifact docs/evidence/agentteams-v1.2.2/agentteams-observed.json `
  --adapter-artifact docs/evidence/agentteams-v1.2.2/adapter-observed.json `
  --teamharness-artifact docs/evidence/agentteams-v1.2.2/teamharness-observed.json `
  --check-only
```

对一次新的真实运行，应先输出到新的 evidence 目录；不要覆盖本次 `evidence-summary.json`。
