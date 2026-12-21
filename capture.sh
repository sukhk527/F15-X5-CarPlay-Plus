#!/bin/sh
set -eu
umask 077
d="$HOME/Desktop/F15-HUD-V6F1-Logs"
mkdir -p "$d"
case ${1:-drive} in bmw|carplay|drive) ;; *) echo "Use bmw or carplay"; exit 1;; esac
f=$(mktemp "$d/${1:-drive}-$(date +%Y%m%d-%H%M%S)-XXXXXX")
ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 'on -f hu-omap cat /var/iap/rghook.log.prev 2>/dev/null || :
echo
echo "--- CURRENT ---"
on -f hu-omap cat /var/iap/rghook.log' > "$f" || { echo "SSH failed. Partial capture at $f"; exit 1; }
mv "$f" "$f.log"
echo "Saved $f.log"
LC_ALL=C awk '
{sub(/\r$/, "")}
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
    if (/^CarPlayMenu: HUD seen .*fkt 21d /) shapes++
    if (/^CarPlayMenu: HUD seen .*fkt 227 /) bars++
    if (/^CarPlayMenu: HUD out .*fkt 21d /) sent++
  }
  if (/^RG 0x520/) route++
  if (/^lanes [0-9]+[ :]/) lanes++
  if (/^CarPlayMenu: HUD: (picture box |drawing on HUDTerminal |cluster layout )/) print
}
END {
  print "Current | standard records",standard+0,"| tagged lines",custom+0,"| HUD",h+0,"| route",route+0,"| lane messages",lanes+0
  print "External shapes",shapes+0,"| bar updates",bars+0,"| outgoing shapes",sent+0
  if (custom) {
    print "Tagged only | swaps",swaps+0,"| active lane records",active+0,"| junctions",junction+0,"| NMEA",gps+0
    if(last) print last
    if(location) print location
  }
  if(!custom && !standard){print "No recognized current records. Check debug logging and CarPlay.";exit 1}
  if(!h) print "No HUD function messages in the current segment."
}' "$f.log"
