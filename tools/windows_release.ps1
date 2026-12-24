param(
    [ValidateSet('Build','Stress','Burst','Round','Launch','Menus','Harbor','Campaign','Free')] [string]$Mode='Build',
    [string]$Godot="$PSScriptRoot\..\.verify\Godot_v4.8-stable_win64_console.exe",
    [switch]$FreshProfile
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$logs="$root\.verify"
$dist="$root\build\windows-v3"
$zip="$root\build\PlushKaiju-v3-Windows-x64.zip"
$work="$logs\export-tmp"
$override="$root\override.cfg"
$created=$false
$clean=$null
$old=@($env:APPDATA,$env:TEMP,$env:TMP)
function Invoke-CheckedGame([string]$File,[string]$Dir,[string]$Arguments,[string]$Id,[int]$Timeout) {
    $out="$logs\$Id.out"
    $err="$logs\$Id.err"
    $p=Start-Process $File -WorkingDirectory $Dir -ArgumentList $Arguments -Wait:$false -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $null=$p.Handle
    $stopAt=(Get-Date).AddSeconds($Timeout)
    $samples=@()
    while (!$p.WaitForExit(100)) {
        if ((Get-Date) -gt $stopAt) { $p.Kill(); throw "$Id timeout" }
        if ($Id -eq 'release-Burst') {
            $p.Refresh()
            $count=@(Select-String -Path $out -Pattern '^TEST restart ').Count
            if ($count -gt $samples.Count) {
                $samples += $p.PrivateMemorySize64
                Write-Host "Retry $count private bytes $($samples[-1])"
            }
        }
    }
    if ($Id -eq 'release-Burst' -and $samples.Count -ne 12) { throw 'Missing retry samples' }
    $lines=Get-Content -Encoding UTF8 $out,$err
    if ($p.ExitCode -ne 0 -or ($lines -match 'ERROR:|FAIL |Failed to load')) {
        $lines | Select-Object -Last 20 | Out-Host
        throw "$Id failed with exit code $($p.ExitCode)"
    }
    $lines
}
try {
    if (Test-Path $override) {throw 'Remove local override.cfg or wait for verification to finish.'}
    New-Item -ItemType Directory -Force $work,$dist | Out-Null
    $env:APPDATA="$logs\profile"
    $env:TEMP=$work
    $env:TMP=$work
    if ($Mode -eq 'Build') {
        $template='Godot\export_templates\4.8.stable\windows_release_x86_64.exe'
        if (!(Test-Path "$env:APPDATA\$template")) { $env:APPDATA=$old[0] }
        if (!(Test-Path "$env:APPDATA\$template")) { throw 'Install the Godot 4.8 stable Windows x64 release template.' }
        $files=Invoke-CheckedGame $Godot $root '--headless --path . --export-release "Windows Desktop" build/windows-v3/PlushKaiju.exe' export 150
        if (!($files -match 'res://project.binary') -or ($files -match 'res://(tests/|tools/|\.verify/|override.cfg)|PlushKaiju_CitySmash_Art')) {throw 'Invalid export manifest'}
    }
    if ($Mode -notin 'Launch','Free') {
        if (!(Test-Path "$logs\windows.pem")) { throw 'Run tools/verify.ps1 first.' }
        [IO.File]::Open($override,'CreateNew','Write').Dispose()
        $created=$true
        @('[network]','tls/certificate_bundle_override="res://.verify/windows.pem"') | Set-Content $override -Encoding ASCII
        if ($Mode -eq 'Build') {
            Invoke-CheckedGame $Godot $root '--headless --script res://tools/notices.gd' notices 30
            Get-Content "$root\PLAY.md" -Encoding UTF8 | Set-Content "$dist\README.txt" -Encoding UTF8
            Copy-Item -LiteralPath "$root\SURFACE_SOURCES.md" -Destination "$dist\Asset-Credits.md" -Force
            $names='PlushKaiju.exe','PlushKaiju.pck','Godot-Licenses.txt','README.txt','Asset-Credits.md'
            Compress-Archive -LiteralPath ($names | ForEach-Object {"$dist\$_"}) -DestinationPath $zip -Force
            Get-Item $zip | Select-Object FullName,Length
            (Get-FileHash $zip).Hash
            return
        }
        $probe=switch ($Mode) {
            'Stress' { 'stress_phase5' }
            'Harbor' { 'stress_harbor' }
            'Menus' { 'test_ui_stack' }
            'Campaign' { 'play_campaign' }
            default { 'play_round' }
        }
        Invoke-CheckedGame $Godot $root "--headless --script res://tools/pack_probe.gd -- $probe" pack_probe 120
        Remove-Item -LiteralPath $override
        $created=$false
    }
    $clean=Join-Path $old[1] ("Kaiju-"+[guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $zip -DestinationPath $clean
    Write-Host "Isolated directory $clean"
    $env:APPDATA=if ($FreshProfile) { "$work\$Mode-profile-$([guid]::NewGuid().ToString('N'))" } else { "$work\$Mode-profile" }
    New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
    $options='--windowed --borderless --resolution 1920x1080 '
    if ($Mode -in 'Launch','Free') {
        $options+='--quit-after 240'
        if ($Mode -eq 'Free') { $options+=' -- --free-demo' }
    } else {
        Move-Item -LiteralPath "$clean\PlushKaiju.pck" -Destination "$clean\Release.pck"
        Copy-Item "$logs\$probe.pck" "$clean\PlushKaiju.pck"
        $options+=switch ($Mode) {
            'Stress' { '--disable-vsync --quit-after 18000' }
            'Harbor' { '--disable-vsync --quit-after 10000' }
            'Menus' { '--max-fps 60 --quit-after 5000' }
            'Campaign' { '--max-fps 90 --quit-after 52000' }
            'Burst' { '--max-fps 90 --quit-after 3000 -- burst' }
            default { '--max-fps 90 --quit-after 48000 -- mixed retries' }
        }
    }
    $result=Invoke-CheckedGame "$clean\PlushKaiju.exe" $clean $options "release-$Mode" 560
    $result
    if (!($result -match 'Vulkan') -or ($Mode -notin 'Launch','Free' -and !($result -match '^PASS '))) { throw "$Mode incomplete" }
} finally {
    if ($created) {Remove-Item -LiteralPath $override}
    $env:APPDATA,$env:TEMP,$env:TMP=$old
    if ($clean -and (Test-Path -LiteralPath $clean)) {
        $folder=Get-Item -LiteralPath $clean
        $tempFolder=(Get-Item -LiteralPath $old[1]).FullName
        if ($folder.Parent.FullName -eq $tempFolder -and $folder.Name -match '^Kaiju-[a-f0-9]{32}$' -and !($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $folder.FullName -Recurse -Force
        }
    }
}
