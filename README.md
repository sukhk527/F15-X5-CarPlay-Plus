# BMW F15 X5 CarPlay Cluster and HUD

[![Download Latest Release](https://img.shields.io/badge/Download-Latest%20Release-176B41?style=for-the-badge&logo=github&logoColor=white)](https://github.com/sukhk527/F15-X5-CarPlay-Cluster-and-HUD/releases/latest)

Apple CarPlay turn-by-turn guidance for the **BMW F15 X5 with NBT Evo, a 6WA instrument cluster and factory head-up display (HUD)**. This fork of [st1ng/nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced) adapts the navigation graphics to the F15 using comparisons with factory BMW Navigation, including driving logs, photos and video.

The BMW F16 X6 with the same NBT Evo and 6WA setup should also work, but compatibility remains unconfirmed.

**v1.0.0 · First public release.** The wider countdown bar was road-tested on the F15 X5. **6WB and base clusters are untested.** [Volunteer to test](#feedback-and-testers) before trying a different cluster.

[What it does](#what-it-does) · [Compatibility](#supported-software-and-hardware) · [Prerequisites](#prerequisites) · [Install](#install) · [Troubleshooting](#troubleshooting) · [Removal](#update-or-uninstall) · [Development](#build-and-test)

## What it does

### CarPlay Advanced Settings in iDrive

The original [nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced) project adds a **CarPlay Advanced Settings** menu to BMW’s NBT Evo head unit and brings iPhone turn-by-turn guidance to the instrument cluster and HUD. This fork includes that integration and adapts the graphics for the F15 X5. You only need to install this fork.

On supported iDrive 5 systems, the original full plugin also offers full-screen CarPlay and extra controller functions. This guide uses the **HUD-only installation** on iDrive 6, where full-screen and controller support depend on the car’s existing configuration.

**To open the menu**, park the vehicle and restart the head unit once after installation. From the BMW iDrive home screen, select **Media/Radio → CarPlay Advanced Settings**. If you’re in CarPlay, return to the BMW home screen first.

| Menu item | What to do |
| --- | --- |
| **CarPlay directions in HUD** | Enable turn-by-turn guidance, then start a route on your iPhone through CarPlay. |
| **Car and HUD type** | Choose **BMW 6WA cluster** for the reference F15. The other profiles in the menu have not been validated on this vehicle. |
| **HUD effects** | Choose an effect colour, try **Fill toward the turn** or **Blink near the turn**, or enable **HUD debug log** for troubleshooting. |
| **Restart CarPlay** | Apply guidance changes by starting a fresh CarPlay session. You can also disconnect and reconnect the phone. |
| **iDrive control → Touchpad** | On equipped iDrive 6 vehicles, adjust touchpad settings. Use **Restart to apply** when prompted. |

**If the menu is missing**, check that BMW Apps (A4A) is enabled. The menu requires A4A. Turn-by-turn guidance can still work without the menu. Reconnect CarPlay and start a route to check. For this fork’s picture alignment and GPS tilt settings, see [F15 calibration](#5-check-the-f15-calibration).

### How guidance appears on the F15

The iPhone supplies the maneuver, street, distance and available lane guidance. The plugin draws directions in the area used by BMW Navigation. The cluster and windshield HUD can show different information. This project focuses on guidance symbols and text, not a full map.

| Daytime · White | Nighttime · Amber |
| --- | --- |
| **Cruise**<br>![Daytime cruise. The distance and next turn appear above the current direction marker.](docs/cluster/cruise-day.png) | **Cruise**<br>![Nighttime cruise. The distance and next turn appear above the current direction marker.](docs/cluster/cruise.png) |
| **Lane guidance**<br>![Daytime lane guidance. The right lane is highlighted and the distance moves to the lower left.](docs/cluster/lanes-day.png) | **Lane guidance**<br>![Nighttime lane guidance. The right lane is highlighted and the distance moves to the lower left.](docs/cluster/lanes.png) |
| **Approaching a fork**<br>![Daytime approaching a fork. The junction fills the center and the bar on the left counts down.](docs/cluster/fork-day.png) | **Approaching a fork**<br>![Nighttime approaching a fork. The junction fills the center and the bar on the left counts down.](docs/cluster/fork.png) |

These are simulations. Download [preview.html](preview.html) and open the saved file locally to explore day and night colors, turns, lanes and roundabouts.

- **F15 layout.** The marker clears the odometer line. The next-turn cue sits apart from the lane arrows so it is easier to count lanes.
- **Intersection detail.** When the phone supplies branch angles, the display can show alternative roads alongside the highlighted route. The detailed approach can begin up to 800 m out during guidance phase 3. Other phases use 300 m.
- **Experimental marker rotation.** Recent GPS course changes can tilt the cruise marker by 15° or 30°. It can lag a bend. It returns upright at low speed or when valid samples stop. It does not measure steering angle.
- **Lane information.** The phone decides which lanes to recommend. The display cannot determine which lane the vehicle occupies. Guidance varies by app and route.

## Supported software and hardware

| Configuration | Status |
| --- | --- |
| F15 X5, 6WA, factory HUD, NBT Evo iDrive 6 | Road-tested with the wider countdown bar. |
| F15 X5, 6WB | Untested. Seeking volunteers. |
| F15 X5, base cluster | Untested. Seeking volunteers. |
| F16 X6, 6WA | Additional target. Vehicle confirmation pending. |

The reference head unit reported `NBTEvo_ID5_2403_Release-ID5_2403-525-2403A-Build-1` and iDrive 6. A matching model year alone does not establish compatibility. This guide covers the **HUD-only MOST** path. It does not activate CarPlay or enable SSH.

## Prerequisites

- Confirm the car has **6WA** from its equipment list. Check that CarPlay already works and note what BMW Navigation shows in the cluster and windshield HUD.
- Use an ENET OBD-to-Ethernet cable and a Mac or Linux computer with OpenSSH. Git is optional. The repository includes prebuilt libraries in `plugin/`.
- The head unit must already allow authorized root SSH access over ENET at `169.254.199.99`. Have the correct credentials and a trusted SSH fingerprint for **your own** head unit. Do not post either.
- The optional iDrive settings menu requires A4A apps coding. Directions take effect on the next CarPlay connection.
- Park, keep the ignition and head unit on, maintain stable power and disconnect CarPlay before installing. Close other coding and diagnostic sessions. Keep the cable connected until the installer finishes.

## Install

**Use one copy of the project.** This fork includes the installer from nbtevo-carplay-advanced. There is no need to install upstream first. If upgrading, keep your previous package and its entire `BACKUP/` directory. A fresh installation on another vehicle still needs validation.

### 1. Download the fork

Choose **Code → Download ZIP** on [this fork](https://github.com/sukhk527/F15-X5-CarPlay-Cluster-and-HUD), extract it and open a terminal in the directory containing `carplay-advanced.sh` and `plugin/`. Alternatively, use Git.

```sh
git clone https://github.com/sukhk527/F15-X5-CarPlay-Cluster-and-HUD.git
cd F15-X5-CarPlay-Cluster-and-HUD
```

Verify the files using the command for your computer. Stop if the manifest is missing, a file fails or this checkout still contains only upstream code.

```sh
# macOS
shasum -a 256 -c SHA256SUMS

# Linux
sha256sum -c SHA256SUMS
```

### 2. Connect over ENET

Connect the cable and wait for the wired adapter to acquire a link-local address in the `169.254.x.x` range. macOS normally handles this automatically. On Linux, select **Link-Local Only** for the wired adapter's IPv4 method if needed.

```sh
sh carplay-advanced.sh status
```

Verify the host fingerprint before accepting the first connection. Stop if it differs from your trusted record. Enter your password at the prompt. If the connection specifically reports **no matching MAC** and the head unit offers `hmac-sha1`, set the following option for this terminal and retry status. Avoid changing global SSH settings.

```sh
export CPA_SSH_OPTS='-o MACs=+hmac-sha1'
sh carplay-advanced.sh status
```

### 3. Review the installation plan

```sh
sh carplay-advanced.sh install --hud --cluster most --dry-run
```

The installer checks the files and firmware, stages the plugin and reports planned changes. A dry run can transfer temporary files. It does not activate the installation. Confirm the plan shows HUD-only guidance, MOST and sufficient space. Stop on errors, an unexpected head unit or an unexpected install mode.

### 4. Install and preserve the backup

```sh
sh carplay-advanced.sh install --hud --cluster most
```

Read the plan before confirming. The installer saves copies locally under `BACKUP/` and on the head unit. Keep the original files and the dated backup folders together. Wait for the completion summary. A restart is optional for directions and required for the menu to appear on A4A-equipped cars. To restart later while parked, run `sh carplay-advanced.sh restart`.

### 5. Check the F15 calibration

**Do this before reconnecting CarPlay.** The F15 adaptive layout requires `hud_car=6wa` and `hud_box=40 20 140 120`. The compiled fallback box starts at 55, so a fresh install may show a different layout. The following command prints and saves your current settings locally. Keep the file for reversal. Use a fresh filename each time.

```sh
mkdir -p BACKUP
snapshot="BACKUP/f15-settings-$(date +%Y%m%d-%H%M%S).txt"
ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 \
  "on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu || exit 1
  for f in cluster hud_car hud_box hud_v6a hud_v6c hud_e_lower hud_e7_tilt
  do
    echo \$f
    if test -f \$f; then cat \$f; else echo unset; fi
    echo
  done'" > "$snapshot" && cat "$snapshot"
```

Stop if the read fails, the cluster setting is not `most`, or the hardware is uncertain. If the two calibration values already match, skip the next command. **Only on a confirmed reference-style F15 6WA setup**, use this to set the two display values. It overwrites those two settings.

```sh
ssh -T -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 \
  "on -f hu-omap sh -c 'cd /var/opt/hmi/data/rw/carplaymenu && test x\$(cat cluster) = xmost && echo 6wa > hud_car && echo 40 20 140 120 > hud_box && cat hud_car hud_box'"
```

If `hud_v6a` is 1, a legacy override is active. Review the earlier configuration before changing it. With that override absent or off, choose one layout below and reconnect CarPlay. The default enables experimental tilt when no previous preference exists.

| Command | Result |
| --- | --- |
| `sh layout.sh tilt` | Adaptive layout with GPS tilt |
| `sh layout.sh auto` | Adaptive layout with an upright marker |
| `sh layout.sh lower` | Keep distance in the lower position |

### 6. Verify while parked

Start a route in Apple Maps. Compare the maneuver and distance with the phone. Check the cluster and HUD individually, then cancel the route and confirm the guidance clears. On an A4A-equipped car, look under **Media/Radio → CarPlay Advanced Settings** after restart. During moving tests, have a passenger observe. Follow road signs and the main navigation display if the guidance disagrees.

### Windows PowerShell

The root `F15.ps1` in the source tree handles logging and layout changes. **It is not the Windows installer.** The separate v1.0.0 PowerShell kit is for an existing, matching 6WA MOST installation on the reference firmware. It checks firmware and original file hashes. Never bypass a mismatch. For a first installation use the macOS/Linux procedure above.

If you have the separate kit, extract it and open PowerShell in `F15-PowerShell`. Review the script before unblocking it. Use Windows OpenSSH and run each command separately, stopping on errors.

```powershell
Unblock-File .\F15.ps1
.\F15.ps1 verify
.\F15.ps1 check
.\F15.ps1 dryrun
```
Only after the checks pass, run `.\F15.ps1 install` and confirm the build identifier shown by the installer. The installer and diagnostic logs retain their internal build identifiers. Reconnect CarPlay and repeat the parked checks. The kit's `.\F15.ps1 rollback` reinstalls the previous development build. It does not restore factory software.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| SSH times out | Check ignition, ENET adapter address, cable and authorized SSH access. |
| Directions are missing | Confirm the installation completed, reconnect CarPlay, start active guidance and check `sh carplay-advanced.sh status`. |
| Settings menu is missing | Check A4A coding and restart the head unit while parked. |
| Marker is offset or the old layout remains | Recheck the 6WA picture box and saved legacy switches in step 5. |
| No lane graphics | Check whether the phone actually shows lane recommendations for the maneuver. |
| Cluster and HUD differ | Record the result separately for each display. Do not force a different cluster profile. |

### Capture a comparison log

Enable **HUD effects → HUD debug log** if available. For a BMW Navigation baseline, keep CarPlay connected without active phone guidance. For the CarPlay leg, end BMW guidance and start a phone route. **Park and save each leg before disconnecting CarPlay**. Reconnect between legs. Use only the command for the leg just completed.

```sh
sh capture.sh bmw
sh capture.sh carplay
```

The capture command prints the saved file path. On Windows use `.\F15.ps1 bmw` or `.\F15.ps1 carplay`, then `.\F15.ps1 folder`. Turn off debug logging after testing. Logs may contain exact locations and destinations. Keep them private.

## Update or uninstall

For an update, extract the new release into a separate folder, retain the previous backups and repeat verification, dry run and installation. Recheck saved settings after reconnecting.

To remove the plugin, choose **one** of the following while parked with stable power and CarPlay disconnected.

```sh
# Remove the installation and its settings
sh carplay-advanced.sh uninstall

# Alternatively, remove it but keep the settings for a later reinstall
sh carplay-advanced.sh uninstall --keep-config
```

Follow the restart prompt and check `sh carplay-advanced.sh status`. If an operation fails, preserve the installer output and backup directories. Avoid manually overwriting head-unit system files.

## How it works

The HUD-only installer sets up a route-guidance wrapper for `mm-ipod` and the MOST library `librghook-most.so`. It receives iPhone guidance over iAP2 and draws polygons on the MOST HUDTerminal. This path uses a startup hook and file links without patching the HMI executable. It does not require an additional upstream installation.

## Build and test

The prebuilt plugin is included. Developers rebuilding it need Zsh, Clang, LLD and the tools listed in [build.sh](build.sh). The build uses stand-in libraries and requires no BMW firmware files. Run from the project root on macOS or Linux.

```sh
./build.sh
python3 -m unittest discover -s tests
python3 tests/check_v6b.py
python3 tests/check_v6d.py
```

See [release notes](RELEASE-NOTES.md) for GPS behavior and limitations. Offline tests cannot establish vehicle compatibility.

## Feedback and testers

If you own an F15 X5 with a **6WB or base cluster**, please open a [new issue in this fork](https://github.com/sukhk527/F15-X5-CarPlay-Cluster-and-HUD/issues/new) with **[Tester]** in the title. F16 X6 owners with 6WA are also welcome.

Include your model year, cluster type, iDrive version, whether you have a factory HUD and what BMW Navigation currently shows on each display. You can volunteer without installing anything. Wait for a build suited to your hardware before testing.

Please keep VINs, unedited driving logs, GPS coordinates, destinations and vehicle backups out of public issues.

## Credits and license

Thanks to [st1ng](https://github.com/st1ng) for creating [nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced), the NBT Evo CarPlay integration this fork builds on.

### Upstream contributors

- [ghackt](https://github.com/ghackt) fixed iAP2 connectivity, improved 6WB detection, windshield HUD support and text handling, and added firmware support, menu controls and the `check` action.
- [FreZZZeR](https://github.com/FreZZZeR) contributed `hud_box`, `hud_hide`, the F30 Build 66 scan and documentation.
- [Barlows](https://github.com/Barlows) added full-screen CarPlay support for 1607.
- [michalkulesza](https://github.com/michalkulesza) contributed support for build 1811.
- **tangshijiao** contributed Chinese menu and UTF-16 text support and helped identify 6WB clusters during setup.
- **drk9106** helped with F06 text fields and the iDrive 6 touchpad.
- **nedelcovicileo-gif** provided feedback on the F10 6WB cluster.

### Vehicle testing

Thanks to the owners who tested the upstream integration and shared logs, handle maps and files.

- **cfrogjump** (F25), **mrmilankd** (F31), **judirado-byte** and **jdog-35** (F32)
- **Barlows** (F20), **itstheodor** (F36) and **Sir-Gordon** (F06)
- **orionroad**, **F31-6MT**, **Zhilongluo**, **jskmsn-sketch** and **ONSS12**

### Projects and references

- **nanaisu** documented the HMI plugin interface, MOST/DSI client, HUD layout and Ethernet KOMBI routing in [NBT-AAD](https://github.com/Sq00ky/Supra-iDrive6-Android-Auto). The integration also uses its captured route graph.
- **Yalozo** developed [NBT-AAD USB Tools](https://github.com/Yalozo/nbt-aad-usb-tools), the basis for the installer’s pre-installation checks.
- [Mapbox Navigation SDK for iOS](https://github.com/mapbox/mapbox-navigation-ios) v0.40.0 supplied the ISC-licensed maneuver and lane drawings converted to HUD polygons.
- [ftojke/BMW-iDrive6-CarPlay-HUD](https://github.com/ftojke/BMW-iDrive6-CarPlay-HUD), [JayJay3071/nbt-android-auto](https://github.com/JayJay3071/nbt-android-auto), [luka-dev/mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi) and [f-io/LIVI](https://github.com/f-io/LIVI) shared findings and data formats that helped the upstream project.

### License

This fork retains the [PolyForm Noncommercial License 1.0.0](LICENSE) and the third-party terms in [NOTICE](NOTICE).
