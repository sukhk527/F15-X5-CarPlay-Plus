#!/bin/sh
set -eu
case "${1-}" in
 auto) a=0;b=0;c=0;;
 tilt) a=0;b=0;c=1;;
 lower) a=0;b=1;c=0;;
 legacy|v6c) a=1;b=1;c=0;;
 *) echo 'Choose auto, tilt, lower or legacy';exit 1;;
esac
ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 "on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu && echo $a > hud_v6c && echo $b > hud_e_lower && echo $c > hud_e7_tilt && cat hud_v6c hud_e_lower hud_e7_tilt'"
echo 'Reconnect CarPlay in Park.'
