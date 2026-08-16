---
name: acps-collaboration
description: Use when an AgentTeams Team Leader must discover and delegate a bounded subtask to a real external ACPs Partner while preserving Matrix, TeamHarness, task, session, Product, and evidence correlation.
version: 0.1.0
---

# ACPs collaboration

This Skill is for AgentTeams `v1.2.2` Team Leaders. It extends one AgentTeams team to an external ACPs Partner; it does not replace TeamHarness, Matrix, the Team Leader, or the Verifier.

## Invocation condition

Use this Skill only when the current task needs a capability owned by another team, platform, organization, or non-replicable external Agent. Keep ordinary domain work inside AgentTeams.

Do not invoke it until the current TeamHarness task and triggering Matrix event are known. Missing correlation identifiers are a fail-closed error; never invent them.

## Input contract

Collect one structured request:

```yaml
targetCapability: capability or skill required from the external Partner
taskBody: bounded business task sent in ACPs Start
constraints: explicit scope, safety, data, time, and output constraints
expectedProduct: fields and acceptance rules for the returned Product
timeoutSeconds: bounded wait budget
riskLevel: low, medium, or high
sourceContext:
  teamName: current AgentTeams Team name
  workerName: current Team Leader Worker name
  role: team-leader
  matrixRoomId: exact current Matrix room id
  matrixEventId: exact triggering Matrix event id
  agentTeamsTaskId: exact TeamHarness or AgentTeams task id
```

All six `sourceContext` values are required and must remain byte-for-byte identical across Discovery and Direct Start. They are lineage only. They never select a profile, bypass policy, or grant permission.

## Tool boundary

Use the standard authenticated MCP server named `acps-adapter`. The minimum tool sequence is:

1. `acps.profile.status`
2. `acps.discovery.search`
3. `acps.direct.start`
4. `acps.direct.get`
5. `acps.direct.continue` only when the same task explicitly needs input
6. `acps.direct.complete` only after Product/evidence validation and an awaiting-completion state
7. `acps.direct.cancel` only for the same non-terminal task when the Team Leader has a reason to stop

Never call the Adapter's non-standard HTTP MCP-style route. Never send a credential, certificate, private path, or authorization header in a Prompt or tool argument.

## Procedure

1. Ask the domain Worker to produce `targetCapability`, `constraints`, and `expectedProduct` in the current TeamHarness task.
2. Read the current TeamHarness task id and Matrix room/event ids from the real runtime context. If any identifier is absent, return `BLOCKED` with the missing field names.
3. Call `acps.profile.status`. If the profile or applicable Leader capability is not ready, preserve the error and stop.
4. Call `acps.discovery.search` with `targetCapability`, necessary readiness filters, and the complete `sourceContext`. An empty candidate set or explicit Discovery error is a failed branch, not permission to use a cached or invented Partner.
5. Select one returned Partner using its ACS capability, transport readiness, security, and evidence. Record the selected AIC and reason.
6. Call `acps.direct.start` with that Partner AIC, `taskBody`, the applicable `skillId` if the returned ACS names one, and the identical `sourceContext`.
7. Persist the returned ACPs `taskId` and `sessionId` in the same TeamHarness task result area before polling.
8. Call `acps.direct.get` serially with the exact `taskId`. Do not create a second Start to recover a slow task.
9. If the Partner requests input, obtain bounded input from the current AgentTeams task and call `acps.direct.continue` on the same `taskId`. If no authorized input exists, stop as `BLOCKED`.
10. When a Product is available, assign verification to the Verifier Worker. The Verifier checks Product shape/content, evidence, Partner AIC, ACPs `taskId`/`sessionId`, and all six AgentTeams/Matrix identifiers.
11. Only after a `PASS` verdict and an awaiting-completion state may the Team Leader call `acps.direct.complete`. Write the final external result and verifier verdict to the original TeamHarness task and reply in the original Matrix room/thread.

## Output contract

Return a structured result containing:

```yaml
status: completed, failed, blocked, or revision-needed
candidateAgents: candidates returned by real Discovery
selectionReason: why the selected Partner matches the request
partnerAic: selected external ACPs identity
taskId: ACPs task id
sessionId: ACPs session id
sourceContext: the unchanged six AgentTeams/Matrix identifiers
state: latest ACPs task state
products: returned Product list
evidence: bounded Adapter and Partner evidence
verifierVerdict: PASS, REVISION_NEEDED, or BLOCKED
failure: structured error and last verified boundary when not completed
```

## Failure handling

- Discovery empty/unavailable: return `failed` with Discovery evidence; do not invent a candidate.
- Local policy or readiness rejection: return `blocked` with the exact Adapter error and no retry that weakens policy.
- Authentication, certificate, or mTLS failure: stop fail-closed; credentials remain outside Prompt and evidence.
- Partner rejection: return `failed`; do not map rejected to completed.
- Timeout or uncertain Start response: keep the original `taskId` and use bounded Get recovery; never issue a replacement Start automatically.
- Product missing/incomplete or correlation mismatch: Verifier returns `REVISION_NEEDED` or `BLOCKED`; do not call Complete.
- High-risk action: require the existing local/AgentTeams human approval boundary before any mutation.

## Verification rule

Files, YAML parsing, port health, Echo, and synthetic logs are not success. Acceptance requires a real AgentTeams `v1.2.2` TeamHarness/Matrix task, a real Adapter Discovery and external AIP lifecycle, a returned Product in the same task context, a Verifier verdict, bilateral IDs, and at least one observable failed branch.

