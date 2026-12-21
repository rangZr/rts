param(
    [string]$ProjectPath = (Split-Path -Parent $PSScriptRoot),
    [string]$Test = 'tests/v2_data.gd'
)
$godotCandidates = @(
    'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe',
    'C:\Godot\Godot_v4.7.2-stable_win64.exe'
)
$godot = $godotCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $godot) {
    $godot = (Get-Command godot,godot4 -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
}
if (-not $godot) { throw 'Godot 4.7.2 executable was not found. Install Godot or add its directory to PATH.' }
& $godot --headless --path $ProjectPath --script $Test
exit $LASTEXITCODE
