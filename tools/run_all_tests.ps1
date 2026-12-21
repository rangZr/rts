$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'godot_test_runner.ps1')
$tests = @(Get-ChildItem -LiteralPath (Join-Path $root 'tests') -Recurse -File -Filter '*.gd' | Sort-Object FullName)
if (!$tests.Count) { throw 'No tests discovered' }
$results = @()
foreach ($test in $tests) {
    $name = $test.FullName.Substring($root.Length + 1).Replace('\','/')
    $r = Invoke-GodotCase -Script $name
    $results += $r
    Write-Output ("exit={0} {1,6}ms {2}" -f $r.exit_code,$r.duration_ms,$r.script)
    if ($r.exit_code) { Write-Output $r.stdout; [Console]::Error.Write($r.stderr) }
    Save-GodotResults -Results $results -Filename 'test-results.json'
}
$failed = @($results | Where-Object { $_.exit_code -ne 0 }).Count
Write-Output ("Tests {0}, failed {1}" -f $results.Count,$failed)
if ($failed) { exit 1 }
exit 0
