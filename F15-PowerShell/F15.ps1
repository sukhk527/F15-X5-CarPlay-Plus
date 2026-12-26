#requires -Version 5.1
# F15 6WA Current. Run in Park. No password storage or automatic uploads.
param([ValidateSet('fsc','safe','first','firstplan','resume','verify','dryrun','install','rollback','menu','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','legacy')][string]$Action='menu',[switch]$WindshieldOnly,[switch]$GuardUpgrade)
$ErrorActionPreference='Stop'
$folder=Join-Path $env:USERPROFILE 'F15-HUD-Logs'
$ssh=Join-Path $env:SystemRoot 'System32/OpenSSH/ssh.exe'

function Get-F15Binding {
    # Windows only. Offline verification never opens an adapter.
    if ($env:OS -ne 'Windows_NT') {return ''}
    $wired=@(Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' -and ($_.ifType -eq 6 -or $_.Name -like 'Ethernet*' -or $_.MediaType -eq '802.3') })
    $ips=@(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
        $_.InterfaceIndex -in $wired.ifIndex -and $_.AddressState -eq 'Preferred' -and
        $_.IPAddress -match '^169\.254\.\d{1,3}\.\d{1,3}$' -and $_.IPAddress -ne '169.254.199.99'
    })
    if (!$ips.Count) {throw 'No active ENET Ethernet address. Check cable and ignition, wait for a 169.254 address and retry.'}
    if (!$script:enetSource) {
        $index=0
        if ($ips.Count -gt 1) {
            for ($i=0;$i -lt $ips.Count;$i++) { Write-Host "$($i+1)  $($ips[$i].InterfaceAlias)  $($ips[$i].IPAddress)" }
            $pick=Read-Host 'Select the ENET adapter number, or Enter to cancel'
            if ($pick -notmatch '^[1-9][0-9]?$' -or [int]$pick -gt $ips.Count) {throw 'No adapter selected'}
            $index=[int]$pick-1
        }
        $script:enetSource=$ips[$index].IPAddress
    }
    if ($script:enetSource -notin $ips.IPAddress) {throw 'ENET address changed. Stop and check the cable.'}
    Write-Host "ENET source $script:enetSource -> 169.254.199.99"
    return "-b $script:enetSource "
}

# One non-PTY shell per guided operation. Binary staging needs its own stdin.
function Invoke-SetupChannel($Command,$Destination) {
    if (!$script:channel) {
        Write-Host 'Check the SSH fingerprint against your own head unit. Stop if different.'
        $p=New-Object System.Diagnostics.Process
        $p.StartInfo.FileName=$ssh
        $p.StartInfo.Arguments=(Get-F15Binding) + '-T -o ConnectTimeout=10 -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o StrictHostKeyChecking=ask -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 /bin/ksh -s'
        $p.StartInfo.UseShellExecute=$false
        $p.StartInfo.RedirectStandardOutput=$true
        $p.StartInfo.RedirectStandardInput=$true
        [void]$p.Start()
        $script:channel=$p
    }
    $p=$script:channel
    $tag='F15_'+[guid]::NewGuid().ToString('N')+'_'
    $sink=if($Destination){[IO.File]::Open($Destination,'CreateNew','Write','None')}else{New-Object IO.MemoryStream}
    try {
        # QNX lacks printf. Preserve the three-digit trailer using shell builtins.
        $packet="(`n$Command`n) </dev/null`nrc=`$?`ncase `$rc in ?) rc=00`$rc ;; ??) rc=0`$rc ;; esac`necho ${tag}`$rc || exit 99`n"
        $bytes=[Text.Encoding]::UTF8.GetBytes($packet.Replace("`r",''))
        $inputStream=$p.StandardInput.BaseStream
        $inputStream.Write($bytes,0,$bytes.Length)
        $inputStream.Flush()
        # Latin-1 gives a one-to-one byte index. Retain the possible split trailer.
        $enc=[Text.Encoding]::GetEncoding(28591)
        $buf=New-Object byte[] 65536
        $carry=0
        while($true){
            $n=$p.StandardOutput.BaseStream.Read($buf,$carry,$buf.Length-$carry)
            if(!$n){throw 'SSH closed unexpectedly. Inspect backups and status before retrying.'}
            $total=$carry+$n
            $chunk=$enc.GetString($buf,0,$total)
            $pos=$chunk.IndexOf($tag,[StringComparison]::Ordinal)
            if($pos -ge 0 -and $total -ge $pos+$tag.Length+4){
                $tail=$chunk.Substring($pos+$tag.Length)
                if($tail -notmatch '^([0-9]{3})\n\z'){throw 'Invalid SSH response boundary'}
                $sink.Write($buf,0,$pos)
                if([int]$Matches[1] -ne 0){throw "Remote operation failed ($($Matches[1])). Review the error above and preserve backups."}
                if(!$Destination){return [Text.Encoding]::UTF8.GetString($sink.ToArray())}
                return
            }
            $carry=[Math]::Min($total,$tag.Length+3)
            $sink.Write($buf,0,$total-$carry)
            [Array]::Copy($buf,$total-$carry,$buf,0,$carry)
        }
    } finally {$sink.Dispose()}
}
function Close-SetupChannel {
    if($script:channel){
        $p=$script:channel
        $script:channel=$null
        try {$p.StandardInput.Close(); if(!$p.WaitForExit(5000)){$p.Kill()}} finally {$p.Dispose()}
    }
}
function Invoke-F15Remote([string]$Command,[string]$Destination,[string]$SendFile) {
    if (!(Test-Path -LiteralPath $ssh)) {throw 'Install OpenSSH Client via Windows Optional features and use 64-bit PowerShell.'}
    if($script:reuse -and !$SendFile){return Invoke-SetupChannel $Command $Destination}
    if($script:reuse){Write-Host 'Separate SSH login for binary upload.'}
    Write-Host 'Compare first SSH fingerprint to your own verified head unit key. Stop if different.'
    $p=New-Object System.Diagnostics.Process
    $p.StartInfo.FileName=$ssh
    $p.StartInfo.Arguments=(Get-F15Binding) + '-T -o ConnectTimeout=10 -o StrictHostKeyChecking=ask -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 "' + $Command.Replace('"','\"') + '"'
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
# ControlMaster. Staging uses an independent OpenSSH login.
$settings='/var/opt/hmi/data/rw/carplaymenu'
$plugin='/var/opt/hmi/data/rw/Plugins/CarPlayMenu'
$originals='/var/opt/carplay-advanced-backups/originals'
$archive=Join-Path $env:USERPROFILE 'F15-HUD-Backups'
$expectedHmi='6e2267a592e8b6b8b7c66a70e1f0d4eedced798ddc90866793d82c89a85a3878'
$expectedMm='d3f7c8973feff37d512ba92baf42d40ce8a2626fe38fdf17e7da10db320bb36f'
$payload=@(
    @{Path='fsc-read.txt';Hash='3ceb84543befc89527087e5d8575ee8dc2009e740b456699e6047f55bf00e157'}
    @{Path='guard.sh';Hash='7523d13e3be0bcc3dfbd9842bbf574f379531e59ea344e249d39c52530237a38'}
    @{Path='Standard/boot.sh';Hash='c26a01e7e73569982c82b9cc0d12e81565e64a3ff8edc25fa6ecafcfe4ef08f9'}
    @{Path='Standard/restart.sh';Hash='78cb58a0a57240b4b2b53f6553c36fececb9d5710569e6e8141d74c2cc40d14a'}
    @{Path='Standard/librghook-most.so';Hash='1b82ad7dae0e27bf347c5755db5c368dade5d0ad62f3857a7b14e6b5dcdb7b49'}
    @{Path='carplay-advanced.sh';Hash='6f199838d487aa46e2585c85ffabcf661cc00c9253889bbe82d4d80521d69746'}
    @{Path='Current/CarPlayMenu-hud.xml';Hash='6f693a3d369bca613d91f33407d01ed88832e00153184754142fdcac61d6c84e'}
    @{Path='Current/CarPlayMenu.manifest';Hash='b9d9efc471b7ccd81043dc34a0a27d83e2a9493727f2f849f5a30dfb4833e4f0'}
    @{Path='Current/CarPlayMenu_ALL_Images.zip';Hash='b5dd88877cfa1d7858c02537d835fb6f804285d731bee17c739df407dcaa89fd'}
    @{Path='Current/CarPlayMenu_ALL_Texts.zip';Hash='06e81019fcf30ccab1ca2782d4fcf12807259c473872183a52cb626c9f165f79'}
    @{Path='Current/boot.sh';Hash='c26a01e7e73569982c82b9cc0d12e81565e64a3ff8edc25fa6ecafcfe4ef08f9'}
    @{Path='Current/libCarPlayMenu-hud.so';Hash='5806c586208026ec3c3ce490f7062956ffde60b2d0a729b25ef7adf0d38af9be'}
    @{Path='Current/libcpprobe.so';Hash='82c426676b5f7ea949214905f756dc8615bb3638ba0e89e6b4ba94d2646f581f'}
    @{Path='Current/libcpreboot.so';Hash='e850c18e81fd982800a4400f0482a43ef3d4b512752e1e46241c37b5e4d93dbe'}
    @{Path='Current/librghook-both.so';Hash='5bfbdbb55bafe161e2adde73a779a0fb643e8377f17144e29c4a84770fed2b07'}
    @{Path='Current/librghook-kombi.so';Hash='f2c425ab6ef9f8fe0d482c9843a8fb18f339ff3dd34e7262c9425fb7eff93fca'}
    @{Path='Current/librghook-most.so';Hash='f55adbd82d44a508f1b06866ffae80927afbbbb5cc6bab7440e6bd590c1280f2'}
    @{Path='Current/librghook.so';Hash='1815b074a305973b66ffbcfafb04392653325daa9f782b1257e9579c0058159f'}
    @{Path='Current/restart.sh';Hash='78cb58a0a57240b4b2b53f6553c36fececb9d5710569e6e8141d74c2cc40d14a'}
    @{Path='Previous/CarPlayMenu-hud.xml';Hash='6f693a3d369bca613d91f33407d01ed88832e00153184754142fdcac61d6c84e'}
    @{Path='Previous/CarPlayMenu.manifest';Hash='b9d9efc471b7ccd81043dc34a0a27d83e2a9493727f2f849f5a30dfb4833e4f0'}
    @{Path='Previous/CarPlayMenu_ALL_Images.zip';Hash='b5dd88877cfa1d7858c02537d835fb6f804285d731bee17c739df407dcaa89fd'}
    @{Path='Previous/CarPlayMenu_ALL_Texts.zip';Hash='06e81019fcf30ccab1ca2782d4fcf12807259c473872183a52cb626c9f165f79'}
    @{Path='Previous/boot.sh';Hash='c26a01e7e73569982c82b9cc0d12e81565e64a3ff8edc25fa6ecafcfe4ef08f9'}
    @{Path='Previous/libCarPlayMenu-hud.so';Hash='5806c586208026ec3c3ce490f7062956ffde60b2d0a729b25ef7adf0d38af9be'}
    @{Path='Previous/libcpprobe.so';Hash='82c426676b5f7ea949214905f756dc8615bb3638ba0e89e6b4ba94d2646f581f'}
    @{Path='Previous/libcpreboot.so';Hash='e850c18e81fd982800a4400f0482a43ef3d4b512752e1e46241c37b5e4d93dbe'}
    @{Path='Previous/librghook-both.so';Hash='5bfbdbb55bafe161e2adde73a779a0fb643e8377f17144e29c4a84770fed2b07'}
    @{Path='Previous/librghook-kombi.so';Hash='f2c425ab6ef9f8fe0d482c9843a8fb18f339ff3dd34e7262c9425fb7eff93fca'}
    @{Path='Previous/librghook-most.so';Hash='17d20ef922fb4fef727d5fa71abd6021de9a1e7a19fa2601f0e08c81fff24aea'}
    @{Path='Previous/librghook.so';Hash='1815b074a305973b66ffbcfafb04392653325daa9f782b1257e9579c0058159f'}
    @{Path='Previous/restart.sh';Hash='78cb58a0a57240b4b2b53f6553c36fececb9d5710569e6e8141d74c2cc40d14a'}
)
function Get-F15Digest($Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Test-F15Files {
    foreach ($item in $payload) {
        if ((Get-F15Digest (Join-Path $PSScriptRoot $item.Path)) -ne $item.Hash) {throw "Invalid file $($item.Path)"}
    }
    Write-Host "Verified $($payload.Count) local files for standard MOST, Current and Previous."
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
    if($Action -in @('install','dryrun')){
        if($idx.ContainsKey("$settings/safe_mode")){throw 'Safe mode active. Stop and retain backups.'}
        $known=@($payload | Where-Object {$_.Path -eq $script:renderer} | ForEach-Object {$_.Hash})
        if($script:profile -in @('6wa','6wa_nohud')){$known+=($payload | Where-Object {$_.Path -eq 'Previous/librghook-most.so'}).Hash}
        if((Get-F15Digest $idx["$plugin/librghook.so"]) -notin $known){throw 'Unrecognized renderer for this profile. Stop.'}
        $marker="$settings/hud_f15_profile"
        if($idx.ContainsKey($marker)){
            $saved=[IO.File]::ReadAllText($idx[$marker]).Trim()
            if($saved -ceq '6wa' -and $script:profile -ceq '6wa_nohud'){
                if((Get-F15Digest $idx["$plugin/librghook.so"]) -ne ($payload | Where-Object {$_.Path -eq $script:renderer}).Hash){throw 'Profile correction requires the matching 6WA renderer.'}
                Write-Host 'Checking existing 6WA calibration for a vehicle without windshield HUD.'
            }elseif($saved -cne $script:profile){throw 'Profile mismatch. Stop.'}
        }elseif($script:profile -ne '6wa'){throw 'Missing equipment profile. Review backups.'}
        if($script:profile -in @('6wa','6wa_nohud')){
            foreach($key in @('hud_car','hud_box')){
                $path="$settings/$key"
                $expected=if($key -eq 'hud_box'){'40 20 140 120'}else{'6wa'}
                if(!$idx[$path] -or [IO.File]::ReadAllText($idx[$path]).Trim() -cne $expected){throw "Unexpected $key. Stop."}
            }
        }
        if([IO.File]::ReadAllText($idx['/bin/start_screen.sh']) -notmatch 'CarPlayMenu/boot[.]sh|CPM_BOOT'){throw 'Missing startup hook. Stop.'}
        if(!$idx["$plugin/boot.sh"] -or !$idx["$plugin/restart.sh"]){throw 'Missing installed startup scripts. Stop.'}
        Write-Host 'Existing renderer and equipment checks passed.'
    }
    Write-Host 'Verified iDrive 6 firmware and MOST. Profile settings checked during dry run.'

}
function Save-F15Fsc {
    $root=Join-Path $env:USERPROFILE 'F15-FSC-Backups'
    $parent=[IO.Directory]::CreateDirectory($root)
    if($parent.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Use a local backup directory'}
    $dir=Join-Path $root ([DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')+'-'+[guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($dir)
    Write-Host "Reading both FSC stores twice. Local destination $dir"
    $raw=Join-Path $dir 'transfer.partial'
    $command=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'fsc-read.txt')).Trim()
    Invoke-F15Remote $command $raw
    $file=[IO.File]::OpenRead($raw)
    $sums=@()
    function Read-Header {
        $line=''
        while(($c=$file.ReadByte()) -ne 10){
            if($c -lt 32 -or $c -gt 126 -or $line.Length -gt 40){throw 'Invalid FSC framing'}
            $line+=[char]$c
        }
        return $line
    }
    try {
        $i=0
        foreach($name in @('pers_NBTCarHUSwt','SWT')){
            $node=@('OMAP','KISS')[$i]
            $i++
            $header=Read-Header
            if($node -eq 'KISS'){
                # KISS has no wc. The last record has two copies, NEXT2 LF and END2 LF.
                if($header -cne 'F15FSC1 KISS PAIR'){throw 'Missing KISS record'}
                $pair=$file.Length-$file.Position-11
                if($pair -le 0 -or $pair%2 -or $pair -gt 134217728){throw 'Invalid SWT pair size'}
                $size=[int]($pair/2)
            }else{
                if($header -cnotmatch '^F15FSC1 OMAP ([1-9][0-9]{0,7})$'){throw 'Missing OMAP record'}
                $size=[int]$Matches[1]
            }
            if($size -gt 67108864){throw 'Unexpected FSC file size'}
            $buf=New-Object byte[] $size
            $path=Join-Path $dir $name
            foreach($pass in 1,2){
                if($node -eq 'KISS' -and $pass -eq 2 -and (Read-Header) -cne 'NEXT2'){throw 'Invalid SWT midpoint'}
                $pos=0
                while($pos -lt $size){
                    $n=$file.Read($buf,$pos,($size-$pos))
                    if(!$n){throw 'Short FSC read'}
                    $pos+=$n
                }
                if($pass -eq 1){
                    $valid=$false
                    foreach($b in $buf){if($b -ne 0 -and $b -ne 255){$valid=$true;break}}
                    if(!$valid){throw 'Blank FSC store'}
                    [IO.File]::WriteAllBytes("$path.partial",$buf)
                }else{
                    $sha=[Security.Cryptography.SHA256]::Create()
                    try {$digest=[BitConverter]::ToString($sha.ComputeHash($buf)).Replace('-','').ToLowerInvariant()}
                    finally {$sha.Dispose()}
                    if((Get-F15Digest "$path.partial") -ne $digest){throw 'FSC reads differ'}
                    $sums+="$digest  $name"
                }
            }
            if((Read-Header) -cne "END$i"){throw 'Invalid FSC record end'}
        }
        if($file.Position -ne $file.Length){throw 'Unexpected trailing data'}
    } finally {$file.Dispose()}
    foreach($name in @('pers_NBTCarHUSwt','SWT')){
        $path=Join-Path $dir $name
        [IO.File]::Move("$path.partial",$path)
    }
    [IO.File]::WriteAllLines((Join-Path $dir 'SHA256SUMS'),[string[]]$sums,[Text.Encoding]::ASCII)
    [IO.File]::Delete($raw)
    [IO.File]::WriteAllLines((Join-Path $dir 'COMPLETE.txt'),[string[]]@('F15 v1.1.0 raw FSC snapshot (two matching reads). Keep private.','hu-omap /var/opt/sys/persistence/early/pers_NBTCarHUSwt','KISS /var/opt/sys/persistence/kiss/SWT','Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations. Option 7 saves raw stores. E-Sys cannot import those files directly. Raw restoration is unproven.'))
    Write-Host "Both FSC stores verified at $dir. Keep private. Restore unproven. Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations. E-Sys cannot import raw snapshots directly."
}

function Install-F15([string]$Version,[bool]$Apply) {
    Test-F15Files
    if (!(Test-Path -LiteralPath $ssh)){throw 'Windows OpenSSH Client is required.'}
    $id=[guid]::NewGuid().ToString('N').Substring(0,12)
    $dir=Join-Path $archive ("{0}-{1}-{2}" -f (Get-Date -Format yyyyMMdd-HHmmss),$Version,$id)
    [void][IO.Directory]::CreateDirectory($dir)
    if($Apply){Save-F15Fsc}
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
    Write-Host "Staging CarPlay Plus in $stage and comparing every byte."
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
    if($Action -in @('install','dryrun')){$run+=' --setup-mode upgrade'}
    $cleanup="rm -rf $stage"
    $dry=Join-Path $dir 'dry-run.log'
    $finish='exit $rc'
    if (!$Apply){$finish="$cleanup; "+$finish}
    Write-Host 'Running the original on-unit dry run.'
    Invoke-F15Node ($run+' --dry-run </dev/null 2>&1; rc=$?; '+$finish) $dry
    $plan=[IO.File]::ReadAllText($dry)
    Write-Host $plan
    if (!$plan.Contains("F15 profile $script:profile ") -or !$plan.Contains('DRY RUN: all checks passed.') -or !$plan.Contains('librghook-most.so')){throw 'Dry run did not confirm MOST and success'}
    if (!$Apply){
        if($GuardUpgrade){Write-Host "DRY RUN ONLY. No installation or reboot. Snapshot and plan in $dir"}
        return
    }
    if ((Read-Host "Park, stable power, CarPlay disconnected, no xDrive coding in progress. Type YES to install $script:profile") -ine 'YES') {
        Write-Host 'Cancelled. Cleaning up staged files.'
        Invoke-F15Node $cleanup
        return
    }
    $report=Join-Path $dir 'install.log'
    Write-Host "Installing CarPlay Plus. Keep power and ENET connected. Report at $report"
    Invoke-F15Node ($run+' </dev/null 2>&1; rc=$?; '+$cleanup+'; exit $rc') $report
    $result=[IO.File]::ReadAllText($report)
    Write-Host $result
    if (!$result.Contains('SUCCESS: install completed. Previous files:')){throw 'Installation unconfirmed. Inspect install.log before retrying.'}
    Write-Host 'Installer reported success. Reading installed library and cluster setting.'
    $actual=Join-Path $dir 'installed.so'
    Invoke-F15Node ('cd '+$settings+' && [ "$(cat cluster)" = most ] && cat '+$plugin+'/librghook.so') $actual
    $wanted=($parts | Where-Object {$_.Path -like '*/librghook-most.so'}).Hash
    if ((Get-F15Digest $actual) -ne $wanted){throw 'Installed library differs. Do not drive using this guidance.'}
    if($Apply){
        $installed=Join-Path $dir 'startup-readback.bin'
        Invoke-F15Node "cd $plugin && cat boot.sh restart.sh" $installed
        $readback=[IO.File]::ReadAllBytes($installed)
        $offset=0
        foreach($name in @('boot.sh','restart.sh')){
            $bytes=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot ($parts | Where-Object {$_.Path -like "*/$name"}).Path))
            for($j=0;$j -lt $bytes.Length;$j++){
                if($offset -ge $readback.Length -or $readback[$offset] -ne $bytes[$j]){throw "Startup readback failed for $name"}
                $offset++
            }
        }
        if($offset -ne $readback.Length){throw 'Unexpected startup readback length'}
        Write-Host 'Both startup scripts verified on disk. Check option 2 after a normal sleep and wake cycle.'
    }
    Set-FirstCalibration
    Write-Host "Verified $script:profile on disk. Reconnect CarPlay and check guidance while parked."
}

function Save-F15Log($Label) {
    [void][IO.Directory]::CreateDirectory($folder)
    $base=Join-Path $folder ("{0}-{1}-{2}" -f $Label,(Get-Date -Format yyyyMMdd-HHmmss),([guid]::NewGuid().ToString('N').Substring(0,8)))
    Invoke-F15Remote "echo --- SETTINGS ---; for f in hud_f15_profile hud_car cluster hud_guidance hud_debug debug_log hud_inst hud_layout hud_box hud_text_handles hud_handles hud_street_width hud_street_format hud_street_format_seen safe_mode boot_strikes boot_pending hud_boot_pending; do echo -n `$f=; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/`$f 2>/dev/null || echo unset; echo; done; echo --- BOOT-GUARD ---; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/boot_guard.log.old 2>/dev/null || :; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/boot_guard.log 2>/dev/null || :; echo; echo --- PREVIOUS ---; on -f hu-omap cat /var/iap/rghook.log.prev 2>/dev/null || :; echo; echo '--- CURRENT ---'; on -f hu-omap cat /var/iap/rghook.log" "$base.partial"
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
        if ($last) {Write-Host ($last -replace '^\S+ ','')}
    }
    if (!$n -and !$standard) {Write-Warning 'No recognized current records. Check debug logging and CarPlay.'}
    elseif (!$h) {Write-Warning 'No HUD function messages in the current segment.'}
}
function Set-FirstCalibration {
    Write-Host 'Installation complete. Checking calibration. If interrupted, select 8 (Complete Interrupted Setup).'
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
function Get-F15Guard([ValidateSet('status','safe','report')][string]$Operation) {
    $file=Join-Path $PSScriptRoot 'guard.sh'
    if ((Get-F15Digest $file) -ne ($payload | Where-Object {$_.Path -eq 'guard.sh'}).Hash) {throw 'Guard file mismatch'}
    $body=[IO.File]::ReadAllText($file).Replace("`r","")
    Invoke-F15Node "operation=$Operation`n$body"
}
function Invoke-F15Action($Choice) {
    if($Choice -in @('first','firstplan','resume','install','dryrun','rollback')){
        Write-Host 'F15 in Park, stable power, ENET, no coding, CarPlay disconnected.'
        Write-Host 'Road-tested on 6WA without windshield HUD. Base requires a compatible MOST navigation display.'
        if($Choice -in @('first','install','rollback')){
            Write-Warning 'Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations.'
            Write-Host 'Option 7 saves raw stores. E-Sys cannot import those files directly. Raw restoration is unproven.'
            Write-Host 'BimmerCode backs up coding only. If that is your only backup, cancel and export FSCs separately with E-Sys.'
            Write-Host 'Have you completed a separate FSC backup and saved your coding for this car?'
            while ($true) {
                $answer=Read-Host 'Type YES to confirm or N to cancel, then press Enter'
                if ($null -eq $answer) {return}
                $answer=$answer.Trim()
                if ($answer -ieq 'yes') {break}
                if ($answer -in @('n','no')) {Write-Host 'Installation cancelled. See FSC-BACKUP.md before continuing.';return}
                Write-Host 'Please enter YES or N.'
            }
        }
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
        $script:renderer='Current/librghook-most.so'
        if($script:profile -notin @('6wa','6wa_nohud')){
            if($Choice -eq 'rollback'){throw 'Prior custom build is 6WA only'}
            $script:renderer='Standard/librghook-most.so'
        }
        Write-Host "Selected $script:profile"
    }
    switch ($Choice) {
        'firstplan' {Install-F15 Current $false}
        'first' {Install-F15 Current $true}
        'resume' {
            Test-F15Files
            $dir=Join-Path $archive ([guid]::NewGuid().ToString())
            [void][IO.Directory]::CreateDirectory($dir)
            Backup-F15 $dir
            if((Read-Host 'Type RESUME to fill missing profile calibration only') -ceq 'RESUME'){Set-FirstCalibration}
        }
        'verify' {Test-F15Files}
        'dryrun' {Install-F15 Current $false}
        'install' {Install-F15 Current $true}
        'rollback' {Install-F15 Previous $true}
        'folder' {[void][IO.Directory]::CreateDirectory($folder); Invoke-Item -LiteralPath $folder}
        'fsc' {
            Write-Host 'Park with stable power. Disconnect CarPlay and close coding tools.'
            Test-F15Files
            Save-F15Fsc
        }
        'safe' {
            Write-Host 'Park with stable power, disconnect CarPlay and close coding tools.'
            Get-F15Guard status
            if((Read-Host 'Skip plugin links on next startup. No reboot. Type SAFE or Enter to cancel') -ceq 'SAFE'){Get-F15Guard safe}
        }
        'check' { Get-F15Guard report }
        'bmw' {Save-F15Log bmw}
        'carplay' {Save-F15Log carplay}
        'tiltlog' {Save-F15Log tilt}
        default {
            $bits=@{auto='000';tilt='001';lower='010';legacy='110'}[$Choice]
            if (!$bits) {throw 'Invalid layout'}
            if ((Read-Host "In Park, type $Choice to change HUD flags or Enter to cancel") -ne $Choice) {return}
            $cmd="on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu && echo $($bits[0]) > hud_v6c && echo $($bits[1]) > hud_e_lower && echo $($bits[2]) > hud_e7_tilt && cat hud_v6c hud_e_lower hud_e7_tilt'"
            $reply=Invoke-F15Remote $cmd
            if (($reply -replace '\s','') -ne $bits) {throw 'Layout unverified. Check settings before driving.'}
            Write-Host "Verified $Choice. Reconnect CarPlay in Park."
        }
    }
}
if ($Action -ne 'menu') {
    $script:reuse=$Action -in @('first','firstplan','install','dryrun','check','resume')
    try {Invoke-F15Action $Action} finally {Close-SetupChannel}
    return
}
$actions=@('exit','bmw','carplay','tiltlog','folder','check','auto','tilt','lower','legacy','verify','dryrun','install','rollback')
while ($true) {
    Write-Host @'

F15 MOST / custom tools 6WA only                 Use in Park
1  Save BMW Navigation    2  Save CarPlay    3  Save tilt test
4  Open logs              5  Check settings
6  Upright automatic            7  Rotation (default)
8  Lower distance         9  Legacy geometry    0  Exit
10 Verify package         11 Dry run
12 Upgrade MOST           13 Previous (6WA)
'@
    $key=Read-Host 'Choose'
    if (!$key -or $key -eq '0') {break}
    if ($key -match '^([1-9]|1[0-3])$') {
        try {Invoke-F15Action $actions[[int]$key]} catch {Write-Warning $_.Exception.Message}
    }
}
