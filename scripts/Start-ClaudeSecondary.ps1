#Requires -Version 5.1
<#
.SYNOPSIS
    Starts an extra, independent Claude desktop instance with its own profile.

.DESCRIPTION
    Claude desktop (Microsoft Store / MSIX build) only allows one instance per
    data folder. Launching it with a different --user-data-dir gives another
    instance with its own sign-in, settings and sessions, running side by side
    with the main one. If that instance is already running (also when it is
    hidden in the notification area), its window is brought back.

    With -AppId, its windows then get their own taskbar button. Windows forgets
    this when a window closes, so it is applied at every start.

.PARAMETER DataDir
    Full path of the data folder of the extra instance.

.PARAMETER ProfileName
    Version 1 option: data folder name under %LOCALAPPDATA%. Used only when
    -DataDir is not given.

.PARAMETER AppId
    Taskbar ID of the profile, for example ClaudeProfiles.Claude2.

.PARAMETER Name
    Name shown when the taskbar button is pinned.

.PARAMETER Icon
    Icon file of the profile.
#>
param(
    [string]$DataDir,
    [string]$ProfileName = 'Claude-Second',
    [string]$AppId,
    [string]$Name,
    [string]$Icon
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ClaudeProfiles.ps1')

$pkg = Get-ClaudePackage

# The install path contains the version number, so it is resolved at every launch.
$exe = Join-Path $pkg.InstallLocation 'app\Claude.exe'
if (-not $DataDir) { $DataDir = Join-Path $env:LOCALAPPDATA $ProfileName }
$DataDir = $DataDir.TrimEnd('\')
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null

if (-not $AppId) {
    Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$DataDir`""
    return
}

$vbs = Join-Path $PSScriptRoot "$Name.vbs"
$relaunch = '"{0}" "{1}"' -f (Join-Path $env:WINDIR 'System32\wscript.exe'), $vbs
Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$DataDir`""

try {
    Set-ClaudeWindowAppId -DataDir $DataDir -AppId $AppId -Name $Name -Icon $Icon -Relaunch $relaunch -WaitSec 60 -Refresh | Out-Null
}
catch {
    # The app works without it; only the taskbar button stays grouped.
}
