#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CPA_SSH_OPTS="-o MACs=+hmac-sha1"
calibrate() {
  code="profile=$profile
$(cat calibrate.sh)"
  ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 -o ConnectTimeout=10 root@169.254.199.99 "on -f hu-omap /bin/ksh -c '$code'"
  echo 'Reconnect CarPlay and verify the route in Park. Keep the BACKUP folder.'
}
run_setup() {
  cat <<'MENU'
BMW F15 X5 CarPlay Plus   |   Guided setup v1.1.0-beta.7
Read START-HERE.txt first. Confirm F15, NBT Evo iDrive 6 and cluster type.
Only 6WA with factory HUD has been road-tested.

  1   Install or upgrade    Review a dry run before installing
  2   Status                Check the current head unit installation
  3   Resume calibration    Fill missing settings after a successful install
  4   Verify offline        Check package files without connecting to the car
  5   6WB windshield only   Show guidance on the HUD alone
  0   Exit                  Close setup without making changes

After the dry run, press Enter to cancel or type YES to install.
You may be prompted for SSH several times.
MENU
  printf 'Select 0-5: '
  read -r choice
  case "$choice" in 1|2|3|4|5) ;; *) return 0;; esac
  shasum -a 256 -c SHA256SUMS > /dev/null
  echo 'Package verified.'
  [ "$choice" != 4 ] || return 0
  command -v ssh >/dev/null
  echo 'Verify the SSH fingerprint against your car. Stop if different.'
  if [ "$choice" = 2 ]; then sh carplay-advanced.sh status; return; fi
  echo 'Park with stable power. Disconnect CarPlay and end coding.'
  echo 'Only 6WA + HUD road tested. Base requires a compatible MOST navigation display.'
  advanced=no
  if [ "$choice" = 5 ]; then
    advanced=yes
    echo '6WB windshield only. No cluster copy. 1 Install or upgrade    3 Resume'
    read -r choice
    case "$choice" in 1|3) ;; *) return 0 ;; esac
  fi
  echo 'Which instrument cluster is installed?  1 Base   2 6WA   3 6WB   (Enter cancels)'
  read -r equipment
  case "$equipment" in 1|2|3) ;; *) return 0 ;; esac
  echo 'Is a factory windshield HUD installed, even if switched off?  1 Yes   2 No'
  read -r windshield
  case "$equipment-$windshield" in
    1-1) profile=base_hud ;; 1-2) profile=base ;;
    2-1) profile=6wa ;; 2-2) profile=6wa_nohud ;;
    3-1) profile=6wb_hud ;; 3-2) profile=6wb ;;
    *) return 0 ;;
  esac
  if [ "$advanced" = yes ]; then
    [ "$profile" = 6wb_hud ] || { echo 'Requires 6WB with factory HUD.'; return 0; }
    profile=hud_only
  fi
  echo "Selected $profile"
  if [ "$choice" = 1 ]; then
    sh carplay-advanced.sh install --hud --cluster most --f15-profile "$profile" --dry-run
    printf 'Review above. For a successful iDrive 6 HUD-only MOST plan, type YES to install and fill missing calibration or Enter to quit: '
    read -r answer
    [ "$answer" = YES ] || return 0
    sh carplay-advanced.sh install --hud --cluster most --f15-profile "$profile" --yes
    calibrate
    return 0
  fi
  printf 'Only after confirmed installation success, type SET to fill missing profile settings: '
  read -r answer
  [ "$answer" = SET ] || return 0
  calibrate
}
trap 'rc=$?; if [ "$rc" != 0 ]; then echo "Stopped. Review the error and START-HERE.txt before retrying."; fi; if [ -t 0 ]; then printf "Press Enter to close. "; read -r end || :; fi' EXIT
run_setup
