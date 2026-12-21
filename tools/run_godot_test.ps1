param([Parameter(Mandatory)][string]$Script)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'godot_test_runner.ps1')
$result = Invoke-GodotCase -Script $Script
Save-GodotResults -Results @($result) -Filename 'single-test.json'
Write-Output $result.stdout
if ($result.stderr) { [Console]::Error.Write($result.stderr) }
exit $result.exit_code
