# Requires: PowerShell 7 on Windows. Dot-source this file to drive UI Automation and capture windows.
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class UiNative {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
    [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
}
'@
[void][UiNative]::SetProcessDpiAwarenessContext([IntPtr](-4))
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

function Get-AppProcess([string]$Name) {
    for ($attempt = 0; $attempt -lt 10; $attempt++) {
        $procs = Get-Process -Name $Name -ErrorAction SilentlyContinue
        foreach ($proc in $procs) { $proc.Refresh() }
        $p = $procs | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
        if ($p) { return $p }
        Start-Sleep -Milliseconds 200
    }
    throw "Process '$Name' with a window not found."
}

function Get-AppRoot([string]$Name) {
    $p = Get-AppProcess $Name
    return [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
}

function Get-Descendants($Root) {
    return $Root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
}

function Find-Ui($Root, [string]$Name, [string]$Type = '', [switch]$Exact) {
    $items = Get-Descendants $Root
    foreach ($el in $items) {
        $n = $el.Current.Name
        if ($Exact) { if ($n -ne $Name) { continue } }
        else { if ($n -notlike $Name) { continue } }
        if ($Type -and $el.Current.ControlType.ProgrammaticName -ne "ControlType.$Type") { continue }
        return $el
    }
    return $null
}

function Find-UiAll($Root, [string]$Name, [string]$Type = '', [switch]$Exact) {
    $items = Get-Descendants $Root
    $result = @()
    foreach ($el in $items) {
        $n = $el.Current.Name
        if ($Exact) { if ($n -ne $Name) { continue } }
        else { if ($n -notlike $Name) { continue } }
        if ($Type -and $el.Current.ControlType.ProgrammaticName -ne "ControlType.$Type") { continue }
        $result += $el
    }
    return $result
}

function Get-UiRect($Element) {
    $r = $Element.Current.BoundingRectangle
    return [pscustomobject]@{ X = [int]$r.X; Y = [int]$r.Y; Width = [int]$r.Width; Height = [int]$r.Height; CX = [int]($r.X + $r.Width / 2); CY = [int]($r.Y + $r.Height / 2) }
}

function Invoke-Ui($Element) {
    $pattern = $null
    if ($Element.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$pattern)) { $pattern.Invoke(); return }
    if ($Element.TryGetCurrentPattern([System.Windows.Automation.TogglePattern]::Pattern, [ref]$pattern)) { $pattern.Toggle(); return }
    if ($Element.TryGetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern, [ref]$pattern)) { $pattern.Select(); return }
    throw "Element '$($Element.Current.Name)' has no Invoke/Toggle/SelectionItem pattern."
}

function Set-UiText($Element, [string]$Text) {
    $pattern = $null
    if ($Element.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$pattern)) { $pattern.SetValue($Text); return }
    throw "Element '$($Element.Current.Name)' has no ValuePattern."
}

function Click-At([int]$X, [int]$Y, [switch]$Double, [switch]$Right) {
    [void][UiNative]::SetCursorPos($X, $Y)
    Start-Sleep -Milliseconds 80
    if ($Right) {
        [UiNative]::mouse_event(0x0008, 0, 0, 0, [UIntPtr]::Zero)
        [UiNative]::mouse_event(0x0010, 0, 0, 0, [UIntPtr]::Zero)
    } else {
        [UiNative]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
        [UiNative]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
        if ($Double) {
            Start-Sleep -Milliseconds 60
            [UiNative]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
            [UiNative]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
        }
    }
}

function Set-Foreground($Process) {
    [void][UiNative]::SetForegroundWindow($Process.MainWindowHandle)
    Start-Sleep -Milliseconds 150
}

function Move-AppWindow($Process, [int]$X, [int]$Y) {
    # SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE
    [void][UiNative]::SetWindowPos($Process.MainWindowHandle, [IntPtr]::Zero, $X, $Y, 0, 0, 0x0001 -bor 0x0004 -bor 0x0010)
    Start-Sleep -Milliseconds 300
}

function Drag-Pointer([int]$FromX, [int]$FromY, [int]$ToX, [int]$ToY, [int]$Steps = 24) {
    [void][UiNative]::SetCursorPos($FromX, $FromY)
    Start-Sleep -Milliseconds 180
    [UiNative]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 120
    for ($i = 1; $i -le $Steps; $i++) {
        $x = [int]($FromX + ($ToX - $FromX) * $i / $Steps)
        $y = [int]($FromY + ($ToY - $FromY) * $i / $Steps)
        [void][UiNative]::SetCursorPos($x, $y)
        Start-Sleep -Milliseconds 28
    }
    Start-Sleep -Milliseconds 80
    [UiNative]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 250
}

function Scroll-At([int]$X, [int]$Y, [int]$Notches) {
    # Positive notches scroll up, negative notches scroll down.
    [void][UiNative]::SetCursorPos($X, $Y)
    Start-Sleep -Milliseconds 100
    $direction = if ($Notches -lt 0) { 1 } else { 0 }
    $count = [math]::Abs($Notches)
    for ($i = 0; $i -lt $count; $i++) {
        $delta = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int](120 * (1 - 2 * $direction))), 0)
        [UiNative]::mouse_event(0x0800, 0, 0, $delta, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 70
    }
    Start-Sleep -Milliseconds 400
}

function Capture-AppWindow([string]$ProcessName, [string]$OutputPath, [int]$MaxWidth = 1720, [string]$TitleLike = '*') {
    $proc = Get-Process -Name $ProcessName -ErrorAction Stop |
        Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -like $TitleLike } |
        Select-Object -First 1
    if (-not $proc) { throw "No window found for '$ProcessName'." }
    $rect = New-Object UiNative+RECT
    [UiNative]::GetWindowRect($proc.MainWindowHandle, [ref]$rect) | Out-Null
    $width = $rect.Right - $rect.Left
    $height = $rect.Bottom - $rect.Top
    $bmp = New-Object System.Drawing.Bitmap $width, $height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $hdc = $g.GetHdc()
    [UiNative]::PrintWindow($proc.MainWindowHandle, $hdc, 2) | Out-Null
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
        Write-Output "Saved $OutputPath (${MaxWidth}x${newHeight})"
    } else {
        $bmp.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        Write-Output "Saved $OutputPath (${width}x${height})"
    }
}

function Save-Crop([string]$Source, [string]$OutputPath, [int]$X, [int]$Y, [int]$Width, [int]$Height, [double]$Scale = 1.0) {
    $src = [System.Drawing.Image]::FromFile($Source)
    $outW = [int][math]::Round($Width * $Scale)
    $outH = [int][math]::Round($Height * $Scale)
    $dst = New-Object System.Drawing.Bitmap $outW, $outH
    $g = [System.Drawing.Graphics]::FromImage($dst)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $srcRect = New-Object System.Drawing.Rectangle $X, $Y, $Width, $Height
    $dstRect = New-Object System.Drawing.Rectangle 0, 0, $outW, $outH
    $g.DrawImage($src, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose(); $src.Dispose()
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutputPath) | Out-Null
    $dst.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $dst.Dispose()
    Write-Output "Saved $OutputPath (${outW}x${outH})"
}
