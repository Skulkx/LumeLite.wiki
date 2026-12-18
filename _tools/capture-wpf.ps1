<#
.SYNOPSIS
    Drives the release build of the WPF app with the synthetic demo logs and captures
    documentation screenshots. The user's real session file is backed up and restored.
#>
[CmdletBinding()]
param(
    [string]$MainRepo = 'C:\Ablage\Projekte\C#\AI Claude Tools\MultiLogViewer2',
    [string]$WikiRoot = 'C:\Ablage\Projekte\C#\AI Claude Tools\LumeLite.wiki'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'UiHelpers.ps1')

$shots = Join-Path $WikiRoot 'assets\screenshots\wpf'
$raw = 'C:\Users\jstei\AppData\Local\Temp\opencode\lumelite-raw'
New-Item -ItemType Directory -Force -Path $shots, $raw | Out-Null

$session = Join-Path $env:APPDATA 'LumeLite\session.json'
$sessionBackup = 'C:\Users\jstei\AppData\Local\Temp\opencode\lumelite-session-real-backup.json'
if (Test-Path $session) { Copy-Item $session $sessionBackup -Force }

function Get-Root { Get-AppRoot 'LumeLite' }
function Find-ButtonLike([string]$Name) {
    $root = Get-Root
    return Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Button' -and $_.Current.Name -like $Name
    } | Select-Object -First 1
}
function Click-Element($Element) {
    $r = Get-UiRect $Element
    Click-At $r.CX $r.CY
    Start-Sleep -Milliseconds 500
}
function Click-ButtonLike([string]$Name) {
    $b = Find-ButtonLike $Name
    if (-not $b) { throw "Button like '$Name' not found." }
    Click-Element $b
}
function Click-RightTab([string]$Name) {
    $root = Get-Root
    $tab = Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.RadioButton' -and $_.Current.Name -like "*$Name*"
    } | Select-Object -First 1
    if (-not $tab) { throw "Right tab '$Name' not found." }
    Click-Element $tab
}
function Get-EditBoxes {
    $root = Get-Root
    return @(Get-Descendants $root | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Edit' })
}
function Wait-Until([scriptblock]$Condition, [int]$TimeoutSeconds = 20, [string]$What = 'condition') {
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        try { if (& $Condition) { return } } catch { }
        Start-Sleep -Milliseconds 300
    }
    throw "Timed out waiting for $What"
}

$proc = $null
try {
    Get-Process LumeLite -ErrorAction SilentlyContinue | ForEach-Object { $_.CloseMainWindow() | Out-Null; if (-not $_.WaitForExit(3000)) { $_.Kill() } }
    Start-Sleep -Milliseconds 500
    if (Test-Path $session) { Remove-Item $session -Force }

    $exe = Join-Path $MainRepo 'WPF\bin\Release\net10.0-windows\LumeLite.exe'
    $demo = Join-Path $WikiRoot 'assets\demo'
    $argLine = (Get-ChildItem $demo -Filter 'sample-*' | ForEach-Object { '"' + $_.FullName + '"' }) -join ' '
    Start-Process -FilePath $exe -ArgumentList $argLine | Out-Null
    Wait-Until { (Get-AppProcess 'LumeLite') -ne $null } 20 'LumeLite window'
    Start-Sleep -Seconds 1
    $proc = Get-AppProcess 'LumeLite'
    Move-AppWindow $proc 0 0
    Set-Foreground $proc
    Wait-Until {
        $root = Get-Root
        $names = @(Get-Descendants $root | Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Text' } | ForEach-Object { $_.Current.Name })
        ($names -contains 'sample-app-universal.log') -and ($names -contains 'sample-ccmexec-cmtrace.log') -and ($names -contains 'sample-service-jsonlines.json')
    } 30 'all demo sources'
    Start-Sleep -Seconds 2

    # Widen the sources panel so full file names stay readable.
    $root = Get-Root
    $srcSplitter = Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Thumb' -and
        $_.Current.BoundingRectangle.Width -lt 10 -and $_.Current.BoundingRectangle.Height -gt 500 -and
        $_.Current.BoundingRectangle.X -lt 450
    } | Select-Object -First 1
    if ($srcSplitter) {
        $r = Get-UiRect $srcSplitter
        Drag-Pointer $r.CX $r.CY 447 $r.CY
        Start-Sleep -Milliseconds 500
    }

    # Make the detail pane tall enough for all parsed fields.
    $root = Get-Root
    $detailSplitter = Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Thumb' -and
        $_.Current.BoundingRectangle.Width -gt 1000 -and $_.Current.BoundingRectangle.Height -le 8 -and
        $_.Current.BoundingRectangle.Y -lt 1150
    } | Select-Object -First 1
    if ($detailSplitter) {
        $r = Get-UiRect $detailSplitter
        Drag-Pointer $r.CX $r.CY $r.CX 760
        Start-Sleep -Milliseconds 700
    }

    # Clean overview (dark theme).
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-overview-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-workspace-dark.png') -MaxWidth 1720

    # Light theme toggle.
    Click-ButtonLike '*Dark*'
    Start-Sleep -Milliseconds 900
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-overview-light-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-workspace-light.png') -MaxWidth 1720
    Click-ButtonLike '*Light*'
    Start-Sleep -Milliseconds 900

    # Filter + search.
    $boxes = Get-EditBoxes
    Set-UiText $boxes[0] 'timeout'
    Start-Sleep -Milliseconds 1200
    Click-ButtonLike '*Find*'
    Start-Sleep -Milliseconds 500
    $boxes = Get-EditBoxes
    if ($boxes.Count -lt 2) { throw 'Find bar did not open.' }
    Set-UiText $boxes[1] 'timeout'
    Start-Sleep -Milliseconds 1200
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-filter-search.png') -MaxWidth 1720

    # Clear search and filter.
    Click-ButtonLike 'Close the find bar'
    Start-Sleep -Milliseconds 400
    Click-ButtonLike 'Clear the filter'
    Start-Sleep -Milliseconds 1000

    # Detail view of an error row.
    $root = Get-Root
    $errText = Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Text' -and $_.Current.Name -eq 'Scheduled job failed: timeout after 74s'
    } | Select-Object -First 1
    if (-not $errText) { throw 'Error row text not found.' }
    $er = Get-UiRect $errText
    Click-At ($er.X + 120) ($er.CY)
    Start-Sleep -Milliseconds 1200
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-detail.png') -MaxWidth 1720

    $root = Get-Root
    $neighborTab = Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.TabItem' -and $_.Current.Name -like 'Neighbors*'
    } | Select-Object -First 1
    if (-not $neighborTab) { throw 'Neighbors tab not found.' }
    Click-Element $neighborTab
    Start-Sleep -Milliseconds 1200
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-detail-neighbors.png') -MaxWidth 1720

    # Clear selection before timeline and panel screenshots.
    Click-ButtonLike 'Clear selection'
    Start-Sleep -Milliseconds 700

    # Timeline: select a time span by dragging across the chart.
    Drag-Pointer 470 1185 760 1185
    Start-Sleep -Milliseconds 1400
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-timeline-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-timeline.png') -MaxWidth 1720
    $clearAll = Find-ButtonLike 'Clear all'
    if ($clearAll) {
        Click-Element $clearAll
        Start-Sleep -Milliseconds 900
    }

    # Statistics tab (top and lower section).
    Click-RightTab 'Statistics'
    Start-Sleep -Milliseconds 1200
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-statistics-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-statistics.png') -MaxWidth 1720
    Scroll-At 2300 700 -8
    Start-Sleep -Milliseconds 500
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-statistics-scrolled-full.png') -MaxWidth 0

    # Analysis tab.
    Click-RightTab 'Analysis'
    Start-Sleep -Milliseconds 1200
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-analysis-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-analysis.png') -MaxWidth 1720
    Scroll-At 2300 700 -10
    Start-Sleep -Milliseconds 600
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-analysis-scrolled-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-analysis-android.png') -MaxWidth 1720

    # Highlight rules tab.
    Click-RightTab 'Rules'
    Start-Sleep -Milliseconds 900
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-rules-full.png') -MaxWidth 0
    Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-highlight-rules.png') -MaxWidth 1720

    # Back to Analysis, scroll to top.
    Click-RightTab 'Analysis'
    Start-Sleep -Milliseconds 800
    Scroll-At 2300 700 25
    Start-Sleep -Milliseconds 500


    # Live recorder (may be unavailable on restricted accounts; capture regardless).
    $root = Get-Root
    $record = Get-Descendants $root | Where-Object {
        $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Button' -and
        $_.Current.BoundingRectangle.Y -ge 80 -and $_.Current.BoundingRectangle.Y -le 110 -and
        $_.Current.BoundingRectangle.X -ge 1070 -and $_.Current.BoundingRectangle.X -le 1210
    } | Select-Object -First 1
    if ($record) {
        $rr = Get-UiRect $record
        Click-At $rr.CX $rr.CY
        Start-Sleep -Seconds 4
        Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $raw 'wpf-recorder-full.png') -MaxWidth 0
        Capture-AppWindow -ProcessName LumeLite -OutputPath (Join-Path $shots 'wpf-recorder.png') -MaxWidth 1720
        $stop = Get-Descendants (Get-Root) | Where-Object {
            $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Button' -and $_.Current.BoundingRectangle.Y -ge 80 -and $_.Current.BoundingRectangle.Y -le 110 -and $_.Current.BoundingRectangle.X -ge 1070 -and $_.Current.BoundingRectangle.X -le 1210
        } | Select-Object -First 1
        if ($stop) { $sr = Get-UiRect $stop; Click-At $sr.CX $sr.CY; Start-Sleep -Milliseconds 600 }
    }

    Write-Output 'WPF capture sequence completed.'
}
finally {
    if ($proc -and -not $proc.HasExited) {
        $proc.CloseMainWindow() | Out-Null
        if (-not $proc.WaitForExit(4000)) { $proc.Kill() }
    }
    Start-Sleep -Milliseconds 600
    if (Test-Path $sessionBackup) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $session) | Out-Null
        Copy-Item $sessionBackup $session -Force
    }
}
