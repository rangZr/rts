Add-Type -AssemblyName System.Drawing

$Root = (Get-Location).Path
$Threshold = 48
$Target = 192

function Get-FrameStats([System.Drawing.Bitmap]$Bitmap, [int]$FrameCount, [int]$Threshold) {
    $w = [int]$Bitmap.Width
    $h = [int]$Bitmap.Height
    $frames = @()
    for ($i = 0; $i -lt $FrameCount; $i++) {
        $x0 = [int][Math]::Floor($i * $w / $FrameCount)
        $x1 = [int][Math]::Floor(($i + 1) * $w / $FrameCount) - 1
        $fw = $x1 - $x0 + 1
        $minX = $fw
        $minY = $h
        $maxX = -1
        $maxY = -1
        for ($y = 0; $y -lt $h; $y++) {
            for ($x = 0; $x -lt $fw; $x++) {
                $c = $Bitmap.GetPixel($x0 + $x, $y)
                if ($c.A -ge $Threshold) {
                    if ($x -lt $minX) { $minX = $x }
                    if ($y -lt $minY) { $minY = $y }
                    if ($x -gt $maxX) { $maxX = $x }
                    if ($y -gt $maxY) { $maxY = $y }
                }
            }
        }
        $frames += [PSCustomObject]@{ Index = $i; X0 = $x0; Width = $fw; MinX = $minX; MinY = $minY; MaxX = $maxX; MaxY = $maxY }
    }
    return $frames
}

function New-CleanCrop([System.Drawing.Bitmap]$Bitmap, [int]$X, [int]$Y, [int]$Width, [int]$Height, [int]$Threshold) {
    $crop = [System.Drawing.Bitmap]::new($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($yy = 0; $yy -lt $Height; $yy++) {
        for ($xx = 0; $xx -lt $Width; $xx++) {
            $c = $Bitmap.GetPixel($X + $xx, $Y + $yy)
            if ($c.A -lt $Threshold) {
                $crop.SetPixel($xx, $yy, [System.Drawing.Color]::Transparent)
            } else {
                $crop.SetPixel($xx, $yy, [System.Drawing.Color]::FromArgb([int]$c.A, [int]$c.R, [int]$c.G, [int]$c.B))
            }
        }
    }
    return $crop
}

function Convert-Strip([string]$SourcePath, [string]$OutputPath, [int]$FrameCount) {
    $source = [System.Drawing.Bitmap]::new($SourcePath)
    try {
        $stats = @(Get-FrameStats $source $FrameCount $Threshold)
        $valid = @($stats | Where-Object { $_.MaxX -ge 0 })
        if ($valid.Count -eq 0) { throw "No visible pixels found in $SourcePath" }
        $globalYMin = ($valid | Measure-Object -Property MinY -Minimum).Minimum
        $globalYMax = ($valid | Measure-Object -Property MaxY -Maximum).Maximum
        $maxWidth = ($valid | ForEach-Object { $_.MaxX - $_.MinX + 1 } | Measure-Object -Maximum).Maximum
        $globalHeight = $globalYMax - $globalYMin + 1
        $marginX = [Math]::Max(6, [int][Math]::Round($maxWidth * 0.12))
        $marginY = [Math]::Max(6, [int][Math]::Round($globalHeight * 0.08))
        $commonWidth = $maxWidth + 2 * $marginX
        $frameWidth = [int]$source.Width / $FrameCount
        if ($commonWidth -gt $frameWidth) { $commonWidth = $frameWidth }
        $commonHeight = $globalHeight + 2 * $marginY
        $cropY = [Math]::Max(0, [Math]::Min([int]$source.Height - $commonHeight, [int]$globalYMin - $marginY))
        $scale = [Math]::Min(($Target - 16.0) / $commonWidth, ($Target - 16.0) / $commonHeight)
        $scaledWidth = [Math]::Max(1, [int][Math]::Round($commonWidth * $scale))
        $scaledHeight = [Math]::Max(1, [int][Math]::Round($commonHeight * $scale))
        $sheet = [System.Drawing.Bitmap]::new($Target * $FrameCount, $Target, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $sheetGraphics = [System.Drawing.Graphics]::FromImage($sheet)
            try {
                $sheetGraphics.Clear([System.Drawing.Color]::Transparent)
                $sheetGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                $sheetGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
                $sheetGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                for ($i = 0; $i -lt $FrameCount; $i++) {
                    $f = $stats[$i]
                    $frameBitmap = [System.Drawing.Bitmap]::new($Target, $Target, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
                    try {
                        $frameGraphics = [System.Drawing.Graphics]::FromImage($frameBitmap)
                        try {
                            $frameGraphics.Clear([System.Drawing.Color]::Transparent)
                            $frameGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
                            $frameGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
                            $frameGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
                            if ($f.MaxX -ge 0) {
                                $centerX = ($f.MinX + $f.MaxX) / 2.0
                                $cropXLocal = [int][Math]::Round($centerX - $commonWidth / 2.0)
                                $cropXLocal = [Math]::Max(0, [Math]::Min($f.Width - $commonWidth, $cropXLocal))
                                $crop = New-CleanCrop $source ($f.X0 + $cropXLocal) $cropY $commonWidth $commonHeight $Threshold
                                try {
                                    $destX = [int][Math]::Round(($Target - $scaledWidth) / 2.0)
                                    $destY = $Target - $scaledHeight - 8
                                    $frameGraphics.DrawImage($crop, [System.Drawing.Rectangle]::new($destX, $destY, $scaledWidth, $scaledHeight), [System.Drawing.Rectangle]::new(0, 0, $commonWidth, $commonHeight), [System.Drawing.GraphicsUnit]::Pixel)
                                } finally { $crop.Dispose() }
                            }
                        } finally { $frameGraphics.Dispose() }
                        $sheetGraphics.DrawImage($frameBitmap, [System.Drawing.Rectangle]::new($i * $Target, 0, $Target, $Target), [System.Drawing.Rectangle]::new(0, 0, $Target, $Target), [System.Drawing.GraphicsUnit]::Pixel)
                    } finally { $frameBitmap.Dispose() }
                }
            } finally { $sheetGraphics.Dispose() }
            $tmp = "$OutputPath.tmp.png"
            $sheet.Save($tmp, [System.Drawing.Imaging.ImageFormat]::Png)
        } finally { $sheet.Dispose() }
        if (Test-Path -LiteralPath $OutputPath) { Remove-Item -LiteralPath $OutputPath -Force }
        Move-Item -LiteralPath $tmp -Destination $OutputPath -Force
        Write-Output ("processed {0} frames from {1} -> {2}, bboxY={3}-{4}, crop={5}x{6}, scale={7:N3}" -f $FrameCount, (Split-Path $SourcePath -Leaf), (Split-Path $OutputPath -Leaf), $globalYMin, $globalYMax, $commonWidth, $commonHeight, $scale)
    } finally { $source.Dispose() }
}

function Repeat-FirstFrame([string]$SourcePath, [string]$OutputPath, [int]$FrameCount) {
    $single = "$OutputPath.single.tmp.png"
    Convert-Strip $SourcePath $single 1
    $src = [System.Drawing.Bitmap]::new($single)
    try {
        $sheet = [System.Drawing.Bitmap]::new($Target * $FrameCount, $Target, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $g = [System.Drawing.Graphics]::FromImage($sheet)
            try {
                $g.Clear([System.Drawing.Color]::Transparent)
                for ($i = 0; $i -lt $FrameCount; $i++) { $g.DrawImage($src, [System.Drawing.Rectangle]::new($i * $Target, 0, $Target, $Target)) }
            } finally { $g.Dispose() }
            $tmp = "$OutputPath.tmp.png"
            $sheet.Save($tmp, [System.Drawing.Imaging.ImageFormat]::Png)
        } finally { $sheet.Dispose() }
    } finally { $src.Dispose() }
    if (Test-Path -LiteralPath $OutputPath) { Remove-Item -LiteralPath $OutputPath -Force }
    Move-Item -LiteralPath $tmp -Destination $OutputPath -Force
    Remove-Item -LiteralPath $single -Force -ErrorAction SilentlyContinue
}

function Copy-Sheet([string]$Source, [string[]]$Names, [string]$Race) {
    foreach ($name in $Names) {
        $dest = Join-Path $Root ("art/{0}/{1}.png" -f $Race, $name)
        Copy-Item -LiteralPath $Source -Destination $dest -Force
    }
}

$runTargets = @('pawn_run','pawn_move','pawn_run_axe','pawn_run_pickaxe','pawn_run_knife','pawn_run_hammer','pawn_run_gold','pawn_run_wood','pawn_run_meat')
$collectTargets = @('pawn_attack','pawn_interact_axe','pawn_interact_pickaxe','pawn_interact_knife','pawn_interact_hammer')

$specs = @(
    @{ Race='elf'; Run='output/imagegen/tree_spirit_run_strip.png'; Collect='output/imagegen/tree_spirit_collect_strip_v2.png'; Death='output/imagegen/tree_spirit_death_strip_generated.png'; Base='output/imagegen/tree_spirit_base.png' },
    @{ Race='orc'; Run='output/imagegen/orc_run_strip.png'; Collect='output/imagegen/orc_collect_strip_generated.png'; Death='output/imagegen/orc_defeat_strip_v2.png'; Base='output/imagegen/orc_worker_base.png' },
    @{ Race='undead'; Run='output/imagegen/undead_run_strip_generated.png'; Collect='output/imagegen/undead_collect_strip.png'; Death='output/imagegen/undead_death_strip.png'; Base='output/imagegen/undead_worker_base.png' }
)

foreach ($spec in $specs) {
    $raceDir = Join-Path $Root ("art/{0}" -f $spec.Race)
    $runSheet = Join-Path $raceDir '_generated_run.png'
    $collectSheet = Join-Path $raceDir '_generated_collect.png'
    Convert-Strip (Join-Path $Root $spec.Run) $runSheet 6
    Convert-Strip (Join-Path $Root $spec.Collect) $collectSheet 6
    Copy-Sheet $runSheet $runTargets $spec.Race
    Copy-Sheet $collectSheet $collectTargets $spec.Race
    $idleSheet = Join-Path $raceDir 'pawn_idle.png'
    Repeat-FirstFrame (Join-Path $Root $spec.Base) $idleSheet 6
    if ($null -ne $spec.Death) {
        $deathSheet = Join-Path $raceDir 'pawn_death.png'
        Convert-Strip (Join-Path $Root $spec.Death) $deathSheet 8
    }
}
Write-Output 'worker sheets processed'


