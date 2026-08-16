#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$PackageRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [switch]$LiveMcp
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $PackageRoot).Path
$manifestPath = Join-Path $root 'package-manifest.json'
$checksumsPath = Join-Path $root 'SHA256SUMS'
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw 'Package manifest missing.' }
if (-not (Test-Path -LiteralPath $checksumsPath -PathType Leaf)) { throw 'SHA256SUMS missing.' }
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
if ($manifest.package -ne 'agentteams-acps-demo' -or $manifest.agentTeamsVersion -ne 'v1.2.2' -or $manifest.standardMcpPath -ne '/mcp') {
    throw 'Package identity, AgentTeams version, or standard MCP path is invalid.'
}

$ownedRuntimePrefixes = @()
if ($LiveMcp) {
    foreach ($name in @('state', '.demo-run', '.demo-secrets', 'collected-evidence')) {
        $directory = Join-Path $root $name
        if (-not (Test-Path -LiteralPath $directory -PathType Container)) { continue }
        $markerPath = Join-Path $directory '.acps-goai-demo-owned.json'
        if (-not (Test-Path -LiteralPath $markerPath -PathType Leaf)) {
            throw "Live runtime directory lacks package ownership marker: $name"
        }
        $marker = Get-Content -LiteralPath $markerPath -Raw | ConvertFrom-Json
        if ($marker.schemaVersion -ne 1 -or [IO.Path]::GetFullPath([string]$marker.packageRoot) -ne $root) {
            throw "Live runtime directory ownership mismatch: $name"
        }
        $ownedRuntimePrefixes += ([IO.Path]::GetFullPath($directory).TrimEnd('\') + '\')
    }
}

$listed = @{}
foreach ($item in $manifest.files) { $listed[[string]$item.path] = $item }
$actual = @{}
foreach ($file in Get-ChildItem -LiteralPath $root -File -Recurse) {
    $fullPath = [IO.Path]::GetFullPath($file.FullName)
    if ($ownedRuntimePrefixes | Where-Object { $fullPath.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) }) {
        continue
    }
    if ($file.Name -in @('package-manifest.json', 'SHA256SUMS')) { continue }
    $relative = $file.FullName.Substring($root.Length).TrimStart('\').Replace('\', '/')
    $actual[$relative] = $file
    if ($file.Extension.ToLowerInvariant() -in @('.py', '.pyc', '.pyo', '.pem', '.key', '.p12', '.pfx', '.sqlite', '.sqlite3', '.db')) {
        throw "Forbidden source/private/runtime file in package: $relative"
    }
    if ($relative -match '(^|/)(\.git|src|tests|__pycache__)(/|$)') {
        throw "Forbidden source tree in package: $relative"
    }
}
$listedSet = (($listed.Keys | Sort-Object) -join "`n")
$actualSet = (($actual.Keys | Sort-Object) -join "`n")
if ($listedSet -ne $actualSet) {
    throw 'Package manifest file set mismatch.'
}
foreach ($relative in $actual.Keys) {
    $hash = (Get-FileHash -LiteralPath $actual[$relative].FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($hash -ne [string]$listed[$relative].sha256 -or $actual[$relative].Length -ne [long]$listed[$relative].size) {
        throw "Checksum mismatch: $relative"
    }
}
$checksumLines = Get-Content -LiteralPath $checksumsPath | Where-Object { $_ -ne '' }
if ($checksumLines.Count -ne $listed.Count) { throw 'Checksum list count mismatch.' }
foreach ($line in $checksumLines) {
    if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { throw "Invalid checksum line: $line" }
    if (-not $listed.ContainsKey($Matches[2]) -or [string]$listed[$Matches[2]].sha256 -ne $Matches[1]) {
        throw "Checksum list does not match manifest: $($Matches[2])"
    }
}

$yamlPath = Join-Path $root 'agentteams\goai-agentteams-demo.yaml'
$yaml = Get-Content -LiteralPath $yamlPath -Raw
if ([regex]::Matches($yaml, '(?m)^kind:\s*Worker\s*$').Count -ne 3 -or [regex]::Matches($yaml, '(?m)^kind:\s*Team\s*$').Count -ne 1) {
    throw 'AgentTeams resources must contain exactly three Workers and one Team.'
}
if ($yaml -notmatch 'agentteams\.io/v1beta1' -or $yaml -match '/mcp/call') {
    throw 'AgentTeams resource API or standard MCP endpoint is invalid.'
}

$live = $null
if ($LiveMcp) {
    $metadataPath = Join-Path $root '.demo-run\runtime.json'
    $tokenPath = Join-Path $root '.demo-secrets\mcp-token.txt'
    if (-not (Test-Path -LiteralPath $metadataPath -PathType Leaf)) { throw 'Live MCP verification requires start.ps1 runtime metadata.' }
    if (-not (Test-Path -LiteralPath $tokenPath -PathType Leaf)) { throw 'Live MCP verification requires package-local token file.' }
    $metadata = Get-Content -LiteralPath $metadataPath -Raw | ConvertFrom-Json
    $token = (Get-Content -LiteralPath $tokenPath -Raw).Trim()
    $url = [string]$metadata.mcpUrl

    function Invoke-McpRequest([string]$Body, [string]$Bearer, [string]$SessionId = '') {
        $headers = @{ Authorization = "Bearer $Bearer"; Accept = 'application/json, text/event-stream' }
        if ($SessionId) { $headers['Mcp-Session-Id'] = $SessionId }
        return Invoke-WebRequest -Uri $url -Method Post -Headers $headers -ContentType 'application/json' -Body $Body -SkipHttpErrorCheck
    }
    $initializeBody = @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-06-18'; capabilities = @{}; clientInfo = @{ name = 'goai-package-verifier'; version = '1.0' } } } | ConvertTo-Json -Depth 8 -Compress
    $initialize = Invoke-McpRequest $initializeBody $token
    if ($initialize.StatusCode -ne 200) { throw "MCP initialize failed: HTTP $($initialize.StatusCode)" }
    $sessionId = [string]$initialize.Headers['Mcp-Session-Id']
    if (-not $sessionId) { throw 'MCP initialize did not return a session ID.' }
    $initializedBody = @{ jsonrpc = '2.0'; method = 'notifications/initialized'; params = @{} } | ConvertTo-Json -Compress
    $null = Invoke-McpRequest $initializedBody $token $sessionId
    $listBody = @{ jsonrpc = '2.0'; id = 2; method = 'tools/list'; params = @{} } | ConvertTo-Json -Compress
    $list = Invoke-McpRequest $listBody $token $sessionId
    if ($list.StatusCode -ne 200 -or $list.Content -notmatch 'acps\.runtime\.manifest') { throw 'MCP tools/list did not expose the runtime manifest tool.' }
    $callBody = @{ jsonrpc = '2.0'; id = 3; method = 'tools/call'; params = @{ name = 'acps.runtime.manifest'; arguments = @{ arguments = @{ toolName = 'acps.runtime.manifest' } } } } | ConvertTo-Json -Depth 8 -Compress
    $call = Invoke-McpRequest $callBody $token $sessionId
    if ($call.StatusCode -ne 200) { throw "MCP runtime manifest call failed: HTTP $($call.StatusCode)" }
    $callJson = $call.Content | ConvertFrom-Json
    if ($callJson.result.isError -ne $false -or -not $callJson.result.content -or $callJson.result.content[0].type -ne 'text') {
        throw 'MCP runtime manifest returned an error or invalid content shape.'
    }
    $manifestEnvelope = ([string]$callJson.result.content[0].text) | ConvertFrom-Json
    if ($manifestEnvelope.ok -ne $true -or $manifestEnvelope.result.count -ne 1 -or $manifestEnvelope.result.tools[0].name -ne 'acps.runtime.manifest') {
        throw 'MCP runtime manifest did not return the requested stable tool contract.'
    }
    $wrong = Invoke-McpRequest $initializeBody ($token + 'x')
    if ($wrong.StatusCode -ne 401) { throw "Wrong bearer token must fail closed with 401; observed $($wrong.StatusCode)." }
    $missing = Invoke-WebRequest -Uri $url -Method Post -Headers @{ Accept = 'application/json, text/event-stream' } -ContentType 'application/json' -Body $initializeBody -SkipHttpErrorCheck
    if ($missing.StatusCode -ne 401) { throw "Missing bearer token must fail closed with 401; observed $($missing.StatusCode)." }
    $live = @{ initialize = 200; toolsList = 200; runtimeManifest = 200; wrongBearer = 401; missingBearer = 401; sessionIdPresent = $true }
}

@{
    status = 'verified'
    files = $actual.Count
    agentTeamsVersion = 'v1.2.2'
    workers = 3
    team = 1
    standardMcpPath = '/mcp'
    liveMcp = $live
} | ConvertTo-Json -Depth 6 -Compress
