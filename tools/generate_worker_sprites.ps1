param(
    [string]$Root = (Join-Path $PSScriptRoot '..')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$Root = (Resolve-Path $Root).Path
$Generated = Join-Path $Root 'art/generated_units'

function Open-Bitmap([string]$Path) {
    return [System.Drawing.Bitmap]::FromFile((Resolve-Path -LiteralPath $Path))
}

function New-Canvas([int]$Width, [int]$Height) {
    $Bitmap = [System.Drawing.Bitmap]::new($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $Graphics = [System.Drawing.Graphics]::FromImage($Bitmap)
    $Graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $Graphics.Clear([System.Drawing.Color]::Transparent)
    $Graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
    $Graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $Graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    return @($Bitmap, $Graphics)
}

function Save-Png([System.Drawing.Bitmap]$Bitmap, [string]$Path) {
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force }
    $Bitmap.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
}

function Get-Frame([System.Drawing.Bitmap]$Sheet, [int]$Index, [int]$Row = 0) {
    $cell = 192
    $Frame = [System.Drawing.Bitmap]::new($cell, $cell, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $Graphics = [System.Drawing.Graphics]::FromImage($Frame)
    try {
        $Graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
        $Graphics.Clear([System.Drawing.Color]::Transparent)
        $Graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
        $Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
        $Graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $Graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
        $source = [System.Drawing.Rectangle]::new($Index * $cell, $Row * $cell, $cell, $cell)
        $dest = [System.Drawing.Rectangle]::new(0, 0, $cell, $cell)
        $Graphics.DrawImage($Sheet, $dest, $source.X, $source.Y, $source.Width, $source.Height, [System.Drawing.GraphicsUnit]::Pixel)
    } finally {
        $Graphics.Dispose()
    }
    return $Frame
}

function Get-Pose([string]$Action, [int]$Frame) {
    $runBob = @(-2, 1, 3, 1, -2, -3)
    $runX = @(-2, 1, 2, -1, -2, 0)
    $runScale = @(0.98, 1.0, 0.99, 0.98, 1.0, 0.99)
    $pose = @{
        bob = 0.0
        x = 0.0
        scale = 1.0
        angle = 0.0
        alpha = 1.0
    }
    if ($Action -eq 'idle') {
        $pose.bob = @(-1, 0, 1, 0, -1, 0)[$Frame % 6]
        $pose.x = @(-1, 0, 1, 0, -1, 0)[$Frame % 6]
        $pose.scale = @(0.995, 1.0, 0.995, 0.99, 0.995, 1.0)[$Frame % 6]
    } elseif ($Action -like 'run*') {
        $pose.bob = $runBob[$Frame % 6]
        $pose.x = $runX[$Frame % 6]
        $pose.scale = $runScale[$Frame % 6]
    } elseif ($Action -like 'interact*') {
        $pose.bob = @(-1, 0, 2, 1, -1, -2)[$Frame % 6]
        $pose.x = @(-1, 0, 2, 3, 1, -1)[$Frame % 6]
        $pose.scale = @(0.99, 1.0, 1.0, 0.99, 1.0, 0.99)[$Frame % 6]
    } elseif ($Action -eq 'death') {
        $angles = @(0, 8, 20, 35, 52, 68, 82, 90)
        $dx = @(0, 1, 2, 4, 5, 6, 7, 8)
        $dy = @(0, 0, 1, 2, 4, 6, 8, 10)
        $alphas = @(1.0, 1.0, 0.98, 0.92, 0.78, 0.60, 0.42, 0.28)
        $pose.angle = $angles[$Frame % 8]
        $pose.x = $dx[$Frame % 8]
        $pose.bob = $dy[$Frame % 8]
        $pose.scale = @(1.0, 1.0, 0.98, 0.95, 0.90, 0.82, 0.72, 0.62)[$Frame % 8]
        $pose.alpha = $alphas[$Frame % 8]
    }
    return $pose
}

function Begin-Pose([System.Drawing.Graphics]$Graphics, [hashtable]$Pose) {
    $state = $Graphics.Save()
    $Graphics.TranslateTransform([single](96.0 + $Pose.x), [single](180.0 + $Pose.bob))
    $Graphics.RotateTransform([single]$Pose.angle)
    $Graphics.ScaleTransform([single]$Pose.scale, [single]$Pose.scale)
    $Graphics.TranslateTransform(-96.0, -180.0)
    return $state
}

function Color-FromHex([string]$Hex) {
    return [System.Drawing.ColorTranslator]::FromHtml($Hex)
}

function New-Pen([string]$Hex, [float]$Width) {
    $pen = [System.Drawing.Pen]::new((Color-FromHex $Hex), $Width)
    $pen.Alignment = [System.Drawing.Drawing2D.PenAlignment]::Center
    return $pen
}

function New-Brush([string]$Hex) {
    return [System.Drawing.SolidBrush]::new((Color-FromHex $Hex))
}

function Draw-Tool([System.Drawing.Graphics]$Graphics, [string]$Kind, [string]$Race, [int]$Frame, [bool]$Swing) {
    $dark = switch ($Race) {
        'elf' { '#18332e' }
        'orc' { '#24151a' }
        default { '#171323' }
    }
    $wood = switch ($Race) {
        'elf' { '#6b4b2d' }
        'orc' { '#80502b' }
        default { '#5e4164' }
    }
    $metal = switch ($Race) {
        'elf' { '#d7e5c0' }
        'orc' { '#9caeb2' }
        default { '#afa6c9' }
    }
    $accent = switch ($Race) {
        'elf' { '#8edc90' }
        'orc' { '#d87948' }
        default { '#c49cff' }
    }
    $hand = [System.Drawing.PointF]::new(142, 122)
    $swingAngle = if ($Swing) { @(-40, -25, -8, 18, 42, 12)[$Frame % 6] } else { @(-8, -4, 0, 4, 0, -4)[$Frame % 6] }
    $state = $Graphics.Save()
    try {
        $Graphics.TranslateTransform($hand.X, $hand.Y)
        $Graphics.RotateTransform([single]$swingAngle)
        $Graphics.TranslateTransform(-$hand.X, -$hand.Y)
        switch ($Kind) {
            'hammer' {
                $outline = New-Pen $dark 7
                $core = New-Pen $wood 4
                $head = New-Brush $metal
                $Graphics.DrawLine($outline, 142, 122, 164, 75)
                $Graphics.DrawLine($core, 142, 122, 164, 75)
                $Graphics.FillRectangle($head, [System.Drawing.Rectangle]::new(151, 68, 28, 12))
                $head.Dispose(); $core.Dispose(); $outline.Dispose()
            }
            'axe' {
                $outline = New-Pen $dark 7
                $core = New-Pen $wood 4
                $blade = New-Brush $metal
                $Graphics.DrawLine($outline, 142, 123, 165, 76)
                $Graphics.DrawLine($core, 142, 123, 165, 76)
                $points = [System.Drawing.PointF[]]@(
                    [System.Drawing.PointF]::new(159, 82),
                    [System.Drawing.PointF]::new(177, 72),
                    [System.Drawing.PointF]::new(179, 92),
                    [System.Drawing.PointF]::new(166, 96)
                )
                $Graphics.FillPolygon($blade, $points)
                $head = New-Pen $dark 3
                $Graphics.DrawPolygon($head, $points)
                $head.Dispose(); $blade.Dispose(); $core.Dispose(); $outline.Dispose()
            }
            'pickaxe' {
                $outline = New-Pen $dark 7
                $core = New-Pen $wood 4
                $head = New-Pen $metal 6
                $Graphics.DrawLine($outline, 142, 123, 166, 76)
                $Graphics.DrawLine($core, 142, 123, 166, 76)
                $Graphics.DrawLine($outline, 150, 85, 181, 69)
                $Graphics.DrawLine($head, 151, 84, 180, 69)
                $Graphics.DrawLine($head, 176, 70, 181, 69)
                $head.Dispose(); $core.Dispose(); $outline.Dispose()
            }
            'knife' {
                $outline = New-Pen $dark 6
                $blade = New-Pen $metal 3
                $Graphics.DrawLine($outline, 141, 122, 169, 103)
                $Graphics.DrawLine($blade, 141, 122, 169, 103)
                $guard = New-Brush $accent
                $Graphics.FillRectangle($guard, [System.Drawing.Rectangle]::new(137, 117, 10, 7))
                $guard.Dispose(); $blade.Dispose(); $outline.Dispose()
            }
        }
    } finally {
        $Graphics.Restore($state)
    }
}

function Draw-Carried([System.Drawing.Graphics]$Graphics, [string]$Kind, [string]$Race, [int]$Frame) {
    $dark = switch ($Race) {
        'elf' { '#18332e' }
        'orc' { '#24151a' }
        default { '#171323' }
    }
    $wood = switch ($Race) {
        'elf' { '#6b4b2d' }
        'orc' { '#80502b' }
        default { '#5e4164' }
    }
    $gold = switch ($Race) {
        'elf' { '#f0d26a' }
        'orc' { '#e6b24e' }
        default { '#c6a8ff' }
    }
    $state = $Graphics.Save()
    try {
        $Graphics.TranslateTransform([single](2 + @(-1, 0, 1, 0, -1, 0)[$Frame % 6]), [single](@(-1, 0, 2, 0, -1, 0)[$Frame % 6]))
        if ($Kind -eq 'gold') {
            $outline = New-Brush $dark
            $bag = New-Brush '#8c5b38'
            $coin = New-Brush $gold
            $Graphics.FillEllipse($outline, [System.Drawing.Rectangle]::new(139, 94, 39, 42))
            $Graphics.FillEllipse($bag, [System.Drawing.Rectangle]::new(142, 96, 33, 35))
            $Graphics.FillRectangle($coin, [System.Drawing.Rectangle]::new(148, 100, 7, 5))
            $Graphics.FillRectangle($coin, [System.Drawing.Rectangle]::new(158, 108, 8, 5))
            $Graphics.FillRectangle($coin, [System.Drawing.Rectangle]::new(151, 118, 7, 5))
            $coin.Dispose(); $bag.Dispose(); $outline.Dispose()
        } elseif ($Kind -eq 'wood') {
            $outline = New-Pen $dark 8
            $core = New-Pen $wood 5
            $Graphics.DrawLine($outline, 142, 112, 176, 89)
            $Graphics.DrawLine($core, 142, 112, 176, 89)
            $Graphics.DrawLine($outline, 144, 121, 178, 98)
            $Graphics.DrawLine($core, 144, 121, 178, 98)
            $ring = New-Pen '#c8965a' 3
            $Graphics.DrawEllipse($ring, [System.Drawing.Rectangle]::new(169, 85, 10, 9))
            $Graphics.DrawEllipse($ring, [System.Drawing.Rectangle]::new(171, 94, 10, 9))
            $ring.Dispose(); $core.Dispose(); $outline.Dispose()
        } elseif ($Kind -eq 'meat') {
            $outline = New-Brush $dark
            $clothHex = if ($Race -eq 'undead') { '#64416e' } elseif ($Race -eq 'elf') { '#5f8c4e' } else { '#9b4b3c' }
            $cloth = New-Brush $clothHex
            $bone = New-Brush '#f4d2a1'
            $Graphics.FillEllipse($outline, [System.Drawing.Rectangle]::new(139, 98, 41, 38))
            $Graphics.FillEllipse($cloth, [System.Drawing.Rectangle]::new(142, 101, 35, 32))
            $Graphics.FillRectangle($bone, [System.Drawing.Rectangle]::new(151, 92, 7, 19))
            $Graphics.FillRectangle($bone, [System.Drawing.Rectangle]::new(161, 91, 7, 17))
            $bone.Dispose(); $cloth.Dispose(); $outline.Dispose()
        }
    } finally {
        $Graphics.Restore($state)
    }
}

function Draw-SoulGlow([System.Drawing.Graphics]$Graphics, [int]$Frame) {
    $alpha = 145 + (35 * [Math]::Sin($Frame * 1.05))
    $orb = [System.Drawing.Color]::FromArgb([int]$alpha, 186, 147, 255)
    $core = [System.Drawing.Color]::FromArgb(220, 238, 224, 255)
    $brush = [System.Drawing.SolidBrush]::new($orb)
    $inner = [System.Drawing.SolidBrush]::new($core)
    try {
        $x = 48 + @(-2, 0, 2, 1, -1, -2)[$Frame % 6]
        $y = 69 + @(-2, -4, -1, 2, 0, -3)[$Frame % 6]
        $Graphics.FillEllipse($brush, [System.Drawing.Rectangle]::new($x - 8, $y - 8, 16, 16))
        $Graphics.FillRectangle($inner, [System.Drawing.Rectangle]::new($x - 3, $y - 4, 6, 7))
    } finally {
        $inner.Dispose(); $brush.Dispose()
    }
}

function Draw-DeathDust([System.Drawing.Graphics]$Graphics, [string]$Race, [int]$Frame) {
    $colour = switch ($Race) {
        'elf' { [System.Drawing.Color]::FromArgb(105, 100, 184, 116) }
        'orc' { [System.Drawing.Color]::FromArgb(105, 170, 92, 62) }
        default { [System.Drawing.Color]::FromArgb(110, 154, 112, 206) }
    }
    $brush = [System.Drawing.SolidBrush]::new($colour)
    try {
        $width = 86 + ($Frame * 8)
        $x = 96 - [int]($width / 2)
        $Graphics.FillEllipse($brush, [System.Drawing.Rectangle]::new($x, 168, $width, 9))
    } finally {
        $brush.Dispose()
    }
}

function Draw-WorkerFrame([System.Drawing.Graphics]$Graphics, [System.Drawing.Bitmap]$SourceFrame, [string]$Race, [string]$Action, [int]$Frame) {
    $pose = Get-Pose $Action $Frame
    $state = Begin-Pose $Graphics $pose
    try {
        $attrs = [System.Drawing.Imaging.ImageAttributes]::new()
        try {
            if ($pose.alpha -lt 0.999) {
                $matrix = [System.Drawing.Imaging.ColorMatrix]::new()
                $matrix.Matrix33 = [single]$pose.alpha
                $attrs.SetColorMatrix($matrix)
                $Graphics.DrawImage($SourceFrame, [System.Drawing.Rectangle]::new(0, 0, 192, 192), 0, 0, 192, 192, [System.Drawing.GraphicsUnit]::Pixel, $attrs)
            } else {
                $Graphics.DrawImage($SourceFrame, [System.Drawing.Rectangle]::new(0, 0, 192, 192), 0, 0, 192, 192, [System.Drawing.GraphicsUnit]::Pixel)
            }
        } finally {
            $attrs.Dispose()
        }
        if ($Action -like 'run_*') {
            $kind = $Action.Substring(4)
            if ($kind -in @('hammer','axe','pickaxe','knife')) { Draw-Tool $Graphics $kind $Race $Frame $false }
            elseif ($kind -in @('gold','wood','meat')) { Draw-Carried $Graphics $kind $Race $Frame }
        } elseif ($Action -like 'interact_*') {
            Draw-Tool $Graphics $Action.Substring(9) $Race $Frame $true
            if ($Race -eq 'undead') { Draw-SoulGlow $Graphics $Frame }
        } elseif ($Action -eq 'idle' -and $Race -eq 'undead') {
            Draw-SoulGlow $Graphics $Frame
        }
    } finally {
        $Graphics.Restore($state)
    }
    if ($Action -eq 'death') { Draw-DeathDust $Graphics $Race $Frame }
}

function Build-Strip([System.Drawing.Bitmap]$SourceSheet, [string]$Race, [string]$Action, [int]$Count, [int]$SourceRow = 0) {
    $sheetPair = New-Canvas (192 * $Count) 192
    $Sheet = $sheetPair[0]
    $SheetGraphics = $sheetPair[1]
    try {
        for ($frame = 0; $frame -lt $Count; $frame++) {
            $sourceIndex = $frame % [Math]::Max(1, [int]($SourceSheet.Width / 192))
            $sourceFrame = Get-Frame $SourceSheet $sourceIndex $SourceRow
            $framePair = New-Canvas 192 192
            try {
                Draw-WorkerFrame $framePair[1] $sourceFrame $Race $Action $frame
                $SheetGraphics.DrawImage($framePair[0], [System.Drawing.Rectangle]::new($frame * 192, 0, 192, 192))
            } finally {
                $framePair[1].Dispose(); $framePair[0].Dispose(); $sourceFrame.Dispose()
            }
        }
        return $Sheet
    } finally {
        $SheetGraphics.Dispose()
    }
}

function Write-RaceBundle([string]$Race, [string]$SourcePath, [int]$SourceRow = 0) {
    $outDir = Join-Path $Root ("art/{0}" -f $Race)
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    $loadedSource = Open-Bitmap $SourcePath
    $source = $loadedSource.Clone([System.Drawing.Rectangle]::new(0, 0, $loadedSource.Width, $loadedSource.Height), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $loadedSource.Dispose()
    try {
        $actions = [ordered]@{
            'idle' = 6
            'run' = 6
            'run_hammer' = 6
            'run_axe' = 6
            'run_pickaxe' = 6
            'run_knife' = 6
            'run_gold' = 6
            'run_wood' = 6
            'run_meat' = 6
            'interact_axe' = 6
            'interact_pickaxe' = 6
            'interact_knife' = 6
            'interact_hammer' = 6
            'death' = 8
        }
        foreach ($entry in $actions.GetEnumerator()) {
            if ($Race -eq 'orc' -and $entry.Key -eq 'run') { continue }
            $strip = Build-Strip $source $Race $entry.Key $entry.Value $SourceRow
            try { Save-Png $strip (Join-Path $outDir ("pawn_{0}.png" -f $entry.Key)) } finally { $strip.Dispose() }
        }
        Copy-Item -LiteralPath (Join-Path $outDir 'pawn_run.png') -Destination (Join-Path $outDir 'pawn_move.png') -Force
        Copy-Item -LiteralPath (Join-Path $outDir 'pawn_interact_hammer.png') -Destination (Join-Path $outDir 'pawn_attack.png') -Force
        $manifest = [ordered]@{
            race = $Race
            frame_size = '192x192'
            fps = 10
            actions = [ordered]@{
                idle = 6
                run = 6
                run_hammer = 6
                run_axe = 6
                run_pickaxe = 6
                run_knife = 6
                run_gold = 6
                run_wood = 6
                run_meat = 6
                interact_axe = 6
                interact_pickaxe = 6
                interact_knife = 6
                interact_hammer = 6
                death = 8
            }
            source = (Resolve-Path -LiteralPath $SourcePath).Path
            style = 'project-native nearest-neighbour pixel sprite synthesis'
        }
        ($manifest | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath (Join-Path $outDir 'manifest.json') -Encoding UTF8
        $readme = "# $Race worker sprite bundle`n`nTransparent 192x192 pixel-art strips with six movement or gathering frames and eight death frames. Generated from the checked-in $Race reference sprite with nearest-neighbour sampling and the project's dark-outline palette.`n"
        Set-Content -LiteralPath (Join-Path $outDir 'README.md') -Value $readme -Encoding UTF8
    } finally {
        $source.Dispose()
    }
    Write-Host "Generated $Race worker bundle in $outDir"
}

Write-RaceBundle 'elf' (Join-Path $Generated 'elf_tree.png') 0
Write-RaceBundle 'orc' (Join-Path $Root 'art/orc/pawn_run.png') 0
Write-RaceBundle 'undead' (Join-Path $Generated 'undead_mage.png') 0



