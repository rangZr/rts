param(
    [string]$SourceDir = "$(Join-Path $PSScriptRoot '..\art\elf')",
    [string]$OutDir = "$(Join-Path $PSScriptRoot '..\art\elf')"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$units = @('swordsman','ranger','mage','rogue','guardian','druid','treant','stag','priest')
$rows = @('run','attack','death')
$counts = @{ run = 4; attack = 4; death = 4 }

foreach ($unit in $units) {
    $atlas = [System.Drawing.Bitmap]::new(768, 576, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($atlas)
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    try {
        for ($row = 0; $row -lt $rows.Count; $row++) {
            $action = $rows[$row]
            $path = Join-Path $SourceDir ("{0}_{1}.png" -f $unit, $action)
            if (-not (Test-Path -LiteralPath $path)) { throw "Missing strip: $path" }
            $strip = [System.Drawing.Bitmap]::new($path)
            try {
                for ($frame = 0; $frame -lt $counts[$action]; $frame++) {
                    $src = [System.Drawing.Rectangle]::new($frame * 192, 0, 192, 192)
                    $dst = [System.Drawing.Rectangle]::new($frame * 192, $row * 192, 192, 192)
                    $g.DrawImage($strip, $dst, $src.X, $src.Y, $src.Width, $src.Height, [System.Drawing.GraphicsUnit]::Pixel)
                }
            } finally { $strip.Dispose() }
        }
        $atlas.Save((Join-Path $OutDir ("{0}_atlas.png" -f $unit)), [System.Drawing.Imaging.ImageFormat]::Png)
    } finally { $g.Dispose(); $atlas.Dispose() }
}
Write-Host "Built $($units.Count) 4x3 elf atlases in $OutDir"
