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

function Start-GodotScript([string]$Script, [string]$Extra = '') {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.WorkingDirectory = $root
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = $utf8
    $start.StandardErrorEncoding = $utf8
    $start.FileName = $cli.Source
    $start.Arguments = "--headless --path . --script $Script$Extra"
    if ($cli.Extension -in '.bat','.cmd') {
        $start.FileName = $env:ComSpec
        $start.Arguments = '/d /s /c ""' + $cli.Source + '" ' + $start.Arguments + '"'
    }
    $process = [Diagnostics.Process]::Start($start)
    $output = $process.StandardOutput.ReadToEndAsync()
    $errors = $process.StandardError.ReadToEndAsync()
    return [pscustomobject]@{ Process=$process; Output=$output; Errors=$errors }
}

function Complete-GodotScript($Run) {
    $process = $Run.Process
    $timedOut = !$process.WaitForExit(120000)
    if ($timedOut) {
        & taskkill.exe /PID $process.Id /T /F | Out-Null
        $process.WaitForExit()
    }
    $stdout = $Run.Output.Result
    $stderr = $Run.Errors.Result
    $exit = $process.ExitCode
    $process.Dispose()
    if ($timedOut) { $exit = 124; $stderr += 'Test timed out' }
    return [pscustomobject]@{ ExitCode=$exit; Stdout=$stdout; Stderr=$stderr }
}

function Invoke-GodotCase([string]$Script) {
    $Script = $Script.Replace('\','/')
    if ($Script -notmatch '^tests/[\w/-]+\.gd$' -or !(Test-Path -LiteralPath (Join-Path $root $Script))) {
        throw "Invalid test script $Script"
    }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    if ($Script -eq 'tests/room_ui.gd') {
        # Exercise the original two-role UI test, including both processes and the final checksum.
        $id = [guid]::NewGuid().ToString('N')
        $ready = Join-Path $artifacts "room-$id.ready"
        $server = Start-GodotScript $Script " --fixed-fps 20 -- host $id"
        while (!(Test-Path -LiteralPath $ready) -and !$server.Process.HasExited -and $timer.Elapsed.TotalSeconds -lt 15) {
            Start-Sleep -Milliseconds 30
        }
        if (Test-Path -LiteralPath $ready) {
            Remove-Item -LiteralPath $ready
            $client = Start-GodotScript $Script ' --fixed-fps 20 -- peer'
            $peer = Complete-GodotScript $client
        } else {
            $peer = [pscustomobject]@{ ExitCode=1; Stdout=''; Stderr='Host failed to listen' }
        }
        $owner = Complete-GodotScript $server
        $stdout = "host exit=$($owner.ExitCode)`n$($owner.Stdout)`npeer exit=$($peer.ExitCode)`n$($peer.Stdout)"
        $stderr = $owner.Stderr + $peer.Stderr
        $exit = $owner.ExitCode -bor $peer.ExitCode
        $pattern = '(?m)^result -?\d+ winner=\d+ turn=\d+'
        $expected = [regex]::Match($owner.Stdout,$pattern).Value
        if (!$expected -or $expected -ne [regex]::Match($peer.Stdout,$pattern).Value) {
            $stderr += 'Missing or inconsistent LAN results'
            if (!$exit) { $exit = 1 }
        }
    } else {
        $run = Complete-GodotScript (Start-GodotScript $Script)
        $stdout = $run.Stdout
        $stderr = $run.Stderr
        $exit = $run.ExitCode
    }
    $timer.Stop()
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
