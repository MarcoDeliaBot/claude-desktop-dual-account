#Requires -Version 5.1
<#
.SYNOPSIS
    Starts a second, independent Claude desktop instance with its own profile.

.DESCRIPTION
    Claude desktop (Microsoft Store / MSIX build) only allows one instance per
    data folder. Launching it with a different --user-data-dir gives a second
    instance with its own sign-in, settings and sessions, running side by side
    with the main one. If the secondary instance is already running (also when
    it is hidden in the notification area), its window is brought back.

.PARAMETER ProfileName
    Name of the data folder under %LOCALAPPDATA% used by the secondary instance.
#>
param(
    [string]$ProfileName = 'Claude-Second'
)

$ErrorActionPreference = 'Stop'

$pkg = Get-AppxPackage -Name Claude | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pkg) {
    throw 'Claude desktop (Microsoft Store / MSIX build) is not installed for this Windows user.'
}

# The install path contains the version number, so it is resolved at every launch.
$exe = Join-Path $pkg.InstallLocation 'app\Claude.exe'
$dataDir = Join-Path $env:LOCALAPPDATA $ProfileName
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$dataDir`""
