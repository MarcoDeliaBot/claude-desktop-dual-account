#Requires -Version 5.1
<#
.SYNOPSIS
    Copies an existing extra profile (for example from version 1) to a data
    folder outside AppData.

.DESCRIPTION
    Version 1 kept the data folder in %LOCALAPPDATA%. The Microsoft Store
    (MSIX) package redirects the files that the app writes there to its private
    LocalCache folder, and extensions then fail to install. This script copies
    the profile to the new folder, so the account stays signed in.

    It copies from the real location: the package's LocalCache copy when it
    exists, otherwise the folder itself. It never deletes the old folder:
    delete it yourself when the new profile has worked for a few days.

    Close the Claude window of that profile first, also in the notification area.

.PARAMETER From
    Old data folder: a full path, or a folder name under %LOCALAPPDATA%
    (for example Claude-Second).

.PARAMETER Number
    Profile number of the destination (default 2). The destination is
    %USERPROFILE%\ClaudeProfiles\claude-<Number>.

.PARAMETER DataDir
    Full path of the destination, instead of the default.
#>
param(
    [Parameter(Mandatory = $true)][string]$From,
    [int]$Number = 2,
    [string]$DataDir
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')

$pkg = Get-ClaudePackage
$p = Resolve-ClaudeProfile -Number $Number -DataDir $DataDir
if (-not [IO.Path]::IsPathRooted($From)) { $From = Join-Path $env:LOCALAPPDATA $From }
$From = $From.TrimEnd('\')

$running = Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" | Where-Object {
    $_.CommandLine -and (
        $_.CommandLine.IndexOf($From, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or
        $_.CommandLine.IndexOf($p.DataDir, [StringComparison]::OrdinalIgnoreCase) -ge 0)
}
if ($running) { throw "Close the Claude window that uses this profile (also in the notification area), then run this again." }

# Find the real location: the package's LocalCache copy, when it has more files.
function Get-FileCount([string]$Path) {
    if (-not (Test-Path $Path)) { return 0 }
    @(Get-ChildItem $Path -Recurse -Force -File -ErrorAction SilentlyContinue).Count
}
$source = $From
foreach ($root in @(@{ Path = $env:LOCALAPPDATA; Cache = 'Local' }, @{ Path = $env:APPDATA; Cache = 'Roaming' })) {
    $prefix = $root.Path.TrimEnd('\') + '\'
    if ($From.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        $cache = Join-Path $env:LOCALAPPDATA ('Packages\{0}\LocalCache\{1}\{2}' -f $pkg.PackageFamilyName, $root.Cache, $From.Substring($prefix.Length))
        if ((Get-FileCount $cache) -gt (Get-FileCount $From)) { $source = $cache }
    }
}
if ((Get-FileCount $source) -eq 0) { throw "No profile files found in $From." }

if ((Test-Path $p.DataDir) -and (Get-ChildItem $p.DataDir -Force | Select-Object -First 1)) {
    throw "The destination is not empty: $($p.DataDir)"
}

$log = Join-Path $env:TEMP 'claude-profile-move.log'
Write-Host "Copying $source"
Write-Host "     to $($p.DataDir)"
& robocopy.exe $source $p.DataDir /E /COPY:DAT /DCOPY:T /XJ /R:1 /W:1 /NP /NFL /NDL "/LOG:$log" | Out-Null
if ($LASTEXITCODE -ge 8) { throw "The copy failed (robocopy code $LASTEXITCODE). See $log" }

Write-Host ''
Write-Host "Copied $(Get-FileCount $p.DataDir) files. The old folder was not deleted: $From"
Write-Host "Next: run Install.ps1 -Number $($p.Number), then open '$($p.Name)'."
