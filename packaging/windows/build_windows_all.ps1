<#
.SYNOPSIS
    One-command Windows release pipeline for Tower to Galaxy (Godot 4.8).
    Exports TowerToGalaxy.exe (x86_64, embedded PCK, no console) and builds:
      1. Portable ZIP  (builds\TowerToGalaxy_v<ver>_Portable_win64.zip with portable.txt)
      2. Inno Setup    (builds\TowerToGalaxy_v<ver>_Setup.exe, if ISCC.exe is installed)
      3. MS Store MSIX (builds\TowerToGalaxy_v<ver>_x64.msix, if makeappx.exe is installed)

    All caches, staging folders, and temp files are redirected strictly onto D:\Game Development\.cache\.
#>
[CmdletBinding()]
param(
    [string]$Version = "1.0.0",
    [switch]$SkipExport,
    [switch]$SkipIcons,
    [string]$MsixConfigPath = ""
)

$ErrorActionPreference = "Stop"

# Strict D: cache & temp redirects
$env:NPM_CONFIG_CACHE   = "D:\Game Development\.cache\npm"
$env:npm_config_cache   = "D:\Game Development\.cache\npm"
$env:GRADLE_USER_HOME   = "D:\Game Development\.cache\gradle"
$env:CARGO_HOME         = "D:\Game Development\.cache\cargo"
$env:TEMP               = "D:\Game Development\.cache\tmp"
$env:TMP                = "D:\Game Development\.cache\tmp"
$env:GODOT_SKILLS_CACHE = "D:\Game Development\.cache\godot-skills"
$env:GODOT_EXE          = "D:\Program Files\Godot\Godot_v4.8-stable_win64_console.exe"

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$BuildsDir   = Join-Path $ProjectRoot "builds"
$WinOutDir   = Join-Path $BuildsDir "windows"
$ExePath     = Join-Path $WinOutDir "TowerToGalaxy.exe"
$StageRoot   = "D:\Game Development\.cache\tmp\ttg_win_stage"

New-Item -ItemType Directory -Force -Path $BuildsDir, $WinOutDir, $env:TEMP | Out-Null

Write-Host "=== Tower to Galaxy v$Version — Windows Packaging Pipeline ===" -ForegroundColor Cyan

# 1. Ensure watermark-free Windows .ico & MS Store tile PNGs exist
$IcoPath = Join-Path $ProjectRoot "assets\icons\tower_to_galaxy.ico"
if (-not $SkipIcons -and (-not (Test-Path $IcoPath) -or -not (Test-Path (Join-Path $PSScriptRoot "icons\StoreLogo.png")))) {
    Write-Host "[1/4] Generating watermark-free Windows .ico & MS Store tiles..."
    & python (Join-Path $PSScriptRoot "generate_windows_icons.py")
    if ($LASTEXITCODE -ne 0) { throw "Icon generation failed." }
} else {
    Write-Host "[1/4] Icons already present: $IcoPath"
}

# 2. Export Windows x86_64 Release Executable from Godot 4.8
if (-not $SkipExport) {
    Write-Host "[2/4] Exporting Windows Desktop release via Godot 4.8..."
    if (Test-Path $ExePath) { Remove-Item -LiteralPath $ExePath -Force }
    $exportOut = & $env:GODOT_EXE --headless --path $ProjectRoot --export-release "Windows Desktop" $ExePath 2>&1
    $exportCode = $LASTEXITCODE
    $exportOut | ForEach-Object { Write-Host $_ }
    $errorLines = $exportOut | Where-Object { $_ -match "ERROR:|SCRIPT ERROR" }
    if ($exportCode -ne 0 -or $errorLines.Count -gt 0 -or -not (Test-Path $ExePath)) {
        throw "Godot Windows export failed (exit=$exportCode, errors=$($errorLines.Count))."
    }
    Write-Host ("Exported: {0} ({1:N2} MB)" -f $ExePath, ((Get-Item $ExePath).Length / 1MB)) -ForegroundColor Green
} else {
    if (-not (Test-Path $ExePath)) { throw "SkipExport set, but $ExePath does not exist." }
    Write-Host "[2/4] Reusing existing export: $ExePath"
}

# 3. Build Portable ZIP (with portable.txt marker -> saves to <exe_dir>\save\)
Write-Host "[3/4] Packaging Portable ZIP..."
$PortableStage = Join-Path $StageRoot "portable\TowerToGalaxy_Portable"
$PortableZip   = Join-Path $BuildsDir "TowerToGalaxy_v${Version}_Portable_win64.zip"
if (Test-Path $PortableStage) { Remove-Item -LiteralPath $PortableStage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $PortableStage | Out-Null
Copy-Item -LiteralPath $ExePath -Destination (Join-Path $PortableStage "TowerToGalaxy.exe")
Set-Content -LiteralPath (Join-Path $PortableStage "portable.txt") -Encoding UTF8 -Value @(
    "Tower to Galaxy — Portable Mode Marker",
    "Keep this file next to TowerToGalaxy.exe to store progress inside .\save\.",
    "Delete this file to store progress in your Windows AppData folder instead."
)
Set-Content -LiteralPath (Join-Path $PortableStage "README_PORTABLE.txt") -Encoding UTF8 -Value @(
    "Tower to Galaxy v$Version (Windows x64 Portable)",
    "Created by Jinsu J",
    "",
    "Controls:",
    "  Space / Enter / Left-Click : Drop block",
    "  Q / E                      : Slow-Mo / Golden Brace power-ups",
    "  R                          : Quick Restart",
    "  Esc                        : Pause / Back",
    "  F11 / Alt+Enter            : Toggle Borderless Fullscreen",
    "",
    "Portable Saves:",
    "  Because portable.txt is present, your save file is stored in .\save\tower_to_galaxy_save.json."
)
if (Test-Path $PortableZip) { Remove-Item -LiteralPath $PortableZip -Force }
Compress-Archive -Path (Join-Path $PortableStage "*") -DestinationPath $PortableZip -CompressionLevel Optimal
Write-Host ("Built Portable ZIP: {0} ({1:N2} MB)" -f $PortableZip, ((Get-Item $PortableZip).Length / 1MB)) -ForegroundColor Green

# 4. Build Inno Setup Installer (if ISCC.exe is installed)
Write-Host "[4/4] Packaging Inno Setup Installer & MS Store MSIX..."
$IsccPath = $null
$isccCmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
if ($isccCmd) { $IsccPath = $isccCmd.Source }
if (-not $IsccPath) {
    foreach ($candidate in @(
        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
        "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
        "C:\Program Files\Inno Setup 6\ISCC.exe"
    )) {
        if (Test-Path $candidate) { $IsccPath = $candidate; break }
    }
}

$InstallerPath = Join-Path $BuildsDir "TowerToGalaxy_v${Version}_Setup.exe"
if ($IsccPath) {
    $IssScript = Join-Path $PSScriptRoot "installer\installer.iss"
    & $IsccPath "/DAppVersion=$Version" "/DSourceDir=$WinOutDir" "/DOutputDirPath=$BuildsDir" "/DIconFile=$IcoPath" $IssScript
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $InstallerPath)) {
        throw "Inno Setup compiler failed (exit=$LASTEXITCODE)."
    }
    Write-Host ("Built Installer: {0} ({1:N2} MB)" -f $InstallerPath, ((Get-Item $InstallerPath).Length / 1MB)) -ForegroundColor Green
} else {
    Write-Warning "ISCC.exe not found — skipped Inno Setup installer."
}

# 5. Stage & Build MS Store MSIX (auto-detect makeappx.exe)
$MsixDir = Join-Path $PSScriptRoot "msix"
if ([string]::IsNullOrWhiteSpace($MsixConfigPath)) {
    $localCfg = Join-Path $MsixDir "msix.config.local.json"
    $MsixConfigPath = if (Test-Path $localCfg) { $localCfg } else { Join-Path $MsixDir "msix.config.example.json" }
}
$cfg = Get-Content -LiteralPath $MsixConfigPath -Raw | ConvertFrom-Json
$ManifestTemplate = Get-Content -LiteralPath (Join-Path $MsixDir "AppxManifest.template.xml") -Raw
$MsixVersion = if ($cfg.version) { [string]$cfg.version } else { "$Version.0" }
$RenderedManifest = $ManifestTemplate `
    -replace "\{\{IDENTITY_NAME\}\}", [string]$cfg.identity_name `
    -replace "\{\{PUBLISHER\}\}", [string]$cfg.publisher `
    -replace "\{\{PUBLISHER_DISPLAY_NAME\}\}", [string]$cfg.publisher_display_name `
    -replace "\{\{DISPLAY_NAME\}\}", [string]$cfg.display_name `
    -replace "\{\{DESCRIPTION\}\}", [string]$cfg.description `
    -replace "\{\{VERSION\}\}", $MsixVersion

$MsixStage = Join-Path $StageRoot "msix_layout"
if (Test-Path $MsixStage) { Remove-Item -LiteralPath $MsixStage -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $MsixStage "Assets") | Out-Null
Copy-Item -LiteralPath $ExePath -Destination (Join-Path $MsixStage "TowerToGalaxy.exe")
Set-Content -LiteralPath (Join-Path $MsixStage "AppxManifest.xml") -Encoding UTF8 -Value $RenderedManifest
Get-ChildItem (Join-Path $PSScriptRoot "icons") -Filter "*.png" | Where-Object { $_.Name -ne "master_healed_preview_512.png" } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $MsixStage "Assets\$($_.Name)")
}

$MakeAppxPath = $null
$maCmd = Get-Command makeappx.exe -ErrorAction SilentlyContinue
if ($maCmd) { $MakeAppxPath = $maCmd.Source }
if (-not $MakeAppxPath -and (Test-Path "C:\Program Files (x86)\Windows Kits\10\bin")) {
    $found = Get-ChildItem "C:\Program Files (x86)\Windows Kits\10\bin" -Recurse -Filter "makeappx.exe" -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match "\\x64\\" } |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($found) { $MakeAppxPath = $found.FullName }
}

$MsixOut = Join-Path $BuildsDir "TowerToGalaxy_v${Version}_x64.msix"
if ($MakeAppxPath) {
    if (Test-Path $MsixOut) { Remove-Item -LiteralPath $MsixOut -Force }
    & $MakeAppxPath pack /d $MsixStage /p $MsixOut /o
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $MsixOut)) {
        throw "makeappx.exe failed (exit=$LASTEXITCODE)."
    }
    Write-Host ("Built MSIX: {0} ({1:N2} MB)" -f $MsixOut, ((Get-Item $MsixOut).Length / 1MB)) -ForegroundColor Green
} else {
    Write-Host "MSIX layout staged cleanly at: $MsixStage (using $(Split-Path -Leaf $MsixConfigPath))" -ForegroundColor Yellow
    Write-Host "makeappx.exe (Windows 10/11 SDK) not installed locally — install Windows SDK or run on GitHub Actions windows-latest to pack .msix." -ForegroundColor Yellow
}

Write-Host "=== Done! Artifacts in $BuildsDir ===" -ForegroundColor Cyan
