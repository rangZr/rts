# Export from a clean staging folder so editor plugins and raw reference packs stay private.
param([string]$Template = "", [switch]$Zip)
$ErrorActionPreference = "Stop"
$engine = if ($env:GODOT_BIN) { $env:GODOT_BIN } else { 'godot' }
$command = Get-Command $engine -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$command) { throw 'Godot CLI not found. Set GODOT_BIN.' }
$Godot = $command.Source
$source = Split-Path -Parent $PSScriptRoot
$stage = Join-Path ([System.IO.Path]::GetTempPath()) ("LastTideExport-" + [guid]::NewGuid().ToString("N"))
$dest = Join-Path $source "build\LastTide"
$utf8 = [System.Text.UTF8Encoding]::new($false)
New-Item -ItemType Directory -Path $stage, $dest -Force | Out-Null
try {
    foreach ($name in "game", "art", "credits") {
        Copy-Item -LiteralPath (Join-Path $source $name) -Destination $stage -Recurse -Force
    }
    $project = Get-Content -LiteralPath (Join-Path $source "project.godot") -Raw -Encoding UTF8
    $project = $project -replace '(?ms)^\[autoload\].*?(?=^\[)', '' -replace '(?ms)^\[editor_plugins\].*?(?=^\[)', ''
    [IO.File]::WriteAllText((Join-Path $stage "project.godot"), $project, $utf8)
    $preset = Get-Content -LiteralPath (Join-Path $source "export_presets.cfg") -Raw -Encoding UTF8
    if ($Template) {
        $resolved = (Resolve-Path -LiteralPath $Template).Path.Replace('\','/')
        $preset = $preset.Replace('custom_template/release=""', 'custom_template/release="' + $resolved + '"')
    }
    [IO.File]::WriteAllText((Join-Path $stage "export_presets.cfg"), $preset, $utf8)
    $exe = Join-Path $dest "LastTide.exe"
    $log = Join-Path $source "build\export.log"
    & $Godot --headless --path $stage --import *> $log
    if ($LASTEXITCODE -ne 0) { throw "Import failed. Check $log" }
    & $Godot --headless --path $stage --export-release "Windows Desktop" $exe *>> $log
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $exe) -or (Select-String -LiteralPath $log -Pattern 'ERROR:|SCRIPT ERROR')) {
        Get-Content -LiteralPath $log -Tail 15
        throw "Export failed. Check $log"
    }
    Copy-Item -LiteralPath (Join-Path $source "credits") -Destination $dest -Recurse -Force
    $guide = Join-Path $source "docs\last-tide\demo\PLAY.txt"
    if (Test-Path -LiteralPath $guide) { Copy-Item -LiteralPath $guide -Destination (Join-Path $dest "PLAY.txt") -Force }
    if ($Zip) {
        $archive = Join-Path $source "build\LastTide-Windows.zip"
        Compress-Archive -LiteralPath $dest -DestinationPath $archive -Force -CompressionLevel Optimal
        Get-FileHash -LiteralPath $archive -Algorithm SHA256
    }
    Get-Item -LiteralPath $exe | Select-Object FullName, Length
    Select-String -LiteralPath $log -Pattern 'WARNING:|ERROR:' | ForEach-Object { $_.Line } | Select-Object -First 12
} finally {
    $check = (Resolve-Path -LiteralPath $stage).Path
    $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    if (((Split-Path -Parent $check) -eq $tempRoot) -and ((Split-Path -Leaf $check) -match '^LastTideExport-[a-f0-9]{32}$')) {
        Remove-Item -LiteralPath $check -Recurse -Force
    }
}
