#requires -Version 5.1
# F15 6WA V6F1. Run in Park. No password storage or automatic uploads.
param([ValidateSet('menu','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','v6c')][string]$Action='menu')
$ErrorActionPreference='Stop'
$folder=Join-Path $env:USERPROFILE 'F15-HUD-V6F1-Logs'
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
    Invoke-F15Remote "echo --- SETTINGS ---; for f in hud_f15_profile hud_car cluster hud_guidance hud_debug debug_log hud_inst hud_layout hud_box hud_text_handles hud_handles hud_street_width hud_street_format hud_street_format_seen safe_mode boot_strikes boot_pending; do echo -n `$f=; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/`$f 2>/dev/null || echo unset; echo; done; echo --- PREVIOUS ---; on -f hu-omap cat /var/iap/rghook.log.prev 2>/dev/null || :; echo; echo '--- CURRENT ---'; on -f hu-omap cat /var/iap/rghook.log" "$base.partial"
    [IO.File]::Move("$base.partial","$base.log")
    Write-Host "Saved $base.log"
    $texts=$formats=$rejects=0
    $cfg=$false
    $current=$false
    $standard=$n=$h=$r=$l=$j=$s=$g=$lanes=$shapes=$bars=$sent=0
    $last=''
    foreach ($line in [IO.File]::ReadLines("$base.log")) {
        if ($line -eq '--- SETTINGS ---') {$cfg=$true;continue}
        if ($line -eq '--- PREVIOUS ---') {$cfg=$false;continue}
        if ($cfg -and $line -match '^(hud_f15_profile|hud_car|safe_mode|boot_strikes)=') {Write-Host $line}
        if ($line -eq '--- CURRENT ---') {$current=$true; continue}
        if (!$current) {continue}
        $msg=$line
        if ($line -match '^V6(E9|F1) ') {
            $n++
            if ($line -match 'V6(E9|F1) lanes [1-9]') {$l++}
            if ($line -match 'junction 1 ') {$j++}
            if ($line.Contains('D3 swap ')) {$s++}
            if ($line.Contains('D3 NMEA ')) {$g++}
            if ($line -match '^V6(E9|F1) start=\d+ ms=\d+ part=\d+ seq=\d+ lost=\d+ ') {
                $last=$Matches[0]
                $msg=$line.Substring($last.Length)
            }
        } elseif ($line -match '^(CarPlayMenu: HUD|RG 0x520|lanes [0-9]+|most:)') {$standard++}
        if ($msg -match '^CarPlayMenu: HUD .*fkt ') {
            $h++
            if ($msg -match '^CarPlayMenu: HUD out .*fkt 210 ') {$texts++}
            if ($msg -match '^CarPlayMenu: HUD out .*fkt 211 ') {$formats++}
            if ($msg -match '^CarPlayMenu: HUD in .*fkt 21[01] op [f9] ') {$rejects++}
            if ($msg -match '^CarPlayMenu: HUD seen .*fkt 21d ') {$shapes++}
            if ($msg -match '^CarPlayMenu: HUD seen .*fkt 227 ') {$bars++}
            if ($msg -match '^CarPlayMenu: HUD out .*fkt 21d ') {$sent++}
        }
        if ($msg -match '^RG 0x520') {$r++}
        if ($msg -match '^lanes [0-9]+[ :]') {$lanes++}
        if ($msg -match '^CarPlayMenu: HUD: (picture box |drawing on HUDTerminal |cluster layout |car type |registry: HUDTerminal |no copies |copies to HUDTerminal |6WB: copies |handles|texts on street |layout probe:|first picture |6WB road icons |6WB street |text format |MOST registration refused|the picture buffer |no answer for the picture buffer |the cluster refused )') {Write-Host $msg}
    }
    Write-Host "Current | standard records $standard | tagged lines $n | HUD $h | route $r | lane messages $lanes"
    Write-Host "External shapes $shapes | bar updates $bars | outgoing shapes $sent"
    Write-Host "Text writes $texts | format writes $formats | text/format refusals $rejects"
    if ($n) {
        Write-Host "Tagged only | swaps $s | active lane records $l | junctions $j | NMEA $g"
        if ($last) {Write-Host $last}
    }
    if (!$n -and !$standard) {Write-Warning 'No recognized current records. Check debug logging and CarPlay.'}
    elseif (!$h) {Write-Warning 'No HUD function messages in the current segment.'}
}
function Invoke-F15Action($Choice) {
    switch ($Choice) {
        'folder' {[void][IO.Directory]::CreateDirectory($folder); Invoke-Item -LiteralPath $folder}
        'check' {
            Invoke-F15Remote "on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu || exit 1; for f in cluster hud_f15_profile hud_car hud_box debug_log hud_v6a hud_v6c hud_e_lower hud_e7_tilt; do echo -n `$f=; if test -f `$f; then cat `$f; else echo unset; fi; echo; done'"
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

F15 MOST / layout tools 6WA only                 Use in Park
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
