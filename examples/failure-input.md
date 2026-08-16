# 失败分支样例

保持与成功链路相同的六字段 `sourceContext`，但选择一个会在真实 AIP Get 阶段返回 HTTP 405、拒绝或超时的外部 Partner。Team Leader 必须保留原 ACPs `taskId`/`sessionId` 和 AgentTeams/Matrix/TeamHarness 标识，不得改写为新的成功任务。

验收要求：Adapter 任务不得投影为 `completed`，Product 为空，Verifier 输出 `BLOCKED` 或 `FAIL`，并记录最后一个已验证协议边界。
