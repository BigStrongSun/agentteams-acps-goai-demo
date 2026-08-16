#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$PackageRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [string]$StatePath,
    [string]$RunPath,
    [string]$SecretsPath,
    [switch]$RemoveToken
)

$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $PackageRoot).Path).TrimEnd('\')
if (-not $StatePath) { $StatePath = Join-Path $root 'state' }
if (-not $RunPath) { $RunPath = Join-Path $root '.demo-run' }
if (-not $SecretsPath) { $SecretsPath = Join-Path $root '.demo-secrets' }

function Assert-PackageChild([string]$Candidate, [string[]]$AllowedLeaves) {
    $resolved = [IO.Path]::GetFullPath($Candidate).TrimEnd('\')
    $prefix = $root + [IO.Path]::DirectorySeparatorChar
    if (-not $resolved.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to reset outside package root: $resolved"
    }
    $relative = $resolved.Substring($prefix.Length)
    if ($relative.Contains([IO.Path]::DirectorySeparatorChar) -or $relative -notin $AllowedLeaves) {
        throw "Refusing to reset unrecognized package path: $resolved"
    }
    return $resolved
}

$targets = @(
    @{ path = (Assert-PackageChild $StatePath @('state')); requiredMarker = $true },
    @{ path = (Assert-PackageChild $RunPath @('.demo-run')); requiredMarker = $true }
)
if ($RemoveToken) {
    $targets += @{ path = (Assert-PackageChild $SecretsPath @('.demo-secrets')); requiredMarker = $true }
}

$runtimeMetadata = Join-Path $root '.demo-run\runtime.json'
if (Test-Path -LiteralPath $runtimeMetadata -PathType Leaf) {
    throw 'Refusing to reset while package runtime metadata exists; run stop.ps1 first.'
}

$removed = @()
foreach ($target in $targets) {
    if (-not (Test-Path -LiteralPath $target.path)) { continue }
    $markerPath = Join-Path $target.path '.acps-goai-demo-owned.json'
    if (-not (Test-Path -LiteralPath $markerPath -PathType Leaf)) {
        throw "Refusing to reset directory without ownership marker: $($target.path)"
    }
    $marker = Get-Content -LiteralPath $markerPath -Raw | ConvertFrom-Json
    $markerRoot = [IO.Path]::GetFullPath([string]$marker.packageRoot).TrimEnd('\')
    if (-not $markerRoot.Equals($root, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to reset directory owned by another package: $($target.path)"
    }
    if ($RemoveToken -and $target.path.Equals($SecretsPath, [StringComparison]::OrdinalIgnoreCase)) {
        $tokenPath = Join-Path $target.path 'mcp-token.txt'
        if ((Test-Path -LiteralPath $tokenPath -PathType Leaf) -and (Get-Command icacls.exe -ErrorAction SilentlyContinue)) {
            & icacls.exe $tokenPath /inheritance:e /grant:r "$env:USERNAME`:F" | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'Unable to restore package-token delete permission.' }
        }
    }
    Remove-Item -LiteralPath $target.path -Recurse -Force
    $removed += $target.path
}

@{ status = 'reset'; removed = $removed; tokenRemoved = [bool]$RemoveToken } | ConvertTo-Json -Compress
