param([string]$Godot = "$PSScriptRoot\..\.verify\Godot_v4.8-stable_win64.exe")
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot
$logs = Join-Path $project '.verify'
New-Item -ItemType Directory -Force $logs | Out-Null
foreach ($test in 'import','check_3d_scene','test_demo_rules') {
    $arguments = @('--headless','--path', $project)
    if ($test -eq 'import') { $arguments += '--import' }
    else { $arguments += @('--script',"res://tests/$test.gd") }
    $out = "$logs\$test.log"
    $err = "$logs\$test.err.log"
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $Godot
    $start.Arguments = $arguments -join " "
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = [Text.Encoding]::UTF8
    $start.StandardErrorEncoding = [Text.Encoding]::UTF8
    $process = [Diagnostics.Process]::Start($start)
    $stdout = $process.StandardOutput.ReadToEndAsync()
    $stderr = $process.StandardError.ReadToEndAsync()
    if (!$process.WaitForExit(90000)) { $process.Kill(); throw "$test timeout" }
    [IO.File]::WriteAllText($out,$stdout.Result)
    [IO.File]::WriteAllText($err,$stderr.Result)
    $lines = Get-Content -Encoding UTF8 $out,$err
    if ($process.ExitCode -ne 0 -or ($lines -match 'SCRIPT ERROR|ERROR:|Failed to load') -or ($test -ne 'import' -and !($lines -match '^PASS '))) {
        $lines
        exit 1
    }
    $lines -match '^PASS |^TEST '
}
Write-Host 'ALL HEADLESS GATES PASSED'
exit 0

