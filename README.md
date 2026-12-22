# BMW F15 X5 CarPlay Plus

[![Download Latest Release](https://img.shields.io/badge/Download-Latest%20Release-176B41?style=for-the-badge&logo=github&logoColor=white)](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases/latest)

Apple CarPlay turn-by-turn guidance for the **BMW F15 X5 with NBT Evo, a base, 6WA, or 6WB instrument cluster, with or without a factory head-up display (HUD)**. This fork of [st1ng/nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced) adapts the navigation graphics to the F15 using comparisons with factory BMW Navigation, including driving logs, photos and video.

The BMW F16 X6 with the same NBT Evo and 6WA setup should also work, but compatibility remains unconfirmed.

**[Download guided setup for Windows and macOS](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases/download/v1.1.0-beta.7/CarPlayPlus-Setup-v1.1.0-beta.7.zip)** · v1.1.0-beta.7 prerelease · [Installation instructions](#install)

[Beta.7 changes, startup protection and cluster diagnostics](docs/setup/Upstream-beta7.md)

## Preview the installers

![Windows and macOS guided setup menus](docs/setup/Menus-beta7.png)

[Download the interactive walkthrough](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases/download/v1.1.0-beta.7/Menus-beta7.html) and open it in a browser. The demo runs offline and simulates the checks. It cannot read your car or install software. The same walkthrough is in `docs/setup/Menus-beta7.html` in the ZIP.

Try **1 → 2 → 1** for an F15 with a 6WA cluster and factory HUD. The first choice starts setup, the second selects the cluster, and the third confirms the windshield HUD.

> **Already running v1.0.0 on 6WA?** Keep your existing installation. Both 6WA choices retain the original V6F1 files, including the original startup scripts without the newer boot-loop guard. Only the F15 with 6WA and factory HUD is confirmed. Both launchers have been tested in simulation. Only 6WA with factory HUD has been road-tested. Windows first installation needs validation on a clean head unit.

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
| F15 X5, 6WA without HUD | Same graphics with automatic routing. Untested. |
| F15 X5, 6WB with or without HUD | Untested. Seeking volunteers. |
| F15 X5, base cluster with or without HUD | Untested. Seeking volunteers. |
| F16 X6, 6WA | Additional target. Vehicle confirmation pending. |

The reference head unit reported `NBTEvo_ID5_2403_Release-ID5_2403-525-2403A-Build-1` and iDrive 6. A matching model year alone does not establish compatibility. This guide covers the **HUD-only MOST** path. It does not activate CarPlay or enable SSH.

## Prerequisites

- Confirm the cluster and HUD options from the vehicle equipment list. Check that CarPlay already works and note what BMW Navigation shows in the cluster and windshield HUD.
- Use an ENET OBD-to-Ethernet cable and a computer with OpenSSH. Guided setup supports Windows and macOS. Linux users can follow the manual steps. The repository includes prebuilt libraries in `plugin/`.
- The head unit must already allow authorized root SSH access over ENET at `169.254.199.99`. Have the correct credentials and a trusted SSH fingerprint for **your own** head unit. Do not post either.
- The optional iDrive settings menu requires A4A apps coding. Directions take effect on the next CarPlay connection.
- Park, keep the ignition and head unit on, maintain stable power and disconnect CarPlay before installing. Close other coding and diagnostic sessions. Keep the cable connected until the installer finishes.

## Install

**One ZIP includes both launchers and the prebuilt plugin.** You do not need to install the upstream project first. The guided setup opens a console with numbered choices. You can complete it without copying commands or changing system settings manually.

1. Read the [compatibility table](#supported-software-and-hardware) and [prerequisites](#prerequisites). Confirm your cluster and HUD from the vehicle equipment list. The launcher cannot identify your physical cluster.
2. Open [Releases](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases) and find **v1.1.0-beta.7**. Under **Assets**, choose `CarPlayPlus-Setup-v1.1.0-beta.7.zip`. GitHub’s automatic source archives and the older v1.0.0 Windows upgrade kit use different instructions.
3. Extract the entire ZIP into a new, writable folder on your computer. Open **CarPlayPlus** and read **START-HERE.txt**. Keep all files together and preserve previous backups.
4. Double-click the launcher for your computer. **Option 4** checks the local files without connecting to the car. Run it first, then reopen the launcher when ready.

| | Windows 10 or 11 | macOS |
| --- | --- | --- |
| Extract | Right-click the ZIP → **Extract All** | Double-click the ZIP in Finder |
| Launch | **Start-Windows.cmd** | **Start-Mac.command** |
| First installation | **1** · First install | **1** · First install or upgrade |
| Existing installation | Use macOS for upgrades | **1** · First install or upgrade |
| Read settings or status | **2** | **2** |
| Verify offline | **4** | **4** |
| 6WB windshield only | **5** | **5** |
| Resume calibration after a successful install | **3** | **3** |

### Cluster profiles

Answer two questions using your vehicle equipment list.

1. Select your cluster (1 Base, 2 6WA, 3 6WB).
2. Select factory windshield HUD (1 Yes, 2 No). Choose Yes even if switched off.

6WA uses custom graphics and automatic terminal routing. Only 6WA with
factory HUD has been road tested. 6WB with HUD defaults to both displays.
Without HUD, 6WB uses cluster guidance. Base uses automatic detection
without HUD and analog HUD routing with HUD.

For 6WB windshield guidance alone, select the 6WB windshield-only option from
the main menu (option 5 on either platform), then confirm 6WB and HUD. Use the same
mode on resume or upgrade. Conflicting saved profiles or manual hud_inst
overrides stop installation. HUD-only installation means guidance without
an HMI patch and does not require a windshield display.

Base and 6WB profiles are experimental. They use the unchanged upstream MOST renderer
from commit f700dea235f363228d11362765a719434bff2965 (v1.5.5). Custom 6WA graphics,
motion controls and enhanced logging do not apply. Base has no dedicated
renderer. A compatible MOST HUDTerminal is required and some cars may show
nothing. Check native BMW guidance first. A successful install only confirms
software placement. Stop if the selected profile differs from the dry run.
Use the same selection for upgrades and resume. Never force a profile change.

### Windows

Use 64-bit Windows PowerShell 5.1 and the Windows OpenSSH Client. No WSL or Git is required. If prompted, approve the two downloaded setup scripts only if you trust the package. The launcher applies its PowerShell policy to this session only. Start with **Start-Windows.cmd**. The top-level `F15.ps1` is for diagnostics and layout controls.

- **First install** checks the reference iDrive 6 2403A firmware and original `mm-ipod` file. It stops if it finds an earlier installation. If you are unsure what is installed, first use **2** to inspect the settings.
- Windows guided setup is for first installs. If a check fails, keep the backups and investigate. Do not delete previous files to force a first install.

### macOS

Open **Start-Mac.command** in Finder. Terminal opens automatically. If macOS asks for approval, verify the source before using the normal macOS approval controls. Leave Gatekeeper enabled. The Mac launcher uses the original installer’s broader firmware checks. Compare the reported build with the [reference vehicle](#supported-software-and-hardware) before proceeding.

### Review and confirm

1. Park with stable power, connect ENET, end other coding sessions and disconnect CarPlay. Select the appropriate install option. Answer both equipment questions.
2. Verify the first SSH fingerprint against your own head unit. Stop on a mismatch. Enter the head unit password when prompted. Several prompts are normal.
3. Review the dry run. It can stage temporary files. Look for **iDrive 6**, **HUD-only**, **MOST**, sufficient space and a successful dry run. Stop on errors, unfamiliar firmware or unexpected HMI changes.
4. **At the installation prompt, press Enter to cancel or type `YES` to install.** Keep power and ENET connected until setup finishes. Preserve the backup folder shown below.
5. A first install fills missing profile calibration values. If calibration stops, the plugin may already be installed. Confirm installation success before using **3**. This option fills missing values and stops on conflicting values. Only on 6WA, review [calibration](#5-check-the-f15-calibration) before changing an existing setup.

| Backup location | What to keep |
| --- | --- |
| Windows | The entire `%USERPROFILE%\F15-HUD-Backups` folder, including the manifest, numbered files and logs |
| macOS | The entire `BACKUP` directory inside the extracted project |

### Check guidance while parked

Reconnect CarPlay, start an Apple Maps route and compare the turn and distance with your phone. Check the cluster and windshield HUD separately. Cancel the route and confirm the display clears. Restart iDrive while parked for the optional **Media/Radio → CarPlay Advanced Settings** menu on cars with BMW Apps (A4A).

If guidance disagrees with the road, follow road signs and the main navigation display. Have a passenger observe any moving tests.

## Manual installation for macOS and Linux

**6WA only. For base or 6WB use guided setup and skip manual calibration.** Skip this section if guided setup succeeded. These commands are an alternative for experienced users and Linux installations.

### 1. Download the fork

Choose **Code → Download ZIP** on [this fork](https://github.com/sukhk527/F15-X5-CarPlay-Plus), extract it and open a terminal in the directory containing `carplay-advanced.sh` and `plugin/`. Alternatively, use Git.

```sh
git clone https://github.com/sukhk527/F15-X5-CarPlay-Plus.git
cd F15-X5-CarPlay-Plus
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

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Launcher will not open | Extract all files to a local folder. Check OS approval prompts and Windows OpenSSH Client availability. Respect managed device restrictions. |
| Calibration stopped | Keep CarPlay disconnected. Check the installation log and review existing values before using option 3. |
| SSH times out | Check ignition, ENET adapter address, cable and authorized SSH access. |
| Directions are missing | Confirm the installation completed, reconnect CarPlay, start active guidance and check `sh carplay-advanced.sh status`. |
| Settings menu is missing | Check A4A coding and restart the head unit while parked. |
| Marker is offset or the old layout remains | Recheck the 6WA picture box and saved legacy switches in step 5. |
| No lane graphics | Check whether the phone actually shows lane recommendations for the maneuver. |
| Cluster and HUD differ | Record the result separately for each display. Do not force a different cluster profile. |

### Capture a comparison log

**Already running beta.6?** Extract beta.7 on your computer and use its capture tools. No head unit reinstall is needed. The helpers keep the previous and current raw logs together and summarize only the current segment. Standard records come from the upstream renderer used for base and 6WB. Tagged lines include extra 6WA diagnostics. Format counts do not identify hardware.

Lane messages are received data, not proof of a displayed lane. External shapes and bar updates count observed traffic. Outgoing shapes count drawing requests. GPS, swap and junction counts apply only to tagged logs.

Enable **HUD effects → HUD debug log** if available. For a BMW Navigation baseline, keep CarPlay connected without active phone guidance. For the CarPlay leg, end BMW guidance and start a phone route. **Park and save each leg before disconnecting CarPlay**. Reconnect between legs. Use only the command for the leg just completed.

```sh
sh capture.sh bmw
sh capture.sh carplay
```

The capture command prints the saved file path. On Windows use the separate top-level F15.ps1 diagnostics script with the bmw, carplay or folder action. Turn off debug logging after testing. Logs may contain exact locations and destinations. Keep them private.

## Update or uninstall

For an update on macOS, extract the new release into a separate folder, retain the previous backups and repeat verification, dry run and installation. Recheck saved settings after reconnecting.

Windows guided setup supports first installs and calibration recovery only. For removal use macOS or Linux with the project folder and your backups.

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

If you own an F15 X5 with a **6WB or base cluster**, please open a [new issue in this fork](https://github.com/sukhk527/F15-X5-CarPlay-Plus/issues/new) with **[Tester]** in the title. F16 X6 owners with 6WA are also welcome.

Include your model year, cluster type, iDrive version, whether you have a factory HUD and what BMW Navigation currently shows on each display. You can volunteer without installing anything. Use the experimental profile matching your hardware.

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
