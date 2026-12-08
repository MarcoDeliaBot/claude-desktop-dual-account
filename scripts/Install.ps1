#Requires -Version 5.1
<#
.SYNOPSIS
    Installs Start menu and desktop shortcuts for a second Claude desktop account.

.DESCRIPTION
    Copies the scripts to %LOCALAPPDATA%\ClaudeSecondary and creates two
    shortcuts, in the Start menu and on the desktop:
      "<Name>"          opens the secondary Claude instance;
      "<Name> - Login"  starts the secondary instance and the sign-in forwarder
                        for 10 minutes (needed only for the first sign-in, or
                        after signing out).
    The shortcuts run through a small .vbs launcher so no console window flashes.

.PARAMETER Name
    Display name of the shortcuts.

.PARAMETER ProfileName
    Data folder name under %LOCALAPPDATA% of the secondary instance.

.PARAMETER NoDesktop
    Create the Start menu shortcuts only.
#>
param(
    [string]$Name = 'Claude 2',
    [string]$ProfileName = 'Claude-Second',
    [switch]$NoDesktop
)

$ErrorActionPreference = 'Stop'

$pkg = Get-AppxPackage -Name Claude | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pkg) {
    throw 'Claude desktop (Microsoft Store / MSIX build) is not installed for this Windows user.'
}

$installDir = Join-Path $env:LOCALAPPDATA 'ClaudeSecondary'
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
foreach ($f in 'Start-ClaudeSecondary.ps1', 'Watch-ClaudeLogin.ps1') {
    Copy-Item -Path (Join-Path $PSScriptRoot $f) -Destination $installDir -Force
}

$ps = 'powershell.exe -NoProfile -ExecutionPolicy Bypass'
$start = "$installDir\Start-ClaudeSecondary.ps1"
$watch = "$installDir\Watch-ClaudeLogin.ps1"

# VBScript doubles quotes inside string literals.
$openVbs = @"
CreateObject("WScript.Shell").Run "$ps -WindowStyle Hidden -File ""$start"" -ProfileName ""$ProfileName""", 0, False
"@
$loginVbs = @"
Set sh = CreateObject("WScript.Shell")
sh.Run "$ps -WindowStyle Minimized -File ""$watch"" -ProfileName ""$ProfileName"" -Minutes 10", 7, False
sh.Run "$ps -WindowStyle Hidden -File ""$start"" -ProfileName ""$ProfileName""", 0, False
"@
$openVbsPath = Join-Path $installDir "$Name.vbs"
$loginVbsPath = Join-Path $installDir "$Name - Login.vbs"
Set-Content -Path $openVbsPath -Value $openVbs -Encoding ASCII
Set-Content -Path $loginVbsPath -Value $loginVbs -Encoding ASCII

$icon = (Join-Path $pkg.InstallLocation 'app\Claude.exe') + ',0'
$wscript = Join-Path $env:WINDIR 'System32\wscript.exe'
$shell = New-Object -ComObject WScript.Shell

$folders = @([Environment]::GetFolderPath('Programs'))
if (-not $NoDesktop) { $folders += [Environment]::GetFolderPath('Desktop') }

foreach ($folder in $folders) {
    foreach ($item in @(
            @{ File = "$Name.lnk"; Vbs = $openVbsPath; Text = 'Claude desktop with the second account' },
            @{ File = "$Name - Login.lnk"; Vbs = $loginVbsPath; Text = 'Sign in the second Claude account' })) {
        $lnk = $shell.CreateShortcut((Join-Path $folder $item.File))
        $lnk.TargetPath = $wscript
        $lnk.Arguments = "`"$($item.Vbs)`""
        $lnk.IconLocation = $icon
        $lnk.Description = $item.Text
        $lnk.Save()
        Write-Host "Created: $(Join-Path $folder $item.File)"
    }
}

Write-Host ''
Write-Host "Done. First time: sign out of claude.ai in your default browser, then open '$Name - Login'."
