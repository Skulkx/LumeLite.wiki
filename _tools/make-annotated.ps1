# Creates annotated documentation images from the raw captures.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$shots = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\screenshots\wpf'
$amber = [System.Drawing.ColorTranslator]::FromHtml('#FFC857')
$bg    = [System.Drawing.ColorTranslator]::FromHtml('#0E141B')
$white = [System.Drawing.Color]::White

function New-Font([float]$Size, [bool]$Bold = $true) {
    $style = if ($Bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    return New-Object System.Drawing.Font('Segoe UI', $Size, $style, [System.Drawing.GraphicsUnit]::Pixel)
}
function Draw-Badge($g, [string]$Text, [int]$X, [int]$Y, [int]$R, [float]$Size = 20) {
    $brush = New-Object System.Drawing.SolidBrush $amber
    $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(230, 255, 255, 255)), 2.5
    $g.FillEllipse($brush, $X - $R, $Y - $R, 2 * $R, 2 * $R)
    $g.DrawEllipse($pen, $X - $R, $Y - $R, 2 * $R, 2 * $R)
    $font = New-Font $Size
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $textBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml('#11161D'))
    $rect = New-Object System.Drawing.RectangleF ($X - $R), ($Y - $R), (2 * $R), (2 * $R)
    $g.DrawString($Text, $font, $textBrush, $rect, $sf)
    $font.Dispose(); $brush.Dispose(); $pen.Dispose(); $textBrush.Dispose()
}
function Draw-Line($g, [int]$X1, [int]$Y1, [int]$X2, [int]$Y2) {
    $pen = New-Object System.Drawing.Pen $amber, 2.5
    $g.DrawLine($pen, $X1, $Y1, $X2, $Y2)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush $amber), $X1 - 5, $Y1 - 5, 10, 10)
    $pen.Dispose()
}
function Draw-Text($g, [string]$Text, [int]$X, [int]$Y, [float]$Size = 17, [bool]$Bold = $false, $Color = $white) {
    $font = New-Font $Size $Bold
    $brush = New-Object System.Drawing.SolidBrush $Color
    $g.DrawString($Text, $font, $brush, $X, $Y)
    $font.Dispose(); $brush.Dispose()
}

# 1. Overview with numbered areas.
$src = [System.Drawing.Image]::FromFile((Join-Path $shots 'wpf-workspace-dark.png'))
$bmp = New-Object System.Drawing.Bitmap $src.Width, $src.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.DrawImage($src, 0, 0)
$marks = @(
    @('1', 274, 82),   # filter / search toolbar
    @('2', 24, 650),   # sources
    @('3', 330, 126),  # log list
    @('4', 430, 575),  # detail
    @('5', 173, 719),  # timeline controls
    @('6', 1440, 124), # analysis tabs
    @('7', 1250, 900)  # status bar
)
foreach ($m in $marks) { Draw-Badge $g $m[0] $m[1] $m[2] 17 20 }
$g.Dispose(); $src.Dispose()
$bmp.Save((Join-Path $shots 'wpf-workspace-annotated.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# 2. Timeline with numbered interactions.
$src = [System.Drawing.Image]::FromFile((Join-Path $shots 'wpf-timeline.png'))
$bmp = New-Object System.Drawing.Bitmap $src.Width, $src.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.DrawImage($src, 0, 0)
$marks = @(
    @('1', 50, 111),    # time filter chip
    @('2', 385, 692),   # metric chips
    @('3', 276, 717),   # zoom / fit / clear
    @('4', 384, 815),   # selected range
    @('5', 470, 812)    # warning / error bars
)
foreach ($m in $marks) { Draw-Badge $g $m[0] $m[1] $m[2] 17 20 }
$g.Dispose(); $src.Dispose()
$bmp.Save((Join-Path $shots 'wpf-timeline-annotated.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# 3. Composite that explains the scrollbar density map.
$src = [System.Drawing.Image]::FromFile((Join-Path $shots 'wpf-scrollbar-detail.png'))
$canvasW = 1160; $canvasH = $src.Height
$bmp = New-Object System.Drawing.Bitmap $canvasW, $canvasH
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear($bg)
$g.DrawImage($src, 0, 0)
$g.DrawLine((New-Object System.Drawing.Pen ([System.Drawing.ColorTranslator]::FromHtml('#2A3440')), 1), $src.Width, 0, $src.Width, $canvasH) | Out-Null

$rows = @(
    @('3', 398, 62,  440, 70,  'Scroll thumb', "Its size and position show how much of the filtered`nlog is visible and where you are."),
    @('1', 354, 180, 440, 205, 'Warning lane (amber)', "Brighter ticks mean more warnings in that part of`nthe log."),
    @('2', 366, 505, 440, 420, 'Error lane (red)', "A bright tick marks an error cluster. The lanes`nnever cover the scrollbar."),
    @('4', 364, 620, 440, 605, 'Whole filtered log', "Top to bottom maps the complete filtered list,`nnot just the visible rows.")
)
foreach ($row in $rows) {
    Draw-Line $g ([int]$row[1]) ([int]$row[2]) ([int]$row[3]) ([int]$row[4])
    Draw-Badge $g $row[0] ([int]$row[3]) ([int]$row[4]) 15 18
    Draw-Text $g $row[5] 470 ([int]$row[4] - 34) 20 $true
    Draw-Text $g $row[6] 470 ([int]$row[4] - 8) 16 $false ([System.Drawing.ColorTranslator]::FromHtml('#C8D2DC'))
}
$g.Dispose(); $src.Dispose()
$bmp.Save((Join-Path $shots 'wpf-scrollbar-annotated.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output 'Annotated images written.'
