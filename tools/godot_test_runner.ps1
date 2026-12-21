$root = Split-Path -Parent $PSScriptRoot
$artifacts = Join-Path $root 'artifacts'
$utf8 = [System.Text.UTF8Encoding]::new($false)
$godot = if ($env:GODOT_BIN) { $env:GODOT_BIN } else { 'godot' }
$cli = Get-Command $godot -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$cli) { throw 'Godot CLI not found. Set GODOT_BIN.' }
[IO.Directory]::CreateDirectory($artifacts) | Out-Null

function Save-GodotResults([object[]]$Results, [string]$Filename) {
    $json = ConvertTo-Json -InputObject $Results -Depth 8
    [IO.File]::WriteAllText((Join-Path $artifacts $Filename),$json,$utf8)
}

function Invoke-GodotCase([string]$Script) {
    $Script = $Script.Replace('\','/')
    if ($Script -notmatch '^tests/[\w/-]+\.gd$' -or !(Test-Path -LiteralPath (Join-Path $root $Script))) {
        throw "Invalid test script $Script"
    }
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.WorkingDirectory = $root
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = $utf8
    $start.StandardErrorEncoding = $utf8
    $start.FileName = $cli.Source
    $start.Arguments = "--headless --path . --script $Script"
    if ($cli.Extension -in '.bat','.cmd') {
        $start.FileName = $env:ComSpec
        $start.Arguments = '/d /s /c ""' + $cli.Source + '" ' + $start.Arguments + '"'
    }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $process = [Diagnostics.Process]::Start($start)
    $output = $process.StandardOutput.ReadToEndAsync()
    $errors = $process.StandardError.ReadToEndAsync()
    $timedOut = !$process.WaitForExit(120000)
    if ($timedOut) {
        & taskkill.exe /PID $process.Id /T /F | Out-Null
        $process.WaitForExit()
    }
    $stdout = $output.Result
    $stderr = $errors.Result
    $exit = $process.ExitCode
    $process.Dispose()
    $timer.Stop()
    if ($timedOut) { $exit = 124; $stderr += 'Test timed out' }
    # A script exception sometimes returns 0 if another callback quits normally.
    if (!$exit -and ($stderr + $stdout) -match '(?m)^(SCRIPT ERROR|ERROR):|^FAIL ') { $exit = 1 }
    $result = [pscustomobject]@{
        script=$Script; exit_code=$exit; duration_ms=$timer.ElapsedMilliseconds
        stdout=$stdout; stderr=$stderr
    }
    if ($exit) {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
        Save-GodotResults -Results @($result) -Filename ("failure-$stamp-" + (Split-Path $Script -Leaf) + '.json')
    }
    return $result
}
