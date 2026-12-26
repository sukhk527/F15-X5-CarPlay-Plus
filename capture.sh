#!/bin/sh
set -eu
umask 077
d="$HOME/Desktop/F15-HUD-Logs"
mkdir -p "$d"
case ${1:-drive} in bmw|carplay|drive) ;; *) echo "Use bmw or carplay"; exit 1;; esac
f=$(mktemp "$d/${1:-drive}-$(date +%Y%m%d-%H%M%S)-XXXXXX")
ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 'echo --- SETTINGS ---; for f in hud_f15_profile hud_car cluster hud_guidance hud_debug debug_log hud_inst hud_layout hud_box hud_text_handles hud_handles hud_street_width hud_street_format hud_street_format_seen safe_mode boot_strikes boot_pending hud_boot_pending; do echo -n $f=; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/$f 2>/dev/null || echo unset; echo; done; echo --- BOOT-GUARD ---; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/boot_guard.log.old 2>/dev/null || :; on -f hu-omap cat /var/opt/hmi/data/rw/carplaymenu/boot_guard.log 2>/dev/null || :; echo; echo --- PREVIOUS ---; on -f hu-omap cat /var/iap/rghook.log.prev 2>/dev/null || :
echo
echo "--- CURRENT ---"
on -f hu-omap cat /var/iap/rghook.log' > "$f" || { echo "SSH failed. Partial capture at $f"; exit 1; }
mv "$f" "$f.log"
echo "Saved $f.log"
LC_ALL=C awk '
{sub(/\r$/, "")}
/^--- SETTINGS ---$/ {cfg=1;next}
/^--- PREVIOUS ---$/ {cfg=0;next}
cfg && /^(hud_f15_profile|hud_car|safe_mode|boot_strikes)=/ {print}
/^--- CURRENT ---$/ {current=1;next}
!current {next}
/^V6(F1|E9) / {
  custom++; if (/lost=[0-9]+/) last=$3 " " $4 " " $5 " " $6
  if (/D3 NMEA /) gps++
  if (/D3 swap /) swaps++
  if (/D3 location packets=/) location=$0
  if (/junction 1 /) junction++
  if (/V6(F1|E9) lanes [1-9]/) active++
  sub(/^V6(F1|E9) start=[0-9]+ ms=[0-9]+ part=[0-9]+ seq=[0-9]+ lost=[0-9]+ /,"")
  tagged=1
}
{
  if (!tagged && /^(CarPlayMenu: HUD|RG 0x520|lanes [0-9]+|most:)/) standard++
  tagged=0
  if (/^CarPlayMenu: HUD .*fkt /) {
    h++
    if (/^CarPlayMenu: HUD out .*fkt 210 /) texts++
    if (/^CarPlayMenu: HUD out .*fkt 211 /) formats++
    if (/^CarPlayMenu: HUD in .*fkt 21[01] op [fF9] /) rejects++
    if (/^CarPlayMenu: HUD seen .*fkt 21d /) shapes++
    if (/^CarPlayMenu: HUD seen .*fkt 227 /) bars++
    if (/^CarPlayMenu: HUD out .*fkt 21d /) sent++
  }
  if (/^RG 0x520/) route++
  if (/^lanes [0-9]+[ :]/) lanes++
  if (/^CarPlayMenu: HUD: (picture box |drawing on HUDTerminal |cluster layout |car type |registry: HUDTerminal |no copies |copies to HUDTerminal |6WB: copies |handles|texts on street |layout probe:|first picture |6WB road icons |6WB street |text format |MOST registration refused|the picture buffer |no answer for the picture buffer |the cluster refused )/) print
}
END {
  print "Current | standard records",standard+0,"| tagged lines",custom+0,"| HUD",h+0,"| route",route+0,"| lane messages",lanes+0
  print "External shapes",shapes+0,"| bar updates",bars+0,"| outgoing shapes",sent+0
  print "Text writes",texts+0,"| format writes",formats+0,"| text/format refusals",rejects+0
  if (custom) {
    print "Tagged only | swaps",swaps+0,"| active lane records",active+0,"| junctions",junction+0,"| NMEA",gps+0
    if(last) print last
    if(location) print location
  }
  if(!custom && !standard){print "No recognized current records. Check debug logging and CarPlay.";exit 1}
  if(!h) print "No HUD function messages in the current segment."
}' "$f.log"
