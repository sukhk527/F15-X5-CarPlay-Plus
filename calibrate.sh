set -e
cd /var/opt/hmi/data/rw/carplaymenu
[ "$(cat cluster)" = most ] && [ "$(cat hud_guidance)" = 1 ] && [ -f ../Plugins/CarPlayMenu/hud_only ] || exit 61
for f in hud_car hud_box; do
  [ ! -L "$f" ] || exit 62
  if [ -e "$f" ]; then
    [ -f "$f" ] || exit 62
    case "$f" in
      hud_car) [ "$(cat "$f")" = 6wa ] || exit 63 ;;
      hud_box) [ "$(cat "$f")" = "40 20 140 120" ] || exit 64 ;;
    esac
  fi
done
set -C
if [ ! -f hud_car ]; then echo 6wa > hud_car; fi
if [ ! -f hud_box ]; then echo 40 20 140 120 > hud_box; fi
[ "$(cat hud_car)" = 6wa ] && [ "$(cat hud_box)" = "40 20 140 120" ] || exit 65
echo CALIBRATED-6WA
