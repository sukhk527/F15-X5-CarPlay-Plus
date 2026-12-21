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
