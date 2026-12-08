#Requires -Version 5.1
<#
.SYNOPSIS
    Removes the shortcuts and scripts installed by Install.ps1.

.PARAMETER Name
    Display name used when installing.

.PARAMETER ProfileName
    Data folder name under %LOCALAPPDATA% of the secondary instance.

.PARAMETER RemoveProfile
    Also delete the secondary profile (its sign-in, settings and local data).
    Close the secondary Claude window first.
#>
param(
    [string]$Name = 'Claude 2',
    [string]$ProfileName = 'Claude-Second',
    [switch]$RemoveProfile
)

foreach ($folder in [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Desktop')) {
    foreach ($file in "$Name.lnk", "$Name - Login.lnk") {
        $path = Join-Path $folder $file
        if (Test-Path $path) { Remove-Item $path -Force; Write-Host "Removed: $path" }
    }
}

$installDir = Join-Path $env:LOCALAPPDATA 'ClaudeSecondary'
foreach ($file in "$Name.vbs", "$Name - Login.vbs") {
    $path = Join-Path $installDir $file
    if (Test-Path $path) { Remove-Item $path -Force }
}
# Remove the scripts only when no other installed name still uses them.
if ((Test-Path $installDir) -and -not (Get-ChildItem $installDir -Filter '*.vbs')) {
    Remove-Item $installDir -Recurse -Force
    Write-Host "Removed: $installDir"
}

if ($RemoveProfile) {
    $dataDir = Join-Path $env:LOCALAPPDATA $ProfileName
    if (Test-Path $dataDir) { Remove-Item $dataDir -Recurse -Force; Write-Host "Removed profile: $dataDir" }
}
