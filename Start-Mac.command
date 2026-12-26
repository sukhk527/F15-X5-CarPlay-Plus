#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CPA_SSH_OPTS="-o MACs=+hmac-sha1"
unset CPA_SOCKET
session_dir=
begin_session() {
  session_dir=$(mktemp -d /tmp/f15.XXXXXXXX)
  export CPA_SOCKET="$session_dir/master"
  ssh -M -o ControlPersist=600 -S "$CPA_SOCKET" -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 -o ConnectTimeout=10 -fN root@169.254.199.99
  ssh -S "$CPA_SOCKET" -O check root@169.254.199.99
}
close_session() {
  if [ -n "$session_dir" ]; then
    ssh -S "$CPA_SOCKET" -O exit root@169.254.199.99 >/dev/null 2>&1 || :
    rmdir "$session_dir" 2>/dev/null || :
  fi
}
calibrate() {
  code="profile=$profile
$(cat calibrate.sh)"
  ssh -S "$CPA_SOCKET" -o BatchMode=yes -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 -o ConnectTimeout=10 root@169.254.199.99 "on -f hu-omap /bin/ksh -c '$code'"
  echo 'Reconnect CarPlay and verify the route in Park. Keep the BACKUP folder.'
}
guard_info() {
  code="operation=$1
$(cat F15-PowerShell/guard.sh)"
  ssh -S "$CPA_SOCKET" -o BatchMode=yes -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 -o ConnectTimeout=10 root@169.254.199.99 "on -f hu-omap /bin/ksh -c '$code'"
}
run_setup() {
  cat <<'MENU'
BMW F15 X5 CarPlay Plus   |   Guided setup v1.1.0
Read START-HERE.txt first. Windows requires iDrive 6 2403A.
Road-tested on 6WA without windshield HUD. First installs, factory HUD,
base and 6WB configurations remain experimental.

  1   First Installation            Check stock files and preview
  2   Vehicle Status                Check settings and startup
  3   Upgrade                       Preview or update an installation
  4   Verify Package                Check files offline
  5   Windshield HUD Only           6WB with factory HUD only
  6   Recovery                      Request safe mode on next startup
  7   FSC Backup                    Save both raw stores privately
  8   Complete Interrupted Setup    Finish calibration after install
  0   Exit                          Close setup

Review the dry run before installing. YES proceeds, Enter cancels.
Typical SSH logins per installation: Windows 2, macOS 1.
MENU
  printf 'Select 0-8: '
  read -r choice
  case "$choice" in 1|2|3|4|5|6|7|8) ;; *) return 0;; esac
  shasum -a 256 -c SHA256SUMS > /dev/null
  echo 'Package verified.'
  [ "$choice" != 4 ] || return 0
  command -v ssh >/dev/null
  echo 'Verify the SSH fingerprint against your car. Stop if different.'
  if [ "$choice" = 2 ]; then begin_session; guard_info report; return; fi
  echo 'Park with stable power. Disconnect CarPlay and end coding.'
  echo 'Road-tested on 6WA without windshield HUD. Base requires a compatible MOST navigation display.'
  if [ "$choice" = 7 ]; then
    begin_session
    sh backup-fsc.sh
    return 0
  fi
  if [ "$choice" = 6 ]; then
    begin_session
    guard_info status
    printf 'Skip plugin links on next startup. No reboot. Type SAFE or Enter to cancel: '
    read -r answer
    [ "$answer" = SAFE ] || return 0
    guard_info safe
    return 0
  fi
  advanced=no
  if [ "$choice" = 5 ]; then
    advanced=yes
    echo '6WB windshield only. No cluster copy. 1 First install    3 Upgrade   8 Complete Interrupted Setup'
    read -r choice
    case "$choice" in 1|3|8) ;; *) return 0 ;; esac
  fi
  mode=first
  preview=no
  if [ "$choice" = 3 ]; then
    mode=upgrade
    printf '1 Dry run only   2 Upgrade   0 Cancel: '
    read -r step
    case "$step" in 1) preview=yes ;; 2) ;; *) return 0 ;; esac
    choice=1
  fi
  if [ "$choice" = 1 ] && [ "$preview" = no ]; then
    echo 'Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations.'
    echo 'Option 7 saves raw stores. E-Sys cannot import those files directly. Raw restoration is unproven.'
    echo 'BimmerCode backs up coding only. If that is your only backup, cancel and export FSCs separately with E-Sys.'
    echo 'Have you completed a separate FSC backup and saved your coding for this car?'
    while true; do
      printf 'Type YES to confirm or N to cancel, then press Enter: '
      read -r answer || return 0
      case "$answer" in
        [Yy][Ee][Ss]) break ;;
        [Nn]|[Nn][Oo]) echo 'Installation cancelled. See FSC-BACKUP.md before continuing.'; return 0 ;;
        *) echo 'Please enter YES or N.' ;;
      esac
    done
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
    begin_session
    if [ "$preview" = no ]; then sh backup-fsc.sh; fi
    sh carplay-advanced.sh install --setup-mode "$mode" --hud --cluster most --f15-profile "$profile" --dry-run
    if [ "$preview" = yes ]; then echo 'Preview only. No installation or restart.'; return 0; fi
    printf 'Review above. For a successful iDrive 6 HUD-only MOST plan, type YES to install and fill missing calibration or Enter to quit: '
    read -r answer
    [ "$answer" = YES ] || return 0
    sh carplay-advanced.sh install --setup-mode "$mode" --hud --cluster most --f15-profile "$profile" --yes
    calibrate
    return 0
  fi
  printf 'Only after confirmed installation success, type RESUME to fill missing profile settings: '
  read -r answer
  [ "$answer" = RESUME ] || return 0
  begin_session
  calibrate
}
trap 'rc=$?; close_session; if [ "$rc" != 0 ]; then echo "Stopped. Review the error and START-HERE.txt before retrying."; fi; if [ -t 0 ]; then printf "Press Enter to close. "; read -r end || :; fi' EXIT
run_setup
