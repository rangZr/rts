param(
    [Parameter(Mandatory=$true)][string]$InputPath,
    [Parameter(Mandatory=$true)][string]$OutputDir,
    [Parameter(Mandatory=$true)][string]$Prefix,
    [string]$AttackName = "attack",
    [int]$CellSize = 192
)

# Converts a generated 6x3 atlas into the 192px horizontal sheets used by the
# renderer. The source art is intentionally cropped from alpha bounds and then
# redrawn with nearest-neighbour filtering so no smoothing is introduced.
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Drawing.Common -ErrorAction SilentlyContinue

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$src = [System.Drawing.Bitmap]::FromFile((Resolve-Path $InputPath))
$frames = 6
$rows = 3

function Is-Checker([System.Drawing.Color]$c) {
    return ($c.A -gt 0 -and [Math]::Abs($c.R-$c.G) -lt 10 -and [Math]::Abs($c.G-$c.B) -lt 10 -and $c.R -gt 180)
}

function Remove-Checker([System.Drawing.Bitmap]$bmp) {
    # Some generations contain a baked white checkerboard even though the
    # request asked for alpha. Flood only connected checker pixels from the
    # canvas edge so white tusks and skull highlights remain intact.
    $w=$bmp.Width; $h=$bmp.Height
    $seen = New-Object 'bool[,]' $w,$h
    $q = New-Object System.Collections.Generic.Queue[System.Drawing.Point]
    for($x=0;$x -lt $w;$x++){ $q.Enqueue([Drawing.Point]::new($x,0)); $q.Enqueue([Drawing.Point]::new($x,$h-1)) }
    for($y=1;$y -lt ($h-1);$y++){ $q.Enqueue([Drawing.Point]::new(0,$y)); $q.Enqueue([Drawing.Point]::new($w-1,$y)) }
    while($q.Count -gt 0){
        $p=$q.Dequeue(); if($p.X -lt 0 -or $p.X -ge $w -or $p.Y -lt 0 -or $p.Y -ge $h){continue}
        if($seen[$p.X,$p.Y]){continue}; $seen[$p.X,$p.Y]=$true
        $c=$bmp.GetPixel($p.X,$p.Y)
        if(-not (Is-Checker $c)){continue}
        $bmp.SetPixel($p.X,$p.Y,[Drawing.Color]::Transparent)
        $q.Enqueue([Drawing.Point]::new($p.X+1,$p.Y)); $q.Enqueue([Drawing.Point]::new($p.X-1,$p.Y))
        $q.Enqueue([Drawing.Point]::new($p.X,$p.Y+1)); $q.Enqueue([Drawing.Point]::new($p.X,$p.Y-1))
    }
}

Remove-Checker $src

function Get-Bounds([System.Drawing.Bitmap]$bmp) {
    $minX=$bmp.Width; $minY=$bmp.Height; $maxX=-1; $maxY=-1
    for($y=0;$y -lt $bmp.Height;$y++){
        for($x=0;$x -lt $bmp.Width;$x++){
            if($bmp.GetPixel($x,$y).A -gt 20){
                if($x -lt $minX){$minX=$x}; if($x -gt $maxX){$maxX=$x}
                if($y -lt $minY){$minY=$y}; if($y -gt $maxY){$maxY=$y}
            }
        }
    }
    if($maxX -lt 0){return $null}
    return [Drawing.Rectangle]::new($minX,$minY,$maxX-$minX+1,$maxY-$minY+1)
}

function Remove-SmallComponents([System.Drawing.Bitmap]$bmp) {
    # Drop isolated generation debris (single sparks, detached pixels, and
    # tiny fragments) while keeping the main silhouette and any substantial
    # attack effect. Components below 3% of the largest component are noise.
    $w=$bmp.Width; $h=$bmp.Height
    $seen=New-Object 'bool[,]' $w,$h
    $components=New-Object System.Collections.ArrayList
    for($y=0;$y -lt $h;$y++){ for($x=0;$x -lt $w;$x++){
        if($seen[$x,$y] -or $bmp.GetPixel($x,$y).A -le 20){continue}
        $pts=New-Object System.Collections.Generic.List[System.Drawing.Point]
        $q=New-Object System.Collections.Generic.Queue[System.Drawing.Point]
        $q.Enqueue([Drawing.Point]::new($x,$y)); $seen[$x,$y]=$true
        while($q.Count -gt 0){
            $p=$q.Dequeue(); $pts.Add($p)
            foreach($n in @([Drawing.Point]::new($p.X+1,$p.Y),[Drawing.Point]::new($p.X-1,$p.Y),[Drawing.Point]::new($p.X,$p.Y+1),[Drawing.Point]::new($p.X,$p.Y-1))){
                if($n.X -lt 0 -or $n.X -ge $w -or $n.Y -lt 0 -or $n.Y -ge $h -or $seen[$n.X,$n.Y]){continue}
                if($bmp.GetPixel($n.X,$n.Y).A -le 20){continue}
                $seen[$n.X,$n.Y]=$true; $q.Enqueue($n)
            }
        }
        [void]$components.Add($pts)
    }}
    if($components.Count -lt 2){return}
    $largest=($components | ForEach-Object {$_.Count} | Measure-Object -Maximum).Maximum
    $threshold=[Math]::Max(40,[int]($largest*0.03))
    foreach($pts in $components){
        if($pts.Count -lt $threshold){foreach($p in $pts){$bmp.SetPixel($p.X,$p.Y,[Drawing.Color]::Transparent)}}
    }
}

$bounds = New-Object 'object[,]' $rows,$frames
for($r=0;$r -lt $rows;$r++){
    for($f=0;$f -lt $frames;$f++){
        $x=[int][Math]::Floor($f*$src.Width/$frames)
        $y=[int][Math]::Floor($r*$src.Height/$rows)
        $x2=[int][Math]::Floor(($f+1)*$src.Width/$frames)
        $y2=[int][Math]::Floor(($r+1)*$src.Height/$rows)
        $cell=[Drawing.Bitmap]::new([int]($x2-$x),[int]($y2-$y),[Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g=[Drawing.Graphics]::FromImage($cell); $g.CompositingMode=[Drawing.Drawing2D.CompositingMode]::SourceCopy
        $g.DrawImage($src,[Drawing.Rectangle]::new(0,0,$cell.Width,$cell.Height),$x,$y,$cell.Width,$cell.Height,[Drawing.GraphicsUnit]::Pixel); $g.Dispose()
        Remove-Checker $cell
        Remove-SmallComponents $cell
        $bounds[$r,$f]=Get-Bounds $cell
        $cell.Dispose()
    }
}

$names=@("${Prefix}_run.png", "${Prefix}_${AttackName}.png", "${Prefix}_death.png")
for($r=0;$r -lt $rows;$r++){
    $maxW=1; $maxH=1
    for($f=0;$f -lt $frames;$f++){ $b=$bounds[$r,$f]; if($null -ne $b){$maxW=[Math]::Max($maxW,$b.Width);$maxH=[Math]::Max($maxH,$b.Height)} }
    $fitSize=$CellSize-12
    $scale=[Math]::Min($fitSize/$maxW,$fitSize/$maxH)
    $sheet=[Drawing.Bitmap]::new([int]($CellSize*$frames),$CellSize,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $outg=[Drawing.Graphics]::FromImage($sheet); $outg.CompositingMode=[Drawing.Drawing2D.CompositingMode]::SourceCopy; $outg.Clear([Drawing.Color]::Transparent)
    $outg.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::NearestNeighbor; $outg.PixelOffsetMode=[Drawing.Drawing2D.PixelOffsetMode]::Half
    for($f=0;$f -lt $frames;$f++){
        $x=[int][Math]::Floor($f*$src.Width/$frames); $y=[int][Math]::Floor($r*$src.Height/$rows)
        $x2=[int][Math]::Floor(($f+1)*$src.Width/$frames); $y2=[int][Math]::Floor(($r+1)*$src.Height/$rows)
        $cell=[Drawing.Bitmap]::new([int]($x2-$x),[int]($y2-$y),[Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $cg=[Drawing.Graphics]::FromImage($cell); $cg.CompositingMode=[Drawing.Drawing2D.CompositingMode]::SourceCopy; $cg.DrawImage($src,[Drawing.Rectangle]::new(0,0,$cell.Width,$cell.Height),$x,$y,$cell.Width,$cell.Height,[Drawing.GraphicsUnit]::Pixel); $cg.Dispose()
        Remove-Checker $cell
        Remove-SmallComponents $cell
        $b=$bounds[$r,$f]
        if($null -ne $b){
            $dw=[int][Math]::Max(1,[Math]::Round($b.Width*$scale)); $dh=[int][Math]::Max(1,[Math]::Round($b.Height*$scale))
            $dx=$f*$CellSize+[int][Math]::Round(($CellSize-$dw)/2); $dy=($CellSize-8)-$dh
            $outg.DrawImage($cell,[Drawing.Rectangle]::new($dx,$dy,$dw,$dh),$b.X,$b.Y,$b.Width,$b.Height,[Drawing.GraphicsUnit]::Pixel)
        }
        $cell.Dispose()
    }
    $sheet.Save((Join-Path $OutputDir $names[$r]),[Drawing.Imaging.ImageFormat]::Png)
    $outg.Dispose(); $sheet.Dispose()
}
$src.Dispose()
Write-Output "Wrote $OutputDir/$Prefix sheets"
