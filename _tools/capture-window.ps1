<#
.SYNOPSIS
    Captures the main window of a running process to a PNG file.
.DESCRIPTION
    Switches the capture thread to per-monitor DPI awareness first so the bitmap contains
    the complete window even on scaled displays. An optional maximum width downscales a
    copy for documentation while keeping the native-resolution original on disk.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ProcessName,
    [Parameter(Mandatory)][string]$OutputPath,
    [string]$TitleLike = '*',
    [int]$MaxWidth = 0
)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class LumeLiteCapture {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
}
'@
[void][LumeLiteCapture]::SetProcessDpiAwarenessContext([IntPtr](-4))
Add-Type -AssemblyName System.Drawing
$proc = Get-Process -Name $ProcessName -ErrorAction Stop |
    Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -like $TitleLike } |
    Select-Object -First 1
if (-not $proc) { throw "No window found for process '$ProcessName'." }
$rect = New-Object LumeLiteCapture+RECT
[LumeLiteCapture]::GetWindowRect($proc.MainWindowHandle, [ref]$rect) | Out-Null
$width = $rect.Right - $rect.Left
$height = $rect.Bottom - $rect.Top
$bmp = New-Object System.Drawing.Bitmap $width, $height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$hdc = $g.GetHdc()
[LumeLiteCapture]::PrintWindow($proc.MainWindowHandle, $hdc, 2) | Out-Null
$g.ReleaseHdc($hdc)
$g.Dispose()
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutputPath) | Out-Null
if ($MaxWidth -gt 0 -and $width -gt $MaxWidth) {
    $newHeight = [int][math]::Round($height * $MaxWidth / $width)
    $scaled = New-Object System.Drawing.Bitmap $MaxWidth, $newHeight
    $sg = [System.Drawing.Graphics]::FromImage($scaled)
    $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $sg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $sg.DrawImage($bmp, 0, 0, $MaxWidth, $newHeight)
    $sg.Dispose()
    $bmp.Dispose()
    $scaled.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $scaled.Dispose()
    Write-Output "Saved $OutputPath (${MaxWidth}x${newHeight}, source ${width}x${height})"
} else {
    $bmp.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Output "Saved $OutputPath (${width}x${height})"
}
