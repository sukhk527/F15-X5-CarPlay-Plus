#requires -Version 5.1
# F15 6WA V6E9. Run in Park. No password storage or automatic uploads.
param([ValidateSet('menu','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','v6c')][string]$Action='menu')
$ErrorActionPreference='Stop'
$folder=Join-Path $env:USERPROFILE 'F15-HUD-V6E9-Logs'
$ssh=Join-Path $env:SystemRoot 'System32/OpenSSH/ssh.exe'

function Invoke-F15Remote([string]$Command,[string]$Destination) {
    if (!(Test-Path -LiteralPath $ssh)) {throw 'Install OpenSSH Client via Windows Optional features and use 64-bit PowerShell.'}
    Write-Host 'Compare first SSH fingerprint to your own verified head unit key. Stop if different.'
    $p=New-Object System.Diagnostics.Process
    $p.StartInfo.FileName=$ssh
    $p.StartInfo.Arguments='-T -o ConnectTimeout=8 -o StrictHostKeyChecking=ask -o HostKeyAlgorithms=ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 "' + $Command + '"'
    $p.StartInfo.UseShellExecute=$false
    $p.StartInfo.RedirectStandardOutput=$true
    $stream=$null
    try {
        if ($Destination) {$stream=[IO.File]::Open($Destination,'CreateNew','Write','None')}
        [void]$p.Start()
        if ($stream) {$p.StandardOutput.BaseStream.CopyTo($stream)}
        else {$result=$p.StandardOutput.ReadToEnd()}
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) {throw "SSH failed ($($p.ExitCode)). Check ENET and the message above. Incomplete captures retain .partial."}
        if (!$Destination) {return $result}
    } finally {
        if ($stream) {$stream.Dispose()}
        $p.Dispose()
    }
}
function Save-F15Log($Label) {
    [void][IO.Directory]::CreateDirectory($folder)
    $base=Join-Path $folder ("{0}-{1}-{2}" -f $Label,(Get-Date -Format yyyyMMdd-HHmmss),([guid]::NewGuid().ToString('N').Substring(0,8)))
    Invoke-F15Remote "on -f hu-omap cat /var/iap/rghook.log.prev 2>/dev/null || :; echo; echo '--- CURRENT ---'; on -f hu-omap cat /var/iap/rghook.log" "$base.partial"
    [IO.File]::Move("$base.partial","$base.log")
    Write-Host "Saved $base.log"
    $current=$false
    $n=$h=$r=$l=$j=$s=$g=0
    $last=''
    foreach ($line in [IO.File]::ReadLines("$base.log")) {
        if ($line -eq '--- CURRENT ---') {$current=$true; continue}
        if (!$current -or !$line.StartsWith('V6E9 ')) {continue}
        $n++
        if ($line -match 'HUD .*fkt') {$h++}
        if ($line -match 'RG 0x520') {$r++}
        if ($line -match 'V6E9 lanes [1-9]') {$l++}
        if ($line -match 'junction 1 ') {$j++}
        if ($line.Contains('D3 swap ')) {$s++}
        if ($line.Contains('D3 NMEA ')) {$g++}
        if ($line -match '^V6E9 .*?lost=\d+') {$last=$Matches[0]}
    }
    Write-Host "Current V6E9 lines $n | HUD $h | route $r | swaps $s"
    Write-Host "Lane records $l | junction records $j | NMEA $g"
    Write-Host $last
    if (!$n -or !$h) {Write-Warning 'No current V6E9 HUD traffic. Check debug logging and CarPlay.'}
}
function Invoke-F15Action($Choice) {
    switch ($Choice) {
        'folder' {[void][IO.Directory]::CreateDirectory($folder); Invoke-Item -LiteralPath $folder}
        'check' {
            Invoke-F15Remote "on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu || exit 1; for f in cluster hud_car hud_box debug_log hud_v6a hud_v6c hud_e_lower hud_e7_tilt; do echo -n `$f=; if test -f `$f; then cat `$f; else echo unset; fi; echo; done'"
        }
        'bmw' {Save-F15Log bmw}
        'carplay' {Save-F15Log carplay}
        'tiltlog' {Save-F15Log tilt}
        default {
            $bits=@{auto='000';tilt='001';lower='010';v6c='110'}[$Choice]
            if (!$bits) {throw 'Invalid layout'}
            if ((Read-Host "In Park, type $Choice to change HUD flags or Enter to cancel") -ne $Choice) {return}
            $cmd="on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu && echo $($bits[0]) > hud_v6c && echo $($bits[1]) > hud_e_lower && echo $($bits[2]) > hud_e7_tilt && cat hud_v6c hud_e_lower hud_e7_tilt'"
            $reply=Invoke-F15Remote $cmd
            if (($reply -replace '\s','') -ne $bits) {throw 'Layout unverified. Check settings before driving.'}
            Write-Host "Verified $Choice. Reconnect CarPlay in Park."
        }
    }
}
if ($Action -ne 'menu') {Invoke-F15Action $Action; return}
$actions=@('exit','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','v6c')
while ($true) {
    Write-Host @'

F15 6WA  /  V6E9                 Use in Park
1  Save BMW Navigation    2  Save CarPlay    3  Save tilt test
4  Open logs              5  Check settings
6  Upright automatic            7  Rotation (default)
8  Lower distance         9  V6C geometry    0  Exit
'@
    $key=Read-Host 'Choose'
    if (!$key -or $key -eq '0') {break}
    if ($key -match '^[1-9]$') {
        try {Invoke-F15Action $actions[[int]$key]} catch {Write-Warning $_.Exception.Message}
    }
}
