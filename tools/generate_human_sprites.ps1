# Build the human animation bundle from the checked-in Tiny Swords art.
#
# The project already has polished movement and attack atlases.  This script
# keeps those pixels intact, normalises their names, and derives a short death
# atlas by rotating the matching idle frames around the unit's foot anchor.
# System.Drawing is used with nearest-neighbour sampling so the result stays
# pixel crisp and transparent.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$human = Join-Path $root "art\human"
New-Item -ItemType Directory -Force $human | Out-Null

function Open-Bitmap([string]$path) {
    return [System.Drawing.Bitmap]::FromFile((Resolve-Path $path))
}

function Save-Png([System.Drawing.Bitmap]$bitmap, [string]$path) {
    if (Test-Path $path) { Remove-Item -LiteralPath $path -Force }
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
}

function Copy-Atlas([string]$source, [string]$destination) {
    Copy-Item -LiteralPath $source -Destination $destination -Force
}

function Join-Atlases([string[]]$paths, [int]$cellW, [int]$cellH) {
    $images = @()
    [int]$columns = 0
    try {
        foreach ($path in $paths) {
            $img = Open-Bitmap $path
            $images += $img
            $columns += [int]($img.Width / $cellW)
        }
        $out = [System.Drawing.Bitmap]::new([int]($columns * $cellW), [int]$cellH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($out)
        try {
            $g.Clear([System.Drawing.Color]::Transparent)
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
            $x = 0
            foreach ($img in $images) {
                $w = [int]($img.Width / $cellW)
                $g.DrawImage($img, [System.Drawing.Rectangle]::new([int]$x, 0, [int]$img.Width, [int]$cellH), 0, 0, $img.Width, $cellH, [System.Drawing.GraphicsUnit]::Pixel)
                $x += $img.Width
            }
        } finally {
            $g.Dispose()
        }
        return $out
    } finally {
        foreach ($img in $images) { $img.Dispose() }
    }
}

function New-DeathFrame([System.Drawing.Bitmap]$source, [int]$w, [int]$h, [float]$angle, [float]$dx, [float]$dy, [float]$alpha, [float]$tone, [float]$pivotY) {
    $frame = [System.Drawing.Bitmap]::new([int]$w, [int]$h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($frame)
    $attrs = [System.Drawing.Imaging.ImageAttributes]::new()
    $brush = $null
    try {
        $g.Clear([System.Drawing.Color]::Transparent)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
        $cm = [System.Drawing.Imaging.ColorMatrix]::new()
        $cm.Matrix00 = $tone
        $cm.Matrix11 = $tone
        $cm.Matrix22 = $tone
        $cm.Matrix33 = $alpha
        $attrs.SetColorMatrix($cm)

        # Keep the feet on the same ground line while the body tips forward.
        $g.TranslateTransform(($w * 0.5) + $dx, ($h * $pivotY) + $dy)
        $g.RotateTransform($angle)
        $g.TranslateTransform(-($w * 0.5), -($h * $pivotY))
        $g.DrawImage($source, [System.Drawing.Rectangle]::new(0, 0, [int]$w, [int]$h), 0, 0, $w, $h, [System.Drawing.GraphicsUnit]::Pixel, $attrs)
        $g.ResetTransform()

        # A few crisp pixels extend the ground shadow as the unit falls.
        if ([Math]::Abs($angle) -ge 45) {
            $brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb([int](65 * $alpha / 255.0), 7, 19, 39))
            $shadowY = [int]($h * 0.78)
            $g.FillEllipse($brush, [System.Drawing.Rectangle]::new([int]($w * 0.18), $shadowY, [int]($w * 0.64), [int]($h * 0.11)))
        }
    } finally {
        if ($brush -ne $null) { $brush.Dispose() }
        $attrs.Dispose()
        $g.Dispose()
    }
    return $frame
}

function New-DeathAtlas([string]$idlePath, [string]$outputPath, [int]$cellW, [int]$cellH, [float]$pivotY) {
    $idle = Open-Bitmap $idlePath
    $frames = @()
    try {
        $available = [int]($idle.Width / $cellW)
        $angles = @(0, 7, 18, 34, 52, 70, 84, 90)
        $offsetsX = @(0, 1, 2, 3, 4, 5, 5, 5)
        $offsetsY = @(0, 0, 1, 2, 3, 5, 6, 7)
        $alphas = @(255, 255, 252, 240, 222, 202, 180, 165)
        $tones = @(1.0, 1.0, 0.99, 0.97, 0.93, 0.88, 0.78, 0.68)
        for ($i = 0; $i -lt $angles.Count; $i++) {
            $sourceIndex = [Math]::Min($i, $available - 1)
            $source = [System.Drawing.Bitmap]::new([int]$cellW, [int]$cellH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $sg = [System.Drawing.Graphics]::FromImage($source)
            try {
                $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                $sg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
                $sg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                $sg.DrawImage($idle, [System.Drawing.Rectangle]::new(0, 0, [int]$cellW, [int]$cellH), $sourceIndex * $cellW, 0, $cellW, $cellH, [System.Drawing.GraphicsUnit]::Pixel)
            } finally {
                $sg.Dispose()
            }
            $frames += New-DeathFrame $source $cellW $cellH $angles[$i] $offsetsX[$i] $offsetsY[$i] $alphas[$i] $tones[$i] $pivotY
            $source.Dispose()
        }

        $atlas = [System.Drawing.Bitmap]::new([int]($cellW * $frames.Count), [int]$cellH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($atlas)
        try {
            $g.Clear([System.Drawing.Color]::Transparent)
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
            for ($i = 0; $i -lt $frames.Count; $i++) {
                $g.DrawImage($frames[$i], [System.Drawing.Rectangle]::new([int]($i * $cellW), 0, [int]$cellW, [int]$cellH))
            }
        } finally {
            $g.Dispose()
        }
        Save-Png $atlas $outputPath
        $atlas.Dispose()
    } finally {
        foreach ($frame in $frames) { $frame.Dispose() }
        $idle.Dispose()
    }
}

$definitions = @(
    @{ Name = "warrior"; Cell = 192; Idle = "warrior_idle.png"; Move = "warrior_run.png"; Attack = @("warrior_attack1.png", "warrior_attack2.png"); Pivot = 0.72 },
    @{ Name = "archer";  Cell = 192; Idle = "archer_idle.png";  Move = "archer_run.png";  Attack = @("archer_shoot.png"); Pivot = 0.72 },
    @{ Name = "lancer";  Cell = 320; Idle = "lancer_idle.png";  Move = "lancer_run.png";  Attack = @("lancer_right_attack.png"); Pivot = 0.66 },
    @{ Name = "monk";    Cell = 192; Idle = "monk_idle.png";    Move = "monk_run.png";    Attack = @("monk_heal.png"); Pivot = 0.72 },
    @{ Name = "pawn";    Cell = 192; Idle = "pawn_idle.png";    Move = "pawn_run.png";    Attack = @("pawn_interact_hammer.png"); Pivot = 0.72 }
)

# A named human bundle keeps the intended animation contract discoverable.
$readme = @'
# Human unit animation bundle

These atlases keep the project's Tiny Swords pixel language and transparent
background. Each file is a single horizontal strip; the frame size is 192x192
for warrior, archer, monk, and pawn, and 320x320 for lancer.

`human_roster_regenerated.png` is the regenerated 4x4 overview sheet for the
human units and buildings. It is a reference sheet rather than a runtime atlas.

- `*_move.png`: the existing run animation, copied without resampling.
- `*_attack.png`: the existing attack animation (warrior combines attack1 and
  attack2 into one strip).
- `*_death.png`: eight derived frames: standing, recoil, stumble, kneel,
  fall, side fall, ground impact, and a dim final pose. The foot anchor remains
  stable so it can be played at 10 fps in the world renderer.

The four `art/0` through `art/3` folders also receive matching `*_death.png`
atlases so every team colour can play the same death action. The original
Tiny Swords source atlases remain unchanged.
'@
Set-Content -LiteralPath (Join-Path $human "README.md") -Value $readme -Encoding UTF8

$manifest = [ordered]@{
    frame_size = [ordered]@{ warrior = "192x192"; archer = "192x192"; monk = "192x192"; pawn = "192x192"; lancer = "320x320" }
    fps = 10
    units = @("warrior", "archer", "lancer", "monk", "pawn")
    actions = [ordered]@{ move = "existing run atlas"; attack = "existing attack atlas"; death = 8 }
    frame_counts = [ordered]@{
        warrior = [ordered]@{ move = 6; attack = 8; death = 8 }
        archer = [ordered]@{ move = 4; attack = 8; death = 8 }
        lancer = [ordered]@{ move = 6; attack = 3; death = 8 }
        monk = [ordered]@{ move = 4; attack = 11; death = 8 }
        pawn = [ordered]@{ move = 6; attack = 3; death = 8 }
    }
    source = "art/0..art/3 Tiny Swords team-colour atlases"
}
($manifest | ConvertTo-Json -Depth 4) | Set-Content -LiteralPath (Join-Path $human "manifest.json") -Encoding UTF8

# Build the blue human bundle and all four race-colour death strips.
foreach ($d in $definitions) {
    $race0 = Join-Path $root "art\0"
    Copy-Atlas (Join-Path $race0 ($d.Move)) (Join-Path $human ($d.Name + "_move.png"))
    $attackPaths = @($d.Attack | ForEach-Object { Join-Path $race0 $_ })
    $attack = Join-Atlases $attackPaths $d.Cell $d.Cell
    try { Save-Png $attack (Join-Path $human ($d.Name + "_attack.png")) } finally { $attack.Dispose() }
    New-DeathAtlas (Join-Path $race0 $d.Idle) (Join-Path $human ($d.Name + "_death.png")) $d.Cell $d.Cell $d.Pivot

    foreach ($race in 0..3) {
        $raceDir = Join-Path $root ("art\" + $race)
        Copy-Atlas (Join-Path $raceDir $d.Move) (Join-Path $raceDir ($d.Name + "_move.png"))
        $raceAttackPaths = @($d.Attack | ForEach-Object { Join-Path $raceDir $_ })
        $raceAttack = Join-Atlases $raceAttackPaths $d.Cell $d.Cell
        try { Save-Png $raceAttack (Join-Path $raceDir ($d.Name + "_attack.png")) } finally { $raceAttack.Dispose() }
        New-DeathAtlas (Join-Path $raceDir $d.Idle) (Join-Path $raceDir ($d.Name + "_death.png")) $d.Cell $d.Cell $d.Pivot
    }
}

Write-Output "Generated human animation bundle in $human"
