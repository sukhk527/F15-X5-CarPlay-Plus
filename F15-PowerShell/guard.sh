# Executed on hu-omap by both launchers. No reboot or live relink.
D=/var/opt/hmi/data/rw/carplaymenu
P=/var/opt/hmi/data/rw/Plugins/CarPlayMenu
if [ "$operation" = report ]; then
    setting() {
        if [ -r "$D/$1" ]; then cat "$D/$1"; else echo Unknown; fi
    }
    switch_state() {
        case "$(setting "$1")" in 1) echo Enabled;; 0) echo Disabled;; *) echo Unknown;; esac
    }
    firmware=$(cat /opt/hmi/ID5/data/ro/version.txt 2>/dev/null) || firmware=
    unit=Unknown
    case "$firmware" in
        NBTEvo_ID5_2403_Release-ID5_2403-525-2403A-Build-1) unit="NBT Evo / iDrive 6 / 2403A";;
        NBTEvo_*) unit="$firmware";;
    esac
    profile=$(setting hud_f15_profile)
    expected=$profile
    case "$profile" in
        6wa) panel=6WA; glass=Yes;;
        6wa_nohud) panel=6WA; glass=No; expected=6wa;;
        base) panel=Base; glass=No; expected=auto;;
        base_hud) panel=Base; glass=Yes; expected=6wa;;
        6wb) panel=6WB; glass=No;;
        6wb_hud) panel=6WB; glass=Yes;;
        hud_only) panel=6WB; glass="Yes, windshield only";;
        *) panel=Unknown; glass=Unknown;;
    esac
    transport=$(setting cluster)
    [ "$transport" = most ] && transport=MOST
    echo "VEHICLE INFORMATION"
    echo "  Setup target          BMW F15 X5"
    echo "  Head unit software    $unit"
    echo "  Cluster (saved)       $panel"
    echo "  Windshield HUD (saved) $glass"
    echo "  Profile               $profile"
    echo "  Transport (saved)     $transport"
    hook=no
    grep -q "CarPlayMenu/boot.sh" /bin/start_screen.sh 2>/dev/null && hook=yes
    install="Incomplete or other setup"
    if [ -f "$P/hud_only" ] && [ -s "$P/librghook.so" ] && [ -s "$P/restart.sh" ] && [ -s "$P/boot.sh" ] && [ -s "$D/mm-ipod" ] && [ "$hook" = yes ]; then
        install="Files present"
    elif [ ! -d "$P" ] && [ ! -d "$D" ] && [ "$hook" = no ]; then
        install="No installation detected"
    fi
    cal="Check settings"
    box=$(setting hud_box)
    if [ "$panel" != Unknown ] && [ "$(setting hud_car)" = "$expected" ]; then
        if [ "$panel" = 6WA ]; then
            if [ "$box" = "40 20 140 120" ]; then cal="Matches ($box)"; fi
        elif [ ! -f "$D/hud_box" ]; then cal="Standard profile"; fi
    fi
    guidance=$(switch_state hud_guidance)
    echo "INSTALLATION STATUS"
    echo "  CarPlay Plus          $install"
    echo "  Guidance setting      $guidance"
    echo "  Calibration           $cal"
    echo "  Debug logging         $(switch_state debug_log)"
    guard="Unconfirmed"
    if [ "$hook" = yes ] && grep -q HSTABLE "$P/boot.sh" 2>/dev/null; then guard="Watcher installed"; fi
    strikes=$(setting boot_strikes)
    safe="Flag absent"
    [ -f "$D/safe_mode" ] && safe="Flag present"
    startup="No success record"
    if [ -f "$D/boot_pending" ] || [ -f "$D/hud_boot_pending" ] || [ -f "$D/restart_asked" ]; then
        startup=Pending
    elif grep -q "boot guard: the HMI ran 120 s, this boot counts as good" /dev/shmem/carplaymenu.log 2>/dev/null; then
        startup="120 s success logged"
    fi
    result="REVIEW SETTINGS"
    if [ "$safe" = "Flag present" ]; then result="SAFE MODE FLAGGED"
    elif [ "$install" != "Files present" ]; then result="$install"
    elif [ "$startup" = Pending ]; then result="PENDING - check again later"
    elif [ "$guard" = "Watcher installed" ] && [ "$strikes" = 0 ] && [ "$startup" = "120 s success logged" ] && [ "$unit" != Unknown ] && [ "$transport" = MOST ] && [ "$guidance" = Enabled ] && [ "$cal" != "Check settings" ]; then result="CHECKS PASSED"; fi
    echo "STARTUP PROTECTION"
    echo "  Boot guard            $guard"
    echo "  Startup evidence      $startup"
    echo "  Failed startup count  $strikes"
    echo "  Safe mode             $safe"
    echo "  Overall status        $result"
    exit 0
fi
if [ ! -f "$P/hud_only" ] || [ ! -f "$P/boot.sh" ] || [ ! -d "$D" ]; then
    echo "No complete HUD-only setup detected."
    [ "$operation" = status ] && exit 0
    exit 1
fi
if grep -q HSTABLE "$P/boot.sh"; then echo "HUD startup watcher present"; else echo "HUD startup watcher not detected"; fi
case "$operation" in
 status) ;;
 safe)
    [ "$(cat "$D/cluster")" = most ] && grep -q safe_mode "$P/boot.sh" || exit 1
    [ ! -L "$D/safe_mode" ] || exit 1
    if [ ! -f "$D/safe_mode" ]; then
        (set -C; echo 1 > "$D/safe_mode") || exit 1
    fi
    [ -f "$D/safe_mode" ] || exit 1
    echo "Safe mode requested for next startup. Current session unchanged. No reboot issued."
    ;;
 *) exit 1 ;;
esac
if [ -f "$D/safe_mode" ]; then echo "SAFE MODE flag present. Stop testing and save logs."; else echo "Safe mode flag absent"; fi
for f in boot_strikes boot_pending hud_boot_pending restart_asked; do
    echo -n "$f="
    if [ -f "$D/$f" ]; then cat "$D/$f"; else echo unset; fi
done
if [ -f /dev/shmem/carplaymenu.log ]; then
    grep "boot guard: the HMI" /dev/shmem/carplaymenu.log || :
fi
