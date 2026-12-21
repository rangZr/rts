param([string[]]$Only = @())

Add-Type -AssemblyName System.Drawing

$outDir = Join-Path $PSScriptRoot '..\art\generated_units'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$maps = @{
    'elf_sword' = '精灵快剑手_四向像素图_v01.png'
    'elf_bow' = '精灵弓箭手_四向像素图_v01.png'
    'elf_spear' = '飞龙骑士_四向像素图_v01.png'
    'elf_monk' = '精灵突袭游侠_四向像素图_v01.png'
    'elf_mage' = '林地德鲁伊_四向像素图_v01.png'
    'elf_raider' = '精灵弩车_四向像素图_v01.png'
    'elf_tree' = '战争古树_四向像素图_v01.png'
    'orc_sword' = '兽人步兵_四向像素图_v01.png'
    'orc_bow' = '兽人投斧猎手_四向像素图_v01.png'
    'orc_spear' = '兽族投石车_四向像素图_v01.png'
    'orc_monk' = '兽人狂战士_四向像素图_v01.png'
    'orc_mage' = '兽人萨满_四向像素图_v01.png'
    'orc_raider' = '飞龙骑士_四向像素图_v01.png'
    'orc_shaman' = '兽人萨满_四向像素图_v01.png'
    'orc_rhino' = '战争巨犀_四向像素图_v01.png'
    'undead_sword' = '骸骨卫士_四向像素图_v01.png'
    'undead_bow' = '腐毒射手_四向像素图_v01.png'
    'undead_spear' = '石像鬼_四向像素图_v01.png'
    'undead_monk' = '亡灵屠夫_四向像素图_v01.png'
    'undead_mage' = '死灵巫师_四向像素图_v01.png'
    'undead_necromancer' = '死灵巫师_四向像素图_v01.png'
    'undead_dragon' = '骨龙_四向像素图_v01.png'
}

function Convert-SucaiSheet([string]$inputPath, [string]$outputPath) {
    $src = [System.Drawing.Bitmap]::new($inputPath)
    $works = @()
    try {
        $halfW = [int]($src.Width / 2)
        $halfH = [int]($src.Height / 2)
        # The source is a 2x2 direction board. Keep all four quadrants as rows
        # in the generated sheet instead of collapsing the board to one view.
        for ($direction = 0; $direction -lt 4; $direction++) {
            $qx = ($direction % 2) * $halfW
            $qy = [int]([Math]::Floor($direction / 2.0)) * $halfH
            $crop = [System.Drawing.Rectangle]::new($qx, $qy, $halfW, $halfH)
            $work = [System.Drawing.Bitmap]::new($halfW, $halfH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $g = [System.Drawing.Graphics]::FromImage($work)
            $g.Clear([System.Drawing.Color]::Transparent)
            $g.DrawImage($src, [System.Drawing.Rectangle]::new(0, 0, $halfW, $halfH), $crop, [System.Drawing.GraphicsUnit]::Pixel)
            $g.Dispose()

            # The supplied four-direction sheets use a dark grey presentation background.
            # Remove neutral background colours while preserving dark coloured outlines.
            for ($y = 0; $y -lt $work.Height; $y++) {
                for ($x = 0; $x -lt $work.Width; $x++) {
                    $p = $work.GetPixel($x, $y)
                    $max = [Math]::Max($p.R, [Math]::Max($p.G, $p.B))
                    $min = [Math]::Min($p.R, [Math]::Min($p.G, $p.B))
                    if (($max - $min) -le 12 -and $max -ge 28 -and $max -le 82) {
                        $work.SetPixel($x, $y, [System.Drawing.Color]::Transparent)
                    }
                }
            }

            $left = $work.Width
            $top = $work.Height
            $right = -1
            $bottom = -1
            for ($y = 0; $y -lt $work.Height; $y++) {
                for ($x = 0; $x -lt $work.Width; $x++) {
                    if ($work.GetPixel($x, $y).A -gt 0) {
                        if ($x -lt $left) { $left = $x }
                        if ($x -gt $right) { $right = $x }
                        if ($y -lt $top) { $top = $y }
                        if ($y -gt $bottom) { $bottom = $y }
                    }
                }
            }
            if ($right -lt $left -or $bottom -lt $top) {
                $left = 0; $top = 0; $right = $work.Width - 1; $bottom = $work.Height - 1
            }
            $bounds = [System.Drawing.Rectangle]::new($left, $top, $right - $left + 1, $bottom - $top + 1)
            $works += [PSCustomObject]@{"bitmap"=$work; "bounds"=$bounds}
        }

        $sheet = [System.Drawing.Bitmap]::new(192 * 6, 192 * 4, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $sheetG = [System.Drawing.Graphics]::FromImage($sheet)
        $sheetG.Clear([System.Drawing.Color]::Transparent)
        $sheetG.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $sheetG.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
        for ($direction = 0; $direction -lt 4; $direction++) {
            $item = $works[$direction]
            $work = $item.bitmap
            $bounds = $item.bounds
            $scale = [Math]::Min(176.0 / $bounds.Width, 176.0 / $bounds.Height)
            $dw = [int]($bounds.Width * $scale)
            $dh = [int]($bounds.Height * $scale)
            $dx = [int]((192 - $dw) / 2)
            $dy = [int](192 - $dh - 8)
            for ($i = 0; $i -lt 6; $i++) {
                $dst = [System.Drawing.Rectangle]::new($dx + 192 * $i, $dy + 192 * $direction, $dw, $dh)
                $sheetG.DrawImage($work, $dst, $bounds, [System.Drawing.GraphicsUnit]::Pixel)
            }
        }
        $sheetG.Dispose()
        $sheet.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
        $sheet.Dispose()
    } finally {
        foreach ($item in $works) { if ($item.bitmap -ne $null) { $item.bitmap.Dispose() } }
        $src.Dispose()
    }
}

$sourceDir = Join-Path $PSScriptRoot '..\art\sucai'
foreach ($entry in $maps.GetEnumerator()) {
    if ($Only.Count -gt 0 -and $Only -notcontains $entry.Key) { continue }
    $input = Join-Path $sourceDir $entry.Value
    if (-not (Test-Path -LiteralPath $input)) {
        Write-Warning "Missing sucai source: $($entry.Value)"
        continue
    }
    $output = Join-Path $outDir ($entry.Key + '.png')
    Convert-SucaiSheet ([IO.Path]::GetFullPath($input)) ([IO.Path]::GetFullPath($output))
    Write-Output "$($entry.Key) <- $($entry.Value)"
}
