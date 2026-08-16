#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$PackageRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [string]$TaskId,
    [string]$SessionId,
    [string]$MatrixRoomId,
    [string]$MatrixEventId,
    [string]$AgentTeamsTaskId,
    [string]$TeamName = 'acps-outbound-team',
    [string]$WorkerName = 'acps-team-leader',
    [string]$Role = 'team_leader'
)

$ErrorActionPreference = 'Stop'
$ids = [ordered]@{
    taskId = $TaskId
    sessionId = $SessionId
    matrixRoomId = $MatrixRoomId
    matrixEventId = $MatrixEventId
    agentTeamsTaskId = $AgentTeamsTaskId
    teamName = $TeamName
    workerName = $WorkerName
    role = $Role
}
foreach ($entry in $ids.GetEnumerator()) {
    $value = [string]$entry.Value
    if ([string]::IsNullOrWhiteSpace($value) -or $value.Length -gt 512 -or $value -match '[\x00-\x1f\x7f]') {
        throw "Complete bounded correlation IDs are required; invalid field: $($entry.Key)"
    }
}

$root = (Resolve-Path -LiteralPath $PackageRoot).Path
$outputRoot = Join-Path $root 'collected-evidence'
New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
$runtimeMetadataPath = Join-Path $root '.demo-run\runtime.json'
$runtime = if (Test-Path -LiteralPath $runtimeMetadataPath -PathType Leaf) {
    $raw = Get-Content -LiteralPath $runtimeMetadataPath -Raw | ConvertFrom-Json
    [ordered]@{ pid = $raw.pid; startedAt = $raw.startedAt; mcpUrl = $raw.mcpUrl }
} else {
    [ordered]@{ status = 'not-running' }
}
$payload = [ordered]@{
    schemaVersion = 1
    capturedAt = [DateTimeOffset]::UtcNow.ToString('o')
    sourceContext = [ordered]@{
        teamName = $TeamName
        workerName = $WorkerName
        role = $Role
        matrixRoomId = $MatrixRoomId
        matrixEventId = $MatrixEventId
        agentTeamsTaskId = $AgentTeamsTaskId
    }
    acps = [ordered]@{ taskId = $TaskId; sessionId = $SessionId }
    runtime = $runtime
    exclusions = @('MCP token', 'SQLite database', 'cookies', 'private keys', 'full Product payload')
}
$safeTaskId = ($TaskId -replace '[^A-Za-z0-9._-]', '_')
$output = Join-Path $outputRoot "correlation-$safeTaskId.json"
$payload | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $output -Encoding utf8NoBOM
@{ status = 'collected'; output = $output } | ConvertTo-Json -Compress
