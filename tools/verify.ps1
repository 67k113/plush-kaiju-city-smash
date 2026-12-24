param([string]$Godot = "$PSScriptRoot\..\.verify\Godot_v4.8-stable_win64.exe",[switch]$Render,[switch]$PlayRound)
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot
$logs = Join-Path $project '.verify'
New-Item -ItemType Directory -Force $logs | Out-Null
# Isolate CLI settings and logs from the interactive editor on Windows.
$profileDir = Join-Path $logs 'profile'
$editorDir = Join-Path $profileDir 'Godot'
New-Item -ItemType Directory -Force $editorDir | Out-Null
$pem = Join-Path $logs 'windows.pem'
Get-ChildItem Cert:\LocalMachine\Root | ForEach-Object {
    '-----BEGIN CERTIFICATE-----'
    [Convert]::ToBase64String($_.RawData,[Base64FormattingOptions]::InsertLineBreaks)
    '-----END CERTIFICATE-----'
} | Set-Content -LiteralPath $pem -Encoding ASCII
$setting = 'network/tls/editor_tls_certificates = "' + $pem.Replace('\','/') + '"'
@('[gd_resource type="EditorSettings" format=3]','','[resource]',$setting) |
    Set-Content "$editorDir\editor_settings-4.8.tres" -Encoding ASCII
$override = Join-Path $project 'override.cfg'
$temporary = $false
try {
$cases = @('import','check_3d_scene','test_demo_rules','test_phase_4a','test_phase_4b','test_phase_4c','test_city_detail','test_v2','test_attack_weight','test_gadget_aim','center_aim','test_contact_frames','test_view_gaze','test_ui_stack','test_tutorial_flow','test_stage1_harbor','test_district_layout','test_session_recovery')
# -PlayRound remains accepted for existing callers. PV-04 is mandatory.
$cases += @('rush','mixed')
if ($Render) { $cases += @('render_play','render_models') }
foreach ($test in $cases) {
    $arguments = @('--headless','--path', $project)
    if ($test -in 'render_play','render_models') { $arguments = @('--windowed','--resolution','1280x720','--path',$project) }
    if ($test -in 'rush','mixed') { $arguments += @('--script','res://tests/play_round.gd','--',$test) }
    elseif ($test -eq 'import') { $arguments += '--import' }
    else { $arguments += @('--script',"res://tests/$test.gd") }
    if ($test -eq 'test_demo_rules') { $arguments += @('--','--free-demo') }
    $out = "$logs\$test.log"
    $err = "$logs\$test.err.log"
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $Godot
    $start.EnvironmentVariables['APPDATA'] = $profileDir
    if ($test -eq 'check_3d_scene' -and !(Test-Path $override)) {
        $stream = [IO.File]::Open($override,'CreateNew','Write')
        $temporary = $true
        $stream.Dispose()
        @('[network]','tls/certificate_bundle_override="res://.verify/windows.pem"') | Set-Content $override -Encoding ASCII
    }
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
    $timeout = if ($test -in 'rush','mixed') { 310000 } else { 90000 }
    if (!$process.WaitForExit($timeout)) { $process.Kill(); throw "$test timeout" }
    [IO.File]::WriteAllText($out,$stdout.Result)
    [IO.File]::WriteAllText($err,$stderr.Result)
    $lines = Get-Content -Encoding UTF8 $out,$err
    if ($process.ExitCode -ne 0 -or ($lines -match 'SCRIPT ERROR|SHADER ERROR|Shader compilation failed|ERROR:|Failed to load') -or ($test -ne 'import' -and !($lines -match '^PASS '))) {
        $lines
        exit 1
    }
    $lines -match '^PASS |^TEST '
}
} finally {
    if ($temporary) { Remove-Item -LiteralPath $override }
}
Write-Host 'ALL REQUESTED GATES PASSED'
exit 0
