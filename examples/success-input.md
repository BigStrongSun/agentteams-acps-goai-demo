# AgentTeams v1.2.2 outbound task example

This example is a task contract, not pre-recorded success evidence. Replace the angle-bracket values only with identifiers read from the real Matrix and TeamHarness runtime.

```yaml
targetCapability: public-source research and structured evidence extraction
taskBody: Collect authoritative sources for the bounded research question and return a source-backed summary.
constraints:
  - use public sources only
  - do not disclose local credentials or private data
  - return source URLs and limitations
expectedProduct:
  requiredFields: [summary, sources, limitations]
timeoutSeconds: 120
riskLevel: low
sourceContext:
  teamName: acps-outbound-team
  workerName: acps-team-leader
  role: team-leader
  matrixRoomId: "!<real-room-id>:<real-matrix-domain>"
  matrixEventId: "$<real-event-id>"
  agentTeamsTaskId: "<real-teamharness-task-id>"
```

The Team Leader records the real ACPs `taskId` and `sessionId` in the same TeamHarness task, then asks `acps-verifier-worker` to validate Product, evidence, the selected Partner AIC, and all six source identifiers. A failed Discovery, policy rejection, Partner rejection, timeout, or verification mismatch remains an explicit failure branch in Matrix and TeamHarness.

Successful acceptance requires a real external ACPs Partner response and an explicit Verifier `PASS`; the YAML above, an MCP health response, or an Echo result is never sufficient.

