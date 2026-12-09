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

# The package folder name contains the version and is deleted on every Claude
# update, so an icon that points into it turns blank. Build a copy that stays.
function New-ClaudeIcon {
    param([string]$AssetsDir, [string]$Path)
    Add-Type -AssemblyName System.Drawing
    $images = foreach ($size in 16, 24, 32, 48, 256) {
        $png = Join-Path $AssetsDir "Square44x44Logo.targetsize-$size.png"
        if (-not (Test-Path $png)) { continue }
        if ($size -ge 256) {
            # Windows reads a PNG frame only at 256 pixels.
            @{ Size = $size; Bytes = [IO.File]::ReadAllBytes($png) }
            continue
        }
        # Smaller frames: 32-bit bitmap, rows bottom-up, followed by an empty mask.
        $bmp = New-Object System.Drawing.Bitmap($png)
        $ms = New-Object IO.MemoryStream
        $bw = New-Object IO.BinaryWriter($ms)
        $bw.Write([uint32]40); $bw.Write([int32]$size); $bw.Write([int32]($size * 2))
        $bw.Write([uint16]1); $bw.Write([uint16]32)
        1..6 | ForEach-Object { $bw.Write([uint32]0) }
        for ($y = $size - 1; $y -ge 0; $y--) {
            for ($x = 0; $x -lt $size; $x++) {
                $c = $bmp.GetPixel($x, $y)
                $bw.Write([byte]$c.B); $bw.Write([byte]$c.G); $bw.Write([byte]$c.R); $bw.Write([byte]$c.A)
            }
        }
        $maskRow = [int][math]::Floor(($size + 31) / 32) * 4
        $bw.Write((New-Object byte[] ($maskRow * $size)))
        $bw.Flush()
        $bmp.Dispose()
        @{ Size = $size; Bytes = $ms.ToArray() }
    }
    $images = @($images)
    if ($images.Count -eq 0) { throw "No icon images found in $AssetsDir" }

    $out = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter($out)
    $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$images.Count)
    $offset = 6 + 16 * $images.Count
    foreach ($i in $images) {
        $dim = if ($i.Size -ge 256) { 0 } else { $i.Size }
        $w.Write([byte]$dim); $w.Write([byte]$dim); $w.Write([byte]0); $w.Write([byte]0)
        $w.Write([uint16]1); $w.Write([uint16]32)
        $w.Write([uint32]$i.Bytes.Length); $w.Write([uint32]$offset)
        $offset += $i.Bytes.Length
    }
    foreach ($i in $images) { $w.Write($i.Bytes) }
    $w.Flush()
    [IO.File]::WriteAllBytes($Path, $out.ToArray())
}

$iconPath = Join-Path $installDir 'claude.ico'
try {
    New-ClaudeIcon -AssetsDir (Join-Path $pkg.InstallLocation 'assets') -Path $iconPath
    $icon = "$iconPath,0"
}
catch {
    Write-Warning "Could not build the icon file ($($_.Exception.Message)). The shortcuts will use Claude.exe; run Install.ps1 again if their icon turns blank after a Claude update."
    $icon = (Join-Path $pkg.InstallLocation 'app\Claude.exe') + ',0'
}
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
