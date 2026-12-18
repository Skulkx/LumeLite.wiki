# Lightweight consistency checks for the wiki markdown pages.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$expected = @(
    'Home','Introduction-and-Quick-Start','Install-WPF','Install-TUI','Install-PowerShell','Install-Plugins',
    'Workspace-Tour','Open-and-Manage-Logs','Filter-and-Search','Timeline','Scrollbar-and-Indicators','Statistics',
    'Analysis-and-Analyzers','Details-and-Neighbors','Bookmarks-and-Highlights','Metrics-and-Performance-Data',
    'Live-Mode-and-Sessions','Export','Appearance-and-Layout','TUI-Guide','PowerShell-Guide','PowerShell-Cmdlet-Reference',
    'Plugin-System','Supported-Formats','Reference-Keyboard-Shortcuts','Troubleshooting','Security-and-Privacy','Glossary',
    'Developer-Overview','Build-a-Parser-Plugin','Build-a-Recording-Plugin','_Sidebar'
)
$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$referencedImages = New-Object System.Collections.Generic.HashSet[string] ([StringComparer]::OrdinalIgnoreCase)

foreach ($page in $expected) {
    $path = Join-Path $root "$page.md"
    if (-not (Test-Path $path)) { $errors.Add("Missing page: $page.md"); continue }
    $lines = Get-Content $path
    $text = $lines -join "`n"
    if (($lines | Where-Object { $_ -match '^```' }).Count % 2 -ne 0) { $errors.Add("Unbalanced code fence: $page.md") }

    # Remove fenced code blocks before scanning headings and links.
    $inFence = $false
    $prose = New-Object System.Text.StringBuilder
    $headings = New-Object System.Collections.Generic.List[string]
    foreach ($line in $lines) {
        if ($line -match '^```') { $inFence = -not $inFence; continue }
        if (-not $inFence) {
            [void]$prose.AppendLine($line)
            if ($line -match '^# ') { $headings.Add($line) }
        }
    }
    $clean = $prose.ToString()
    if ($page -ne '_Sidebar' -and $headings.Count -eq 0) { $errors.Add("No H1 heading: $page.md") }
    if ($page -ne '_Sidebar' -and $headings.Count -gt 1) { $warnings.Add("Multiple H1 headings: $page.md") }
    if ($clean -match '(?m)^---\s*$') { $warnings.Add("Horizontal rule found: $page.md") }
    $matches = [regex]::Matches($clean, '(!?)\[[^\]]*\]\(([^)]+)\)')
    foreach ($m in $matches) {
        $isImage = $m.Groups[1].Value -eq '!'
        $target = $m.Groups[2].Value.Trim()
        if ($target -match '^<(.+)>$') { $target = $Matches[1] }
        $target = ($target -split '\s+')[0]
        if ($target -match '^(https?:|mailto:|#)') { continue }
        $targetNoAnchor = ($target -split '#')[0]
        if (-not $targetNoAnchor) { continue }
        if ($isImage) {
            $imgPath = Join-Path $root ($targetNoAnchor -replace '/', '\')
            if (-not (Test-Path $imgPath)) { $errors.Add("Broken image in $page.md -> $targetNoAnchor") }
            else { [void]$referencedImages.Add(($targetNoAnchor -replace '\\', '/')) }
        } else {
            if ($targetNoAnchor -match '\.md$') {
                $linkPath = Join-Path $root ($targetNoAnchor -replace '/', '\')
                if (-not (Test-Path $linkPath)) { $errors.Add("Broken page link in $page.md -> $target") }
            } else {
                $linkPath = Join-Path $root (($targetNoAnchor -replace '/', '\') + '.md')
                if (-not (Test-Path $linkPath)) { $errors.Add("Broken page link in $page.md -> $target") }
            }
        }
    }
}

$allImages = Get-ChildItem (Join-Path $root 'assets\screenshots') -Recurse -Filter *.png | ForEach-Object {
    ($_.FullName.Substring($root.Length + 1) -replace '\\', '/')
}
foreach ($img in $allImages) {
    if (-not $referencedImages.Contains($img)) { $warnings.Add("Screenshot not referenced by any page: $img") }
}

Write-Output "Pages checked: $($expected.Count); images available: $($allImages.Count); images referenced: $($referencedImages.Count)"
if ($warnings.Count -gt 0) { Write-Output ''; Write-Output 'Warnings:'; $warnings | ForEach-Object { Write-Output "  - $_" } }
if ($errors.Count -gt 0) {
    Write-Output ''; Write-Output 'Errors:'; $errors | ForEach-Object { Write-Output "  - $_" }
    exit 1
}
Write-Output 'No broken links or missing pages found.'
