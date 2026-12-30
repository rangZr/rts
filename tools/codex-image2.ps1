$projectRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$projectSkill = Join-Path $projectRoot '.codex\skills\codex-image2'
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$globalSkill = Join-Path $codexHome 'skills\codex-image2'

$skillRoot = if (Test-Path -LiteralPath $projectSkill -PathType Container) { $projectSkill } else { $globalSkill }
$executable = Join-Path $skillRoot 'bin\codex-image2-windows-amd64.exe'

if (!(Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw "codex-image2 skill executable was not found at $executable"
}

& $executable @args
exit $LASTEXITCODE