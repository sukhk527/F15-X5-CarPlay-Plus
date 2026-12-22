#requires -Version 5.1
# F15 6WA V6F1. Run in Park. No password storage or automatic uploads.
param([ValidateSet('first','firstplan','resume','verify','dryrun','install','rollback','menu','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','v6c')][string]$Action='menu',[switch]$WindshieldOnly)
$ErrorActionPreference='Stop'
$folder=Join-Path $env:USERPROFILE 'F15-HUD-V6F1-Logs'
$ssh=Join-Path $env:SystemRoot 'System32/OpenSSH/ssh.exe'

function Invoke-F15Remote([string]$Command,[string]$Destination,[string]$SendFile) {
    if (!(Test-Path -LiteralPath $ssh)) {throw 'Install OpenSSH Client via Windows Optional features and use 64-bit PowerShell.'}
    Write-Host 'Compare first SSH fingerprint to your own verified head unit key. Stop if different.'
    $p=New-Object System.Diagnostics.Process
    $p.StartInfo.FileName=$ssh
    $p.StartInfo.Arguments='-T -o ConnectTimeout=8 -o StrictHostKeyChecking=ask -o HostKeyAlgorithms=ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 "' + $Command.Replace('"','\"') + '"'
    $p.StartInfo.UseShellExecute=$false
    $p.StartInfo.RedirectStandardOutput=$true
    $p.StartInfo.RedirectStandardInput=[bool]$SendFile
    $stream=$null
    try {
        if ($Destination) {$stream=[IO.File]::Open($Destination,'CreateNew','Write','None')}
        [void]$p.Start()
        if ($SendFile) {
            $infile=[IO.File]::OpenRead($SendFile)
            try {$infile.CopyTo($p.StandardInput.BaseStream)}
            finally {$infile.Dispose();$p.StandardInput.Close()}
        }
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
# Guided setup candidate. First install and upgrade use distinct checks. Windows has no
# ControlMaster. Each phase uses an independent OpenSSH console login.
$settings='/var/opt/hmi/data/rw/carplaymenu'
$plugin='/var/opt/hmi/data/rw/Plugins/CarPlayMenu'
$originals='/var/opt/carplay-advanced-backups/originals'
$archive=Join-Path $env:USERPROFILE 'F15-HUD-Backups'
$expectedHmi='6e2267a592e8b6b8b7c66a70e1f0d4eedced798ddc90866793d82c89a85a3878'
$expectedMm='d3f7c8973feff37d512ba92baf42d40ce8a2626fe38fdf17e7da10db320bb36f'
$payload=@(
    @{Path='Standard/boot.sh';Hash='df25924d9ba87899cf1951294b5d37f5c1f921c7c5dc5d8aac151ac9f8c974e1'}
    @{Path='Standard/restart.sh';Hash='78cb58a0a57240b4b2b53f6553c36fececb9d5710569e6e8141d74c2cc40d14a'}
    @{Path='Standard/librghook-most.so';Hash='1b82ad7dae0e27bf347c5755db5c368dade5d0ad62f3857a7b14e6b5dcdb7b49'}
    @{Path='carplay-advanced.sh';Hash='56f2a593d38e4dd4c70497e0f3798d3d563d2d92116440355ff4ab690c0388bc'}
    @{Path='V6F1/CarPlayMenu-hud.xml';Hash='6f693a3d369bca613d91f33407d01ed88832e00153184754142fdcac61d6c84e'}
    @{Path='V6F1/CarPlayMenu.manifest';Hash='b9d9efc471b7ccd81043dc34a0a27d83e2a9493727f2f849f5a30dfb4833e4f0'}
    @{Path='V6F1/CarPlayMenu_ALL_Images.zip';Hash='b5dd88877cfa1d7858c02537d835fb6f804285d731bee17c739df407dcaa89fd'}
    @{Path='V6F1/CarPlayMenu_ALL_Texts.zip';Hash='06e81019fcf30ccab1ca2782d4fcf12807259c473872183a52cb626c9f165f79'}
    @{Path='V6F1/boot.sh';Hash='10eea42fad86167d9feff34361ddb0cc92f78f87f1799670f71ddba48f8336f0'}
    @{Path='V6F1/libCarPlayMenu-hud.so';Hash='5806c586208026ec3c3ce490f7062956ffde60b2d0a729b25ef7adf0d38af9be'}
    @{Path='V6F1/libcpprobe.so';Hash='82c426676b5f7ea949214905f756dc8615bb3638ba0e89e6b4ba94d2646f581f'}
    @{Path='V6F1/libcpreboot.so';Hash='e850c18e81fd982800a4400f0482a43ef3d4b512752e1e46241c37b5e4d93dbe'}
    @{Path='V6F1/librghook-both.so';Hash='5bfbdbb55bafe161e2adde73a779a0fb643e8377f17144e29c4a84770fed2b07'}
    @{Path='V6F1/librghook-kombi.so';Hash='f2c425ab6ef9f8fe0d482c9843a8fb18f339ff3dd34e7262c9425fb7eff93fca'}
    @{Path='V6F1/librghook-most.so';Hash='f55adbd82d44a508f1b06866ffae80927afbbbb5cc6bab7440e6bd590c1280f2'}
    @{Path='V6F1/librghook.so';Hash='1815b074a305973b66ffbcfafb04392653325daa9f782b1257e9579c0058159f'}
    @{Path='V6F1/restart.sh';Hash='ae4865b801eb3cdfae74c5a9d947bd8f4a8fa7dda2800bc267f16c275f5b6d5a'}
    @{Path='V6E9/CarPlayMenu-hud.xml';Hash='6f693a3d369bca613d91f33407d01ed88832e00153184754142fdcac61d6c84e'}
    @{Path='V6E9/CarPlayMenu.manifest';Hash='b9d9efc471b7ccd81043dc34a0a27d83e2a9493727f2f849f5a30dfb4833e4f0'}
    @{Path='V6E9/CarPlayMenu_ALL_Images.zip';Hash='b5dd88877cfa1d7858c02537d835fb6f804285d731bee17c739df407dcaa89fd'}
    @{Path='V6E9/CarPlayMenu_ALL_Texts.zip';Hash='06e81019fcf30ccab1ca2782d4fcf12807259c473872183a52cb626c9f165f79'}
    @{Path='V6E9/boot.sh';Hash='10eea42fad86167d9feff34361ddb0cc92f78f87f1799670f71ddba48f8336f0'}
    @{Path='V6E9/libCarPlayMenu-hud.so';Hash='5806c586208026ec3c3ce490f7062956ffde60b2d0a729b25ef7adf0d38af9be'}
    @{Path='V6E9/libcpprobe.so';Hash='82c426676b5f7ea949214905f756dc8615bb3638ba0e89e6b4ba94d2646f581f'}
    @{Path='V6E9/libcpreboot.so';Hash='e850c18e81fd982800a4400f0482a43ef3d4b512752e1e46241c37b5e4d93dbe'}
    @{Path='V6E9/librghook-both.so';Hash='5bfbdbb55bafe161e2adde73a779a0fb643e8377f17144e29c4a84770fed2b07'}
    @{Path='V6E9/librghook-kombi.so';Hash='f2c425ab6ef9f8fe0d482c9843a8fb18f339ff3dd34e7262c9425fb7eff93fca'}
    @{Path='V6E9/librghook-most.so';Hash='17d20ef922fb4fef727d5fa71abd6021de9a1e7a19fa2601f0e08c81fff24aea'}
    @{Path='V6E9/librghook.so';Hash='1815b074a305973b66ffbcfafb04392653325daa9f782b1257e9579c0058159f'}
    @{Path='V6E9/restart.sh';Hash='ae4865b801eb3cdfae74c5a9d947bd8f4a8fa7dda2800bc267f16c275f5b6d5a'}
)
function Get-F15Digest($Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Test-F15Files {
    foreach ($item in $payload) {
        if ((Get-F15Digest (Join-Path $PSScriptRoot $item.Path)) -ne $item.Hash) {throw "Invalid file $($item.Path)"}
    }
    Write-Host "Verified $($payload.Count) local files for standard MOST, V6F1 and V6E9."
}
function Invoke-F15Node([string]$Code,[string]$OutFile,[string]$SendFile) {
    if ($Code.Contains("'")) {throw 'Invalid shell quoting'}
    Invoke-F15Remote "on -f hu-omap /bin/ksh -c '$Code'" $OutFile $SendFile
}
# Parse sized records without decoding file bytes. Never use host paths as
# local filenames. The manifest maps the numbered files to their origins.
function Read-F15Snapshot($Dir) {
    $raw=Join-Path $Dir 'snapshot.partial'
    $file=[IO.File]::OpenRead($raw)
    $index=@{}
    $buf=New-Object byte[] 65536
    try {
        while ($true) {
            $line=''
            do {
                $c=$file.ReadByte()
                if ($c -lt 0 -or $line.Length -gt 1024){throw 'Truncated snapshot header'}
                if ($c -ne 10) {$line += [char]$c}
            } while ($c -ne 10)
            if ($line -eq 'F15-END') {break}
            if ($line -notmatch '^F15 +([0-9]+) +(/[a-zA-Z0-9_./+ -]+)$') {throw "Unexpected snapshot header $line"}
            $remain=[long]$Matches[1]
            $name=$Matches[2]
            if ($remain -gt 200MB -or $index.ContainsKey($name)){throw 'Invalid snapshot record'}
            $leaf=('{0:D4}.bin' -f $index.Count)
            $dest=Join-Path $Dir $leaf
            $stream=[IO.File]::Open($dest,'CreateNew','Write')
            try {
                while ($remain -gt 0) {
                    $n=$file.Read($buf,0,[int][Math]::Min([long]65536,$remain))
                    if (!$n){throw 'Short snapshot transfer'}
                    $stream.Write($buf,0,$n)
                    $remain-=$n
                }
            } finally {$stream.Dispose()}
            $index[$name]=$dest
            "$leaf $(Get-F15Digest $dest) $name" | Add-Content -LiteralPath (Join-Path $Dir 'manifest.txt') -Encoding UTF8
        }
        if ($file.Position -ne $file.Length){throw 'Unexpected trailing data'}
    } finally {$file.Dispose()}
    [IO.File]::Delete($raw)
    return $index
}
function Backup-F15($Dir) {
    if($Action -in @('first','firstplan','resume')){
        $stock='/opt/conn/bin/carplay/mm-ipod'
        $pre=@'
set -e
emit() { size=$(wc -c < "$1") || exit 21; echo F15 $size "$1"; cat "$1" || exit 22; }
h=/opt/hmi/bin/zipped/HmiMain3D
if [ ! -f "$h" ]; then h=/opt/hmi/bin/HmiMain3D; fi
emit "$h"
emit /bin/start_screen.sh
'@
        if($Action -eq 'resume'){
            $pre+=[char]10+@'
emit /var/opt/carplay-advanced-backups/originals/mm-ipod
emit /var/opt/hmi/data/rw/Plugins/CarPlayMenu/librghook.so
'@
        }else{
            $pre+=[char]10+@'
for f in /var/opt/hmi/data/rw/Plugins/CarPlayMenu /var/opt/hmi/data/rw/carplaymenu /var/opt/carplay-advanced-backups/originals /fs/sda1/opt/hmi/data/ID5/Plugins/CarPlayMenu /fs/sda1/opt/hmi/data/ID5/carplaymenu
do
 if [ -e "$f" ] || [ -L "$f" ]; then echo "Prior installation detected. Use Upgrade or review backups." >&2; exit 41; fi
done
[ -f /opt/conn/bin/carplay/mm-ipod ] && [ ! -L /opt/conn/bin/carplay/mm-ipod ] || exit 42
emit /opt/conn/bin/carplay/mm-ipod
'@
        }
        $pre+=[char]10+'echo F15-END'
        Invoke-F15Node ($pre -replace '\r','') (Join-Path $Dir 'snapshot.partial')
        $idx=Read-F15Snapshot $Dir
        $h='/opt/hmi/bin/zipped/HmiMain3D'
        if(!$idx[$h]){$h='/opt/hmi/bin/HmiMain3D'}
        if((Get-F15Digest $idx[$h]) -ne $expectedHmi){throw 'Unsupported HMI. First install requires the reference iDrive 6 2403A firmware.'}
        [IO.File]::Delete($idx[$h])
        $boot=$idx['/bin/start_screen.sh']
        if(!(Get-Item -LiteralPath $boot).Length){throw 'Missing boot script'}
        if($Action -eq 'resume'){
            $stock="$originals/mm-ipod"
            if((Get-F15Digest $idx["$plugin/librghook.so"]) -ne (Get-F15Digest (Join-Path $PSScriptRoot $script:renderer))){throw 'Installed library mismatch'}
        }elseif([IO.File]::ReadAllText($boot) -match 'CarPlayMenu|CPM_BOOT'){throw 'Existing hook found. Stop and review.'}
        if((Get-F15Digest $idx[$stock]) -ne $expectedMm){throw 'Unrecognized original mm-ipod. Stopping.'}
        Write-Host "Verified firmware and snapshot in $Dir"
        return
    }
    Write-Host "Reading firmware identity and saving local snapshot in $Dir"
    $code=@'
set -e
emit() { size=$(wc -c < "$1") || exit 21; echo F15 $size "$1"; cat "$1" || exit 22; }
walk() { for f in "$1"/*; do if [ -d "$f" ] && [ ! -L "$f" ]; then walk "$f"; elif [ -f "$f" ]; then emit "$f"; fi; done; }
h=/opt/hmi/bin/zipped/HmiMain3D
if [ ! -f "$h" ]; then h=/opt/hmi/bin/HmiMain3D; fi
emit "$h"
emit /bin/start_screen.sh
walk /var/opt/hmi/data/rw/Plugins/CarPlayMenu
walk /var/opt/hmi/data/rw/carplaymenu
walk /var/opt/carplay-advanced-backups/originals
echo F15-END
'@
    Invoke-F15Node ($code -replace '\r','') (Join-Path $Dir 'snapshot.partial')
    $idx=Read-F15Snapshot $Dir
    $h='/opt/hmi/bin/zipped/HmiMain3D'
    if (!$idx[$h]){$h='/opt/hmi/bin/HmiMain3D'}
    foreach ($path in @($h,'/bin/start_screen.sh',"$settings/bin/mm-ipod","$originals/mm-ipod","$plugin/hud_only","$plugin/librghook.so","$settings/cluster")){
        if (!$idx[$path] -or !(Get-Item -LiteralPath $idx[$path]).Length){throw "Missing backup or required file $path"}
    }
    if ((Get-F15Digest $idx[$h]) -ne $expectedHmi){throw 'Unexpected head unit firmware. Stop.'}
    [IO.File]::Delete($idx[$h])
    foreach ($path in @("$settings/bin/mm-ipod","$originals/mm-ipod")){
        if ((Get-F15Digest $idx[$path]) -ne $expectedMm){throw "Unexpected mm-ipod at $path"}
    }
    if ([IO.File]::ReadAllText($idx["$settings/cluster"]).Trim() -ne 'most'){throw 'Expected MOST'}
    Write-Host 'Verified iDrive 6 firmware and MOST. Profile settings checked during dry run.'

}
function Install-F15([string]$Version,[bool]$Apply) {
    Test-F15Files
    if (!(Test-Path -LiteralPath $ssh)){throw 'Windows OpenSSH Client is required.'}
    $id=[guid]::NewGuid().ToString('N').Substring(0,12)
    $dir=Join-Path $archive ("{0}-{1}-{2}" -f (Get-Date -Format yyyyMMdd-HHmmss),$Version,$id)
    [void][IO.Directory]::CreateDirectory($dir)
    Backup-F15 $dir
    $stage="/fs/sda1/opt/f15-$id"
    $upload=Join-Path $dir 'bundle.tmp'
    $copy=Join-Path $dir 'readback.tmp'
    $parts=@($payload | Where-Object { $_.Path -like "$Version/*" -or $_.Path -eq 'carplay-advanced.sh' })
    if ($script:profile -notin @('6wa','6wa_nohud')){
        $parts=@($parts | Where-Object {$_.Path -notmatch '/(librghook-most\.so|boot\.sh|restart\.sh)$'}) + @($payload | Where-Object {$_.Path -like 'Standard/*'})
    }
    if ($parts.Count -ne 14){throw 'Wrong HUD payload count'}
    $pack=[IO.File]::Open($upload,'CreateNew','Write')
    $spec=@()
    $hash=[Security.Cryptography.SHA256]::Create()
    try {
        foreach ($part in $parts) {
            $bytes=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $part.Path))
            if ([BitConverter]::ToString($hash.ComputeHash($bytes)).Replace('-','') -ne $part.Hash){throw 'File changed during packaging'}
            $leaf=Split-Path -Leaf $part.Path
            if ($leaf -ne 'carplay-advanced.sh') {$leaf="CarPlayMenu/$leaf"}
            $blocks=[Math]::Floor($bytes.Length/4096)
            $tail=$bytes.Length%4096
            $start=$pack.Position/4096
            $spec+="$leaf $start $blocks $tail"
            $pack.Write($bytes,0,$bytes.Length)
            if ($tail){$pad=New-Object byte[] (4096-$tail);$pack.Write($pad,0,$pad.Length)}
        }
    } finally {$pack.Dispose();$hash.Dispose()}
    # Split a regular file rather than relying on full block reads from SSH.
    $split=@'
set -e
umask 077
mkdir STAGE
cd STAGE
mkdir CarPlayMenu
cat > bundle
unpack() {
  dd if=bundle bs=4096 skip=$2 count=$3 > "$1" 2>/dev/null
  if [ "$4" -gt 0 ]; then
    dd if=bundle bs=4096 skip=$(($2+$3)) count=1 2>/dev/null | dd bs=1 count=$4 >> "$1" 2>/dev/null
  fi
  cat "$1"
}
'@
    $split=$split.Replace('STAGE',$stage) + [char]10 + (($spec | ForEach-Object {"unpack $_"}) -join [char]10) + [char]10 + 'rm bundle'
    Write-Host "Staging $Version in $stage and comparing every byte."
    Invoke-F15Node ($split -replace '\r','') $copy $upload
    $read=[IO.File]::OpenRead($copy)
    try {
        foreach ($part in $parts) {
            $path=Join-Path $PSScriptRoot $part.Path
            $length=(Get-Item -LiteralPath $path).Length
            $chunk=New-Object byte[] $length
            $offset=0
            while ($offset -lt $length){
                $n=$read.Read($chunk,$offset,($length-$offset))
                if (!$n){throw 'Incomplete upload readback'}
                $offset+=$n
            }
            $sha=[Security.Cryptography.SHA256]::Create()
            try {
                if ([BitConverter]::ToString($sha.ComputeHash($chunk)).Replace('-','') -ne $part.Hash){throw "Transfer mismatch $path"}
            } finally {$sha.Dispose()}
        }
        if ($read.Position -ne $read.Length){throw 'Unexpected upload data'}
    } finally {$read.Dispose()}
    [IO.File]::Delete($upload)
    [IO.File]::Delete($copy)
    $run="/bin/sh $stage/carplay-advanced.sh install --payload $stage/CarPlayMenu --kind id6 --mode hud --cluster most --f15-profile $script:profile"
    $cleanup="rm -rf $stage"
    $dry=Join-Path $dir 'dry-run.log'
    $finish='exit $rc'
    if (!$Apply){$finish="$cleanup; "+$finish}
    Write-Host 'Running the original on-unit dry run.'
    Invoke-F15Node ($run+' --dry-run </dev/null 2>&1; rc=$?; '+$finish) $dry
    $plan=[IO.File]::ReadAllText($dry)
    Write-Host $plan
    if (!$plan.Contains("F15 profile $script:profile ") -or !$plan.Contains('DRY RUN: all checks passed.') -or !$plan.Contains('librghook-most.so')){throw 'Dry run did not confirm MOST and success'}
    if (!$Apply){return}
    if ((Read-Host "Park, stable power, CarPlay disconnected, no xDrive coding in progress. Type YES to install $script:profile") -ine 'YES') {
        Write-Host 'Cancelled. Cleaning up staged files.'
        Invoke-F15Node $cleanup
        return
    }
    $report=Join-Path $dir 'install.log'
    Write-Host "Installing $Version. Keep power and ENET connected. Report at $report"
    Invoke-F15Node ($run+' </dev/null 2>&1; rc=$?; '+$cleanup+'; exit $rc') $report
    $result=[IO.File]::ReadAllText($report)
    Write-Host $result
    if (!$result.Contains('SUCCESS: install completed. Previous files:')){throw 'Installation unconfirmed. Inspect install.log before retrying.'}
    Write-Host 'Installer reported success. Reading installed library and cluster setting.'
    $actual=Join-Path $dir 'installed.so'
    Invoke-F15Node ('cd '+$settings+' && [ "$(cat cluster)" = most ] && cat '+$plugin+'/librghook.so') $actual
    $wanted=($parts | Where-Object {$_.Path -like '*/librghook-most.so'}).Hash
    if ((Get-F15Digest $actual) -ne $wanted){throw 'Installed library differs. Do not drive using this guidance.'}
    Set-FirstCalibration
    Write-Host "Verified $script:profile on disk. Reconnect CarPlay and check guidance while parked."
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
function Set-FirstCalibration {
    Write-Host 'Installation complete. Checking calibration. If interrupted, use Resume.'
    $cmd=@'
set -e
cd /var/opt/hmi/data/rw/carplaymenu
[ "$(cat cluster)" = most ] && [ "$(cat hud_guidance)" = 1 ] && [ -f ../Plugins/CarPlayMenu/hud_only ] || exit 61
case "$profile" in
  base) car=auto ;;
  6wa_nohud|base_hud) car=6wa ;;
  6wa|6wb|6wb_hud|hud_only) car=$profile ;;
  *) exit 62 ;;
esac
for f in hud_f15_profile hud_car hud_box; do
  [ ! -L "$f" ] || exit 62
  if [ -e "$f" ]; then [ -f "$f" ] || exit 62; fi
done
[ "$(cat hud_f15_profile)" = "$profile" ] || exit 63
if [ -f hud_car ]; then [ "$(cat hud_car)" = "$car" ] || exit 63; fi
if [ -f hud_box ]; then
  { [ "$profile" = 6wa ] || [ "$profile" = 6wa_nohud ]; } && [ "$(cat hud_box)" = "40 20 140 120" ] || exit 64
fi
set -C
if [ ! -f hud_car ]; then echo "$car" > hud_car; fi
if { [ "$profile" = 6wa ] || [ "$profile" = 6wa_nohud ]; }; then
  if [ ! -f hud_box ]; then echo 40 20 140 120 > hud_box; fi
  [ "$(cat hud_box)" = "40 20 140 120" ] || exit 65
fi
[ "$(cat hud_car)" = "$car" ] || exit 65
echo PROFILE-OK
'@
    $reply=Invoke-F15Node ("profile=$script:profile`n" + ($cmd -replace '\r',''))
    if($reply.Trim() -ne 'PROFILE-OK'){throw 'Check calibration before reconnecting.'}
    Write-Host "Verified MOST / $script:profile. Reconnect and check in Park."
}
function Invoke-F15Action($Choice) {
    if($Choice -in @('first','firstplan','resume','install','dryrun','rollback')){
        Write-Host 'F15 in Park, stable power, ENET, no coding, CarPlay disconnected.'
        Write-Host 'Only 6WA + HUD road tested. Base requires a compatible MOST navigation display.'
        $equipment=Read-Host 'Which instrument cluster is installed?  1 Base   2 6WA   3 6WB   (Enter cancels)'
        if($equipment -notmatch '^[123]$'){return}
        $windshield=Read-Host 'Is a factory windshield HUD installed, even if switched off?  1 Yes   2 No'
        if($windshield -notmatch '^[12]$'){return}
        $profiles=@{'1-1'='base_hud';'1-2'='base';'2-1'='6wa';'2-2'='6wa_nohud';'3-1'='6wb_hud';'3-2'='6wb'}
        $script:profile=$profiles["$equipment-$windshield"]
        if($WindshieldOnly){
            if($script:profile -ne '6wb_hud'){throw 'Requires 6WB with factory HUD.'}
            $script:profile='hud_only'
        }
        $script:renderer='V6F1/librghook-most.so'
        if($script:profile -notin @('6wa','6wa_nohud')){
            if($Choice -eq 'rollback'){throw 'Prior custom build is 6WA only'}
            $script:renderer='Standard/librghook-most.so'
        }
        Write-Host "Selected $script:profile"
    }
    switch ($Choice) {
        'firstplan' {Install-F15 V6F1 $false}
        'first' {Install-F15 V6F1 $true}
        'resume' {
            Test-F15Files
            $dir=Join-Path $archive ([guid]::NewGuid().ToString())
            [void][IO.Directory]::CreateDirectory($dir)
            Backup-F15 $dir
            if((Read-Host 'Type RESUME to fill missing profile calibration only') -ceq 'RESUME'){Set-FirstCalibration}
        }
        'verify' {Test-F15Files}
        'dryrun' {Install-F15 V6F1 $false}
        'install' {Install-F15 V6F1 $true}
        'rollback' {Install-F15 V6E9 $true}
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
$actions=@('exit','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','v6c','verify','dryrun','install','rollback')
while ($true) {
    Write-Host @'

F15 MOST / custom tools 6WA only                 Use in Park
1  Save BMW Navigation    2  Save CarPlay    3  Save tilt test
4  Open logs              5  Check settings
6  Upright automatic            7  Rotation (default)
8  Lower distance         9  V6C geometry    0  Exit
10 Verify package         11 Dry run
12 Upgrade MOST           13 V6E9 (6WA)
'@
    $key=Read-Host 'Choose'
    if (!$key -or $key -eq '0') {break}
    if ($key -match '^([1-9]|1[0-3])$') {
        try {Invoke-F15Action $actions[[int]$key]} catch {Write-Warning $_.Exception.Message}
    }
}
