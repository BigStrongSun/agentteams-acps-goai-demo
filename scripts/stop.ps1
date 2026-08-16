#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$PackageRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $PackageRoot).Path
$metadataPath = Join-Path $root '.demo-run\runtime.json'
if (-not (Test-Path -LiteralPath $metadataPath -PathType Leaf)) {
    @{ status = 'stopped'; reason = 'runtime-metadata-absent' } | ConvertTo-Json -Compress
    exit 0
}

$metadata = Get-Content -LiteralPath $metadataPath -Raw | ConvertFrom-Json
$expectedRoot = [IO.Path]::GetFullPath([string]$metadata.packageRoot)
$expectedBinary = [IO.Path]::GetFullPath([string]$metadata.binaryPath)
if (-not $expectedRoot.Equals($root, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to stop: runtime metadata belongs to another package root."
}
$processIds = @([int]$metadata.pid)
if (
    $metadata.PSObject.Properties.Name -contains 'launcherPid' -and
    [int]$metadata.launcherPid -gt 0 -and
    [int]$metadata.launcherPid -ne [int]$metadata.pid
) {
    $processIds += [int]$metadata.launcherPid
}

$ownedProcesses = @()
foreach ($processId in $processIds) {
    $process = Get-CimInstance Win32_Process -Filter "ProcessId=$processId" -ErrorAction SilentlyContinue
    if ($null -eq $process) { continue }
    $actualBinary = if ($process.ExecutablePath) { [IO.Path]::GetFullPath([string]$process.ExecutablePath) } else { '' }
    if (-not $actualBinary.Equals($expectedBinary, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to stop PID $processId`: executable ownership does not match the packaged Adapter."
    }
    $ownedProcesses += $process
}

foreach ($process in $ownedProcesses) {
    Stop-Process -Id ([int]$process.ProcessId) -Force -ErrorAction Stop
}
foreach ($process in $ownedProcesses) {
    $remaining = Get-Process -Id ([int]$process.ProcessId) -ErrorAction SilentlyContinue
    if ($remaining) {
        $remaining | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue
    }
    if (Get-CimInstance Win32_Process -Filter "ProcessId=$([int]$process.ProcessId)" -ErrorAction SilentlyContinue) {
        throw "Owned Adapter process did not exit: $($process.ProcessId)"
    }
}

Remove-Item -LiteralPath $metadataPath -Force
@{
    status = 'stopped'
    pid = [int]$metadata.pid
    stoppedPids = @($ownedProcesses | ForEach-Object { [int]$_.ProcessId })
    binaryPath = $expectedBinary
} | ConvertTo-Json -Compress
