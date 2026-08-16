#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$PackageRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [switch]$RequireFullDemo
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $PackageRoot).Path
$binary = Join-Path $root 'adapter\acps-adapter-runtime.exe'
$configPath = Join-Path $root 'config\demo-config.json'
if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) { throw "Packaged Adapter binary missing: $binary" }
if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) { throw "Demo config missing: $configPath" }
$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
if ($config.agentTeams.version -ne 'v1.2.2') { throw 'AgentTeams must be fixed to v1.2.2.' }
if ($config.adapter.mcpPath -ne '/mcp') { throw 'Only standard Streamable HTTP /mcp is supported.' }
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Docker CLI is required by AgentTeams.' }

function Assert-AgentTeamsVersion {
    $agt = Get-Command agt -ErrorAction SilentlyContinue
    if ($agt) {
        $versionOutput = (& $agt.Source version 2>&1 | Out-String)
        if ($versionOutput -notmatch 'v1\.2\.2') { throw "agt is present but not verified as v1.2.2: $versionOutput" }
        return 'agt'
    }
    if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
        throw 'Neither agt nor WSL AgentTeams verification is available.'
    }
    $wslDistro = if ($env:ACPS_AGENTTEAMS_WSL_DISTRO) { $env:ACPS_AGENTTEAMS_WSL_DISTRO } else { [string]$config.agentTeams.wslDistro }
    $repositoryPath = if ($env:ACPS_AGENTTEAMS_REPOSITORY_PATH) { $env:ACPS_AGENTTEAMS_REPOSITORY_PATH } else { [string]$config.agentTeams.repositoryPath }
    if (-not $repositoryPath -or $repositoryPath.StartsWith('<set-via-')) {
        throw 'Set ACPS_AGENTTEAMS_REPOSITORY_PATH to the AgentTeams v1.2.2 checkout inside WSL.'
    }
    $tag = (& wsl.exe -d $wslDistro -- git -C $repositoryPath describe --tags --exact-match 2>&1 | Out-String).Trim()
    $commit = (& wsl.exe -d $wslDistro -- git -C $repositoryPath rev-parse HEAD 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or $tag -ne 'v1.2.2' -or $commit -ne [string]$config.agentTeams.commit) {
        throw "WSL AgentTeams version mismatch. expected v1.2.2/$($config.agentTeams.commit), observed $tag/$commit"
    }
    return "wsl:$wslDistro"
}

$agentTeamsCheck = Assert-AgentTeamsVersion
if ($RequireFullDemo) {
    if ($env:ACPS_AGENTTEAMS_MODEL_CONFIGURED -ne 'true') {
        throw 'Full Demo requires AgentTeams model credentials configured out of band.'
    }
    if ($env:ACPS_EXTERNAL_PROFILE_CONFIGURED -ne 'true') {
        throw 'Full Demo requires a real external ACPs profile configured in package-local state.'
    }
}

$hostAddress = [string]$config.adapter.host
$port = [int]$config.adapter.port
$probeAddress = if ($hostAddress -eq '0.0.0.0') { '127.0.0.1' } elseif ($hostAddress -eq '::') { '::1' } else { $hostAddress }
$probe = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Parse($hostAddress), $port)
try { $probe.Start() } catch { throw "Adapter port $hostAddress`:$port is already in use." } finally { $probe.Stop() }

$stateRoot = Join-Path $root 'state'
$runRoot = Join-Path $root '.demo-run'
$secretRoot = Join-Path $root '.demo-secrets'
foreach ($directory in @($stateRoot, $runRoot, $secretRoot)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    @{ packageRoot = $root; schemaVersion = 1 } | ConvertTo-Json -Compress | Set-Content -LiteralPath (Join-Path $directory '.acps-goai-demo-owned.json') -Encoding utf8NoBOM
}
$tokenPath = Join-Path $secretRoot 'mcp-token.txt'
if (-not (Test-Path -LiteralPath $tokenPath -PathType Leaf)) {
    $bytes = [byte[]]::new(32)
    [Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
    $token = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    Set-Content -LiteralPath $tokenPath -Value $token -NoNewline -Encoding ascii
    if (Get-Command icacls.exe -ErrorAction SilentlyContinue) {
        & icacls.exe $tokenPath /inheritance:r /grant:r "$env:USERNAME`:R" | Out-Null
    }
}
$token = (Get-Content -LiteralPath $tokenPath -Raw).Trim()
if ($token.Length -lt 32) { throw 'Package-local MCP token file is invalid.' }

$database = Join-Path $root ([string]$config.adapter.database)
New-Item -ItemType Directory -Path (Split-Path -Parent $database) -Force | Out-Null
$quotedDatabase = '"' + $database + '"'
$stdout = Join-Path $runRoot 'adapter.stdout.log'
$stderr = Join-Path $runRoot 'adapter.stderr.log'
$arguments = @(
    '--transport', 'streamable-http',
    '--host', $hostAddress,
    '--port', [string]$port,
    '--db', $quotedDatabase,
    '--bearer-token-env', 'ACPS_ADAPTER_MCP_HTTP_TOKEN',
    '--max-request-bytes', [string]$config.adapter.maxRequestBytes,
    '--max-concurrency', [string]$config.adapter.maxConcurrency,
    '--request-timeout-seconds', [string]$config.adapter.requestTimeoutSeconds,
    '--rate-limit-per-minute', [string]$config.adapter.rateLimitPerMinute
)
$priorToken = $env:ACPS_ADAPTER_MCP_HTTP_TOKEN
try {
    $env:ACPS_ADAPTER_MCP_HTTP_TOKEN = $token
    $process = Start-Process -FilePath $binary -ArgumentList $arguments -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
} finally {
    if ($null -eq $priorToken) { Remove-Item Env:ACPS_ADAPTER_MCP_HTTP_TOKEN -ErrorAction SilentlyContinue } else { $env:ACPS_ADAPTER_MCP_HTTP_TOKEN = $priorToken }
}

$deadline = [DateTimeOffset]::UtcNow.AddSeconds(30)
$ready = $false
while ([DateTimeOffset]::UtcNow -lt $deadline) {
    if ($process.HasExited) {
        $errorTail = if (Test-Path -LiteralPath $stderr) { (Get-Content -LiteralPath $stderr -Tail 20 | Out-String).Trim() } else { '' }
        throw "Packaged Adapter exited during startup. $errorTail"
    }
    try {
        $client = [Net.Sockets.TcpClient]::new()
        $client.Connect($probeAddress, $port)
        $client.Dispose()
        $ready = $true
        break
    } catch {
        Start-Sleep -Milliseconds 250
    }
}
if (-not $ready) {
    Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    throw "Packaged Adapter did not listen on $probeAddress`:$port within 30 seconds."
}
$listener = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction Stop |
    Where-Object { $_.LocalAddress -in @($hostAddress, '0.0.0.0', '::') } |
    Select-Object -First 1
if (-not $listener) {
    Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    throw 'Adapter readiness probe succeeded but no owned listening process was found.'
}
$runtimeProcess = Get-Process -Id $listener.OwningProcess -ErrorAction Stop
if ([IO.Path]::GetFullPath($runtimeProcess.Path) -ne [IO.Path]::GetFullPath($binary)) {
    Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    throw 'Adapter listener executable does not match the packaged binary.'
}

$metadata = [ordered]@{
    schemaVersion = 1
    pid = $runtimeProcess.Id
    launcherPid = $process.Id
    binaryPath = [IO.Path]::GetFullPath($binary)
    packageRoot = $root
    databasePath = [IO.Path]::GetFullPath($database)
    mcpUrl = "http://127.0.0.1`:$port/mcp"
    startedAt = [DateTimeOffset]::UtcNow.ToString('o')
    agentTeamsCheck = $agentTeamsCheck
    fullDemoPrerequisitesChecked = [bool]$RequireFullDemo
}
$metadata | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $runRoot 'runtime.json') -Encoding utf8NoBOM
@{
    status = 'started'
    pid = $runtimeProcess.Id
    mcpUrl = $metadata.mcpUrl
    next = 'Run scripts/verify.ps1 -LiveMcp, then apply agentteams/goai-agentteams-demo.yaml.'
    fullDemoPrerequisitesChecked = [bool]$RequireFullDemo
} | ConvertTo-Json -Compress
