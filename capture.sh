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
awk '/^--- CURRENT ---/{c=1;next} c&&/^V6F1 /{v++;last=$0;if(/HUD .*fkt/)h++;if(/RG 0x520/)r++;if(/picture box/)print} END{print "Current V6F1 lines",v+0,"HUD",h+0,"route",r+0;split(last,a," ");print a[3],a[4],a[5],a[6];if(!v){print "No current V6F1 records. Check the active MOST build.";exit 1}if(!h)print "No HUD traffic yet. Check debug_log and the CarPlay connection."}' "$f.log"
awk '/^--- CURRENT ---/{c=1;next} c&&/^V6F1 /{if(/D3 location packets/)x=$0;if(/D3 NMEA /)n++;if(/D3 swap /)s++;if(/HUD seen .*fkt 227 /)b++;if(/HUD seen .*fkt 21d /)p++}END{print "External shapes",p+0,"bar updates",b+0,"CarPlay swaps",s+0,"NMEA",n+0;if(x)print x;if(!n)print "No recognized, checksum-valid navigation sentences in current segment."}' "$f.log"
