#Requires -Version 5.1
<#
.SYNOPSIS
    Forwards the browser sign-in hand-off to the secondary Claude instance.

.DESCRIPTION
    After you sign in in the browser, the browser hands the result back to the
    app with a claude://login/... link. On the Microsoft Store (MSIX) build,
    Windows opens that link through the package's protocol registration, which
    ignores HKCU\Software\Classes\claude and always starts the app without a
    custom --user-data-dir, so the link reaches the MAIN instance and the
    secondary one never gets signed in.

    This script watches, for a limited time, for Claude.exe processes started
    with a claude://login/ link and starts the secondary instance with the same
    link. Electron's single-instance lock then hands the link to the running
    secondary window, which completes the sign-in.

    Only claude://login/ links are forwarded. The query string (one-time codes)
    is never written to the log or to the console.

.PARAMETER DataDir
    Full path of the data folder of the secondary instance.

.PARAMETER ProfileName
    Version 1 option: data folder name under %LOCALAPPDATA%. Used only when
    -DataDir is not given.

.PARAMETER Minutes
    How long to listen before exiting on its own.
#>
param(
    [string]$DataDir,
    [string]$ProfileName = 'Claude-Second',
    [int]$Minutes = 10
)

$ErrorActionPreference = 'Stop'

$pkg = Get-AppxPackage -Name Claude | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pkg) {
    throw 'Claude desktop (Microsoft Store / MSIX build) is not installed for this Windows user.'
}
$exe = Join-Path $pkg.InstallLocation 'app\Claude.exe'
$dataDir = if ($DataDir) { $DataDir.TrimEnd('\') } else { Join-Path $env:LOCALAPPDATA $ProfileName }
$logFile = Join-Path $env:TEMP 'claude-secondary-login.log'

function Write-Log([string]$Message) {
    $line = '{0} {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message
    Write-Host $line
    Add-Content -Path $logFile -Value $line -Encoding UTF8
}

$seen = @{}
$deadline = (Get-Date).AddMinutes($Minutes)
Write-Log "Listening for the Claude sign-in link for $Minutes minutes (data folder: $dataDir)."

while ((Get-Date) -lt $deadline) {
    $procs = Get-CimInstance Win32_Process `
        -Filter "Name='Claude.exe' AND CommandLine LIKE '%claude://login/%'" `
        -ErrorAction SilentlyContinue

    foreach ($p in $procs) {
        if ($seen.ContainsKey($p.ProcessId)) { continue }
        $seen[$p.ProcessId] = $true

        # Skip the launches this script makes itself.
        if ($p.CommandLine -like "*$dataDir*") { continue }

        $match = [regex]::Match($p.CommandLine, 'claude://login/[^"\s]+')
        if (-not $match.Success) { continue }

        $url = $match.Value
        Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$dataDir`"", '--', "`"$url`""
        Write-Log ('Forwarded to the secondary instance: {0}' -f ($url -split '\?')[0])
    }
    Start-Sleep -Milliseconds 100
}

Write-Log 'Stopped listening.'
