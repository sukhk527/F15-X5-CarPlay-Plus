#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CPA_SSH_OPTS="-o MACs=+hmac-sha1"
calibrate() {
  code=$(cat calibrate.sh)
  ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 -o ConnectTimeout=10 root@169.254.199.99 "on -f hu-omap /bin/ksh -c '$code'"
  echo 'Reconnect CarPlay and verify the route in Park. Keep the BACKUP folder.'
}
run_setup() {
  printf '%s\n' 'BMW F15 X5 CarPlay Plus  |  Guided setup v1.1.0-beta.1 |  v1.0.0 plugin' \
   'Read START-HERE.txt first. Use only on F15 6WA with factory HUD and NBT Evo iDrive 6.' \
   '1  First install or upgrade (starts with a dry run)' '2  Status' '3  Resume missing calibration after installation' '4  Verify offline' '0  Exit'
  printf 'Select 0-4: '
  read -r choice
  case "$choice" in 1|2|3|4) ;; *) return 0;; esac
  shasum -a 256 -c SHA256SUMS > /dev/null
  echo 'Package verified.'
  [ "$choice" != 4 ] || return 0
  command -v ssh >/dev/null
  echo 'Verify the SSH fingerprint against your car. Stop if different.'
  if [ "$choice" = 2 ]; then sh carplay-advanced.sh status; return; fi
  printf 'Park, stable power, ENET, no coding and CarPlay disconnected. Confirm F15 with factory HUD and 6WA by typing 6WA: '
  read -r profile
  [ "$profile" = 6WA ] || return 0
  if [ "$choice" = 1 ]; then
    sh carplay-advanced.sh install --hud --cluster most --dry-run
    printf 'Review above. For a successful iDrive 6 HUD-only MOST plan, type YES to install and fill missing calibration or Enter to quit: '
    read -r answer
    [ "$answer" = YES ] || return 0
    sh carplay-advanced.sh install --hud --cluster most --yes
    calibrate
    return 0
  fi
  printf 'Only after confirmed installation success, type SET to fill missing 6WA calibration (40 20 140 120): '
  read -r answer
  [ "$answer" = SET ] || return 0
  calibrate
}
trap 'rc=$?; if [ "$rc" != 0 ]; then echo "Stopped. Review the error and START-HERE.txt before retrying."; fi; if [ -t 0 ]; then printf "Press Enter to close. "; read -r end || :; fi' EXIT
run_setup
