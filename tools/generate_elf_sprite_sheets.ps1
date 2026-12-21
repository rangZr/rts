param(
    [string]$Source = "$(Join-Path $PSScriptRoot '..\art\elf\source_elf_roster.png')",
    [string]$OutDir = "$(Join-Path $PSScriptRoot '..\art\elf')",
    [switch]$SkipSourceCopy
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# The roster image contains a few tiny semi-transparent marks between source
# portraits. Remove disconnected components before trimming each portrait so
# those marks do not become visible in every animation frame.
Add-Type -ReferencedAssemblies @([System.Drawing.Bitmap].Assembly.Location, [System.Drawing.Rectangle].Assembly.Location) -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class ElfSpriteFilter {
    public static void KeepLargeComponents(Bitmap image, int alphaThreshold, int minArea) {
        var rect = new Rectangle(0, 0, image.Width, image.Height);
        var data = image.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int stride = data.Stride;
        int bytes = Math.Abs(stride) * image.Height;
        var pixels = new byte[bytes];
        System.Runtime.InteropServices.Marshal.Copy(data.Scan0, pixels, 0, bytes);
        var seen = new bool[image.Width * image.Height];
        int[] dx = {-1, 0, 1, -1, 1, -1, 0, 1};
        int[] dy = {-1, -1, -1, 0, 0, 1, 1, 1};
        for (int y = 0; y < image.Height; y++) for (int x = 0; x < image.Width; x++) {
            int index = y * image.Width + x;
            if (seen[index] || pixels[y * stride + x * 4 + 3] <= alphaThreshold) continue;
            var component = new int[image.Width * image.Height]; int componentCount = 0;
            var queue = new int[image.Width * image.Height]; int head = 0, tail = 0;
            queue[tail++] = index; seen[index] = true;
            while (head < tail) {
                int p = queue[head++]; component[componentCount++] = p;
                int px = p % image.Width, py = p / image.Width;
                for (int n = 0; n < 8; n++) {
                    int nx = px + dx[n], ny = py + dy[n];
                    if (nx < 0 || ny < 0 || nx >= image.Width || ny >= image.Height) continue;
                    int ni = ny * image.Width + nx;
                    if (seen[ni] || pixels[ny * stride + nx * 4 + 3] <= alphaThreshold) continue;
                    seen[ni] = true; queue[tail++] = ni;
                }
            }
            if (componentCount < minArea) for (int c = 0; c < componentCount; c++) {
                int p = component[c]; pixels[(p / image.Width) * stride + (p % image.Width) * 4 + 3] = 0;
            }
        }
        System.Runtime.InteropServices.Marshal.Copy(pixels, 0, data.Scan0, bytes);
        image.UnlockBits(data);
    }
}
'@

if (-not (Test-Path -LiteralPath $Source)) {
    throw "Source image not found: $Source"
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$src = [System.Drawing.Bitmap]::new($Source)
$sourceCopy = Join-Path $OutDir 'source_elf_roster.png'
if (-not $SkipSourceCopy -and -not (Test-Path -LiteralPath $sourceCopy)) {
    Copy-Item -LiteralPath $Source -Destination $sourceCopy
}

function New-Canvas([int]$width, [int]$height) {
    $bmp = [System.Drawing.Bitmap]::new($width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    return @($bmp, $g)
}

function Get-TrimmedBounds([System.Drawing.Bitmap]$image, [System.Drawing.Rectangle]$region) {
    $minX = $region.Right; $minY = $region.Bottom
    $maxX = $region.Left; $maxY = $region.Top
    for ($y = $region.Top; $y -lt $region.Bottom; $y++) {
        for ($x = $region.Left; $x -lt $region.Right; $x++) {
            $a = $image.GetPixel($x, $y).A
            if ($a -gt 12) {
                if ($x -lt $minX) { $minX = $x }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    if ($maxX -lt $minX) { return $region }
    return [System.Drawing.Rectangle]::new($minX, $minY, $maxX - $minX + 1, $maxY - $minY + 1)
}

function Draw-Character(
    [System.Drawing.Graphics]$g,
    [System.Drawing.Bitmap]$image,
    [System.Drawing.Rectangle]$bounds,
    [int]$frame,
    [ValidateSet('run','attack','death')][string]$action,
    [string]$unit
) {
    $maxDim = 166.0
    $scale = 1.0
    $angle = 0.0
    $bob = 0.0
    $shiftX = 0.0
    $opacity = 1.0
    if ($action -eq 'run') {
        $bob = @(-2, 1, 3, 1, -2, -3)[$frame]
        $shiftX = @(-2, 1, 2, -1, -2, 0)[$frame]
        $scale = @(0.96, 1.0, 0.98, 0.96, 1.0, 0.98)[$frame]
    } elseif ($action -eq 'attack') {
        $bob = @(0, -1, 2, 0)[$frame]
        $shiftX = @(-1, 2, 5, 1)[$frame]
        $scale = @(0.98, 1.0, 1.04, 0.98)[$frame]
        $angle = @(-2, 4, 8, 2)[$frame]
    } else {
        $bob = @(0, 2, 8, 14)[$frame]
        $shiftX = @(0, -2, -4, -8)[$frame]
        $scale = @(1.0, 0.98, 0.86, 0.60)[$frame]
        $angle = @(0, -6, -18, -38)[$frame]
        $opacity = @(1.0, 0.86, 0.55, 0.18)[$frame]
    }
    $w = [double]$bounds.Width
    $h = [double]$bounds.Height
    $fit = $maxDim / [Math]::Max($w, $h) * $scale
    $dw = [Math]::Max(1, [int][Math]::Round($w * $fit))
    $dh = [Math]::Max(1, [int][Math]::Round($h * $fit))
    $x = [int][Math]::Round((192 - $dw) / 2 + $shiftX)
    $y = [int][Math]::Round(180 - $dh + $bob)

    $attrs = $null
    if ($opacity -lt 0.999) {
        $attrs = [System.Drawing.Imaging.ImageAttributes]::new()
        $matrix = [System.Drawing.Imaging.ColorMatrix]::new()
        $matrix.Matrix33 = [single]$opacity
        $attrs.SetColorMatrix($matrix)
    }
    $state = $g.Save()
    $g.TranslateTransform(96, 180)
    $g.RotateTransform([single]$angle)
    $g.TranslateTransform(-96, -180)
    $dest = [System.Drawing.Rectangle]::new($x, $y, $dw, $dh)
    if ($null -eq $attrs) {
        $g.DrawImage($image, $dest, $bounds.X, $bounds.Y, $bounds.Width, $bounds.Height, [System.Drawing.GraphicsUnit]::Pixel)
    } else {
        $g.DrawImage($image, $dest, $bounds.X, $bounds.Y, $bounds.Width, $bounds.Height, [System.Drawing.GraphicsUnit]::Pixel, $attrs)
        $attrs.Dispose()
    }
    $g.Restore($state)

    if ($action -eq 'attack' -and $frame -ge 1) {
        $outline = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(130, 3, 55, 66), 9)
        $glow = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(165, 53, 203, 203), 6)
        $core = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(235, 168, 255, 245), 2)
        $arc = [System.Drawing.RectangleF]::new(82, 20, 104, 140)
        $start = [single](-45 + $frame * 16)
        $sweep = [single](85 + $frame * 15)
        $g.DrawArc($outline, $arc, $start, $sweep)
        $g.DrawArc($glow, $arc, $start, $sweep)
        $g.DrawArc($core, $arc, $start + 3, $sweep - 6)
        $outline.Dispose(); $glow.Dispose(); $core.Dispose()
        if ($frame -eq 2 -and $unit -match 'archer|ranger') {
            $arrow = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(225, 194, 255, 244), 3)
            $g.DrawLine($arrow, 76, 92, 183, 61)
            $g.DrawLine($arrow, 183, 61, 171, 57)
            $g.DrawLine($arrow, 183, 61, 175, 72)
            $arrow.Dispose()
        }
    }
    if ($action -eq 'death') {
        $dust = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(80, 95, 202, 171))
        $g.FillEllipse($dust, 20, 165, 150, 14)
        $dust.Dispose()
    }
}

function Clear-FrameEdges([System.Drawing.Graphics]$g, [bool]$wideMask) {
    # Source portraits sit well inside the 192 px cell. The source roster has
    # a few disconnected row-edge marks; mask those edges after rendering.
    $mode = $g.CompositingMode
    $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $top = if ($wideMask) { 22 } else { 18 }
    $bottom = if ($wideMask) { 162 } else { 174 }
    $g.FillRectangle([System.Drawing.Brushes]::Transparent, 0, 0, 192, $top)
    $g.FillRectangle([System.Drawing.Brushes]::Transparent, 0, $bottom, 192, (192 - $bottom))
    $g.CompositingMode = $mode
}

# Broad source regions; alpha trimming removes the empty margins and keeps the feet aligned.
$units = [ordered]@{
    swordsman = [System.Drawing.Rectangle]::new(180, 0, 620, 510)
    ranger    = [System.Drawing.Rectangle]::new(900, 0, 620, 510)
    mage      = [System.Drawing.Rectangle]::new(1600, 0, 620, 510)
    rogue     = [System.Drawing.Rectangle]::new(2320, 0, 700, 510)
    guardian  = [System.Drawing.Rectangle]::new(120, 470, 680, 590)
    druid     = [System.Drawing.Rectangle]::new(900, 470, 650, 590)
    treant    = [System.Drawing.Rectangle]::new(1570, 470, 700, 590)
    stag      = [System.Drawing.Rectangle]::new(2300, 470, 700, 590)
    priest    = [System.Drawing.Rectangle]::new(1580, 1480, 700, 568)
}

$manifest = [ordered]@{
    source = (Resolve-Path -LiteralPath $Source).Path
    frame_size = '192x192'
    fps = 10
    actions = [ordered]@{ run = 6; attack = 4; death = 4 }
    units = @($units.Keys)
}

foreach ($unit in $units.Keys) {
    $region = $units[$unit]
    $local = $src.Clone($region, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    [ElfSpriteFilter]::KeepLargeComponents($local, 12, 2000)
    $trim = Get-TrimmedBounds $local ([System.Drawing.Rectangle]::new(0, 0, $local.Width, $local.Height))
    foreach ($action in @('run','attack','death')) {
        $count = if ($action -eq 'run') { 6 } elseif ($action -eq 'attack') { 4 } else { 4 }
        $sheetCanvas = New-Canvas (192 * $count) 192
        $sheet = $sheetCanvas[0]; $g = $sheetCanvas[1]
        try {
            for ($frame = 0; $frame -lt $count; $frame++) {
                $frameCanvas = New-Canvas 192 192
                $fg = $frameCanvas[1]
                try {
                    Draw-Character $fg $local $trim $frame $action $unit
                    Clear-FrameEdges $fg ($unit -in @('druid'))
                    $g.DrawImage($frameCanvas[0], 192 * $frame, 0, 192, 192)
                } finally {
                    $fg.Dispose(); $frameCanvas[0].Dispose()
                }
            }
            $path = Join-Path $OutDir ("{0}_{1}.png" -f $unit, $action)
            $sheet.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
        } finally {
            $g.Dispose(); $sheet.Dispose()
        }
    }
    $local.Dispose()
}
$src.Dispose()
$manifest | ConvertTo-Json -Depth 5 | Set-Content -Encoding UTF8 (Join-Path $OutDir 'manifest.json')
Write-Host "Generated $($units.Count) units in $OutDir"
