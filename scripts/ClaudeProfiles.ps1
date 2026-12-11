#Requires -Version 5.1
<#
.SYNOPSIS
    Shared functions for the extra Claude desktop profiles. Dot-source this file.

.DESCRIPTION
    Profile 1 is the normal Claude app. Profile N (2, 3, ...) is the same app
    started with --user-data-dir. By default its data folder is
    %USERPROFILE%\ClaudeProfiles\claude-N, outside AppData: the MSIX package
    redirects the files that the app writes in AppData to its private
    LocalCache folder, and extensions then fail to install.

    Windows groups taskbar buttons by AppUserModelID. The windows of profile N
    get their own ID (ClaudeProfiles.ClaudeN) and icon, so profile N has its
    own taskbar button and icon colour. The icon file must be outside AppData
    too: for the windows of the packaged Claude app, the taskbar shows a blank
    icon when the file is in AppData (tested on Windows 11).
#>

function Get-ClaudePackage {
    $pkg = Get-AppxPackage -Name Claude | Sort-Object Version -Descending | Select-Object -First 1
    if (-not $pkg) {
        throw 'Claude desktop (Microsoft Store / MSIX build) is not installed for this Windows user.'
    }
    $pkg
}

# Folder for the icons, outside AppData (see the description above).
function Get-ClaudeIconDir { Join-Path $env:USERPROFILE 'ClaudeProfiles' }

function Resolve-ClaudeProfile {
    param([int]$Number = 2, [string]$Name, [string]$DataDir, [string]$ProfileName)
    if ($Number -lt 2) { throw 'Number 1 is your main Claude app. Use 2 or higher.' }
    if (-not $Name) { $Name = "Claude $Number" }
    if (-not $DataDir) {
        if ($ProfileName) { $DataDir = Join-Path $env:LOCALAPPDATA $ProfileName }
        else { $DataDir = Join-Path $env:USERPROFILE "ClaudeProfiles\claude-$Number" }
    }
    [pscustomobject]@{
        Number  = $Number
        Name    = $Name
        DataDir = $DataDir.TrimEnd('\')
        AppId   = "ClaudeProfiles.Claude$Number"
        Icon    = Join-Path (Get-ClaudeIconDir) "profile-$Number.ico"
    }
}

function Test-InAppData([string]$Path) {
    foreach ($root in $env:LOCALAPPDATA, $env:APPDATA) {
        if ($Path.StartsWith($root.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    $false
}

if (-not ('ClaudeTaskbar' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class ClaudeTaskbar {
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    public struct PROPERTYKEY { public Guid fmtid; public uint pid; public PROPERTYKEY(Guid g, uint p) { fmtid = g; pid = p; } }

    [StructLayout(LayoutKind.Explicit, Size = 24)]
    public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }

    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore {
        [PreserveSig] int GetCount(out uint c);
        [PreserveSig] int GetAt(uint i, out PROPERTYKEY k);
        [PreserveSig] int GetValue(ref PROPERTYKEY k, out PROPVARIANT v);
        [PreserveSig] int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v);
        [PreserveSig] int Commit();
    }

    [DllImport("shell32.dll")]
    static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out IPropertyStore ps);

    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("ole32.dll")] static extern int PropVariantClear(ref PROPVARIANT pv);

    static readonly Guid FMT = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");

    static void SetStr(IPropertyStore ps, uint pid, string s) {
        PROPERTYKEY k = new PROPERTYKEY(FMT, pid);
        PROPVARIANT v = new PROPVARIANT();
        v.vt = 31; v.p = Marshal.StringToCoTaskMemUni(s);
        int hr = ps.SetValue(ref k, ref v);
        PropVariantClear(ref v);
        if (hr != 0) Marshal.ThrowExceptionForHR(hr);
    }

    public static string GetStr(IntPtr h, uint pid) {
        IPropertyStore ps; Guid iid = typeof(IPropertyStore).GUID;
        if (SHGetPropertyStoreForWindow(h, ref iid, out ps) != 0) return null;
        try {
            PROPERTYKEY k = new PROPERTYKEY(FMT, pid); PROPVARIANT v;
            if (ps.GetValue(ref k, out v) != 0) return null;
            string s = (v.vt == 31) ? Marshal.PtrToStringUni(v.p) : null;
            PropVariantClear(ref v);
            return s;
        } finally { Marshal.ReleaseComObject(ps); }
    }

    public static List<IntPtr> WindowsOf(uint[] pids) {
        List<IntPtr> list = new List<IntPtr>();
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (Array.IndexOf(pids, pid) >= 0 && IsWindowVisible(h) && GetWindowTextLength(h) > 0) list.Add(h);
            return true;
        }, IntPtr.Zero);
        return list;
    }

    public static void ApplyToWindow(IntPtr h, string aumid, string relaunchCmd, string name, string icon, bool refresh) {
        IPropertyStore ps; Guid iid = typeof(IPropertyStore).GUID;
        int hr = SHGetPropertyStoreForWindow(h, ref iid, out ps);
        if (hr != 0) Marshal.ThrowExceptionForHR(hr);
        try {
            SetStr(ps, 2, relaunchCmd);
            SetStr(ps, 4, name);
            SetStr(ps, 3, icon);
            SetStr(ps, 5, aumid);
            ps.Commit();
        } finally { Marshal.ReleaseComObject(ps); }
        if (refresh) { ShowWindow(h, 0); System.Threading.Thread.Sleep(200); ShowWindow(h, 8); }
    }
}
'@
}

# Gives the windows of the instance that uses $DataDir their own taskbar button.
# Windows forgets this when the window closes, so the launcher runs it at every start.
function Set-ClaudeWindowAppId {
    param([string]$DataDir, [string]$AppId, [string]$Name, [string]$Icon,
          [string]$Relaunch, [int]$WaitSec = 0, [switch]$Refresh)
    $deadline = (Get-Date).AddSeconds($WaitSec)
    do {
        $ids = @(Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" |
            Where-Object { $_.CommandLine -and $_.CommandLine.IndexOf($DataDir, [StringComparison]::OrdinalIgnoreCase) -ge 0 } |
            ForEach-Object { [uint32]$_.ProcessId })
        $windows = @()
        if ($ids.Count -gt 0) { $windows = @([ClaudeTaskbar]::WindowsOf([uint32[]]$ids)) }
        if ($windows.Count -gt 0) { break }
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)
    foreach ($h in $windows) {
        [ClaudeTaskbar]::ApplyToWindow($h, $AppId, $Relaunch, $Name, "$Icon,0", [bool]$Refresh)
    }
    $windows.Count
}

# Icon colour of profile N: 2 blue, 3 green, 4 purple, 5 and more grey.
function Get-ProfileColorMatrix([int]$Number) {
    $m = New-Object System.Drawing.Imaging.ColorMatrix
    switch ($Number) {
        2 { $m.Matrix00 = 0; $m.Matrix22 = 0; $m.Matrix20 = 1; $m.Matrix02 = 1 }
        3 { $m.Matrix00 = 0; $m.Matrix11 = 0; $m.Matrix10 = 1; $m.Matrix01 = 1 }
        4 { $m.Matrix00 = 0; $m.Matrix11 = 0; $m.Matrix22 = 0; $m.Matrix10 = 1; $m.Matrix21 = 1; $m.Matrix02 = 1 }
        default {
            $m.Matrix00 = 0.3;  $m.Matrix01 = 0.3;  $m.Matrix02 = 0.3
            $m.Matrix10 = 0.59; $m.Matrix11 = 0.59; $m.Matrix12 = 0.59
            $m.Matrix20 = 0.11; $m.Matrix21 = 0.11; $m.Matrix22 = 0.11
        }
    }
    $m
}

# The package folder name contains the version and is deleted on every Claude
# update, so an icon that points into it turns blank. Build a copy that stays.
# Every frame is a PNG (supported since Windows Vista).
function New-ClaudeProfileIcon {
    param([string]$AssetsDir, [string]$Path, [int]$Number)
    Add-Type -AssemblyName System.Drawing
    $attr = New-Object System.Drawing.Imaging.ImageAttributes
    $attr.SetColorMatrix((Get-ProfileColorMatrix $Number))
    $big = Join-Path $AssetsDir 'Square44x44Logo.targetsize-256.png'
    if (-not (Test-Path $big)) { throw "No icon images found in $AssetsDir" }
    $images = foreach ($size in 16, 24, 32, 48, 64, 256) {
        # Use the image made for this size when the package has it.
        $file = Join-Path $AssetsDir "Square44x44Logo.targetsize-$size.png"
        if (-not (Test-Path $file)) { $file = $big }
        $src = New-Object System.Drawing.Bitmap($file)
        $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $size, $size)),
            0, 0, $src.Width, $src.Height, [System.Drawing.GraphicsUnit]::Pixel, $attr)
        $g.Dispose(); $src.Dispose()
        $ms = New-Object IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        @{ Size = $size; Bytes = $ms.ToArray() }
    }
    $images = @($images)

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
