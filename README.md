# BMW F15 X5 CarPlay Plus

Show Apple CarPlay turn-by-turn directions in the BMW F15 X5 instrument cluster and, where equipped, the factory head-up display (HUD). This fork of [st1ng/nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced) includes the upstream integration and guided installers for Windows and macOS. You only need this package.

**[Download v1.1.0 for Windows and macOS](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases/download/v1.1.0/CarPlayPlus-Setup-v1.1.0.zip)** · [All releases](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases)

[Installer previews](#installer-previews) · [Vehicle reports](#vehicle-reports) · [FSC backup](#fsc-backup-and-import) · [Boot guard](#boot-guard) · [Cluster selection](#choose-your-cluster) · [Install](#install) · [Capture logs](#capture-logs)

**Tested vehicle** — F15 X5 with NBT Evo iDrive 6 2403A, 6WA and **no factory windshield HUD**. The Windows upgrade succeeded. Both platforms returned matching vehicle reports and raw FSC backup hashes. The Mac upgrade passed its dry run. Full Mac upgrades, clean installations, factory HUD output, base and 6WB clusters still need vehicle testing. An F16 X6 with equivalent equipment may work, but compatibility is unconfirmed.

## New in v1.1.0

- **Boot guard** now monitors 6WA guidance startup and can skip plugin links after repeated unsuccessful starts. Existing users need to upgrade to install the updated watcher.
- **FSC backup** saves two verified raw snapshots of the activation stores, one file per store. Export individual FSCs separately before changing the head unit.
- **Vehicle Status** uses the same read-only checks on Windows and macOS. The two installers share menu numbers and labels.

## Installer previews

| Windows · Start-Windows.cmd | macOS · Start-Mac.command |
| --- | --- |
| ![Windows guided installer with options 1 to 8 and Exit](docs/setup/Windows-menu.png) | ![macOS guided installer with matching options](docs/setup/macOS-menu.png) |

Select an image to enlarge it. Open [the interactive walkthrough](docs/setup/Menus-v1.1.0.html) from the extracted folder to try both menus offline. The previews simulate setup without connecting to a vehicle.

## Vehicle reports

Choose **2 · Vehicle Status** on either laptop. These samples reproduce the reference X5 results after a normal sleep and wake cycle.

| Windows · Vehicle Status | macOS · Vehicle Status |
| --- | --- |
| ![Windows report showing 6WA without HUD and zero failed starts](docs/setup/Windows-report.png) | ![Mac report showing matching calibration and startup evidence](docs/setup/macOS-report.png) |

- **Vehicle information** identifies head-unit software. The vehicle target, cluster, HUD and transport reflect the setup target and saved choices. Verify these against the car’s actual equipment.
- **Installation status** checks key files, settings and calibration. The reference car uses `6wa_nohud`, MOST and `40 20 140 120`. A different profile can have different calibration.
- **Startup protection** shows the watcher, recorded startup evidence, failure count and safe-mode flag. `CHECKS PASSED` covers those checks only. Confirm real guidance in Park and check activation status separately.
- If startup is pending, let iDrive run for three minutes and check again. For missing evidence or conflicting settings, preserve the report and investigate before proceeding. If safe mode is flagged, follow [Boot guard](#boot-guard).

## FSC backup and import

### Back up your FSC activation codes before installing


> **Using BimmerCode?** BimmerCode can back up and restore ECU coding. It cannot export or restore FSC activations. If you only have a BimmerCode backup, cancel setup and export your FSCs separately with E-Sys or ask a BMW specialist.

> **Recovery requires a separate tool.** CarPlay Plus cannot restore FSC activations. For individual codes, use compatible vehicle-specific FSC files and certificates with a tool such as E-Sys or contact a qualified BMW specialist. **E-Sys cannot directly import the two raw files saved by option 7.** Restoring those files has not been validated.

[Upstream issue #122](https://github.com/st1ng/nbtevo-carplay-advanced/issues/122) describes activation loss on some vehicles, including F-series cars. Keep your original files private and avoid repeated restarts.

#### Export individual codes and certificates in E-Sys

1. Park with stable power, connect over ENET and identify the correct vehicle. In **Expert Mode → FSC-Extended**, enter **0x63**, select **Identify** and confirm **HU_NBT2**. Stop if a different ECU appears.
2. Run **GetStatus** and save the application numbers, upgrade indices and acceptance statuses privately.
3. For each accepted application, enter its application number and upgrade index. Use **GetFSC → Read → Save** where available. Give each export a unique name and compare your saved files with the inventory.
4. Save available certificates using **GetFSCCert** and **GetSigCert**. Avoid **StoreFSC** and **StoreFSCCert** during backup. They write to the head unit.
5. Save FA, SVT and head-unit coding separately. Keep a second private copy. If an export is unavailable, consult a BMW specialist before proceeding. Close E-Sys before launching setup.

#### What the installer verifies

Choose **7 · FSC Backup** with the car parked, stable power, ENET connected, CarPlay disconnected and coding tools closed. This read-only option works before installation. It reads each store twice in sequence, checks lengths and matching contents, and rejects empty or blank stores. Each source is limited to 64 MiB.

| Backup | Windows | macOS |
| --- | --- | --- |
| Raw FSC stores | `%USERPROFILE%\F15-FSC-Backups` | `~/F15-FSC-Backups` |
| Installer backups | `%USERPROFILE%\F15-HUD-Backups` | `BACKUP` in the extracted folder |

Keep the entire timestamped folder containing **pers_NBTCarHUSwt**, **SWT**, **SHA256SUMS** and **COMPLETE.txt**. A partial folder or missing completion marker means the backup is incomplete. Stop if verification fails. The copies are unencrypted. Keep a second encrypted copy and never publish VINs, activation files, certificates or raw captures.

**Import limitations** — Matching hashes confirm repeatable reads. They cannot detect missing activations or pre-existing damage. Option 7 does not generate individual `.fsc` files or validate their acceptance. Never rename or copy raw stores back as a repair. If activations disappear, preserve earlier backups, avoid repeated reboots and consult a BMW specialist about compatible individual files and certificates. See the [FSC backup guide](FSC-BACKUP.md).

**Before an installation or upgrade**, both launchers ask whether you completed a separate FSC backup and saved your coding. Type `YES` to confirm or `N` to cancel, then press Enter. Blank or unrecognized answers repeat the question before SSH. This is your confirmation. Setup cannot inspect your E-Sys exports. It also requires a fresh verified raw snapshot before staging, then a separate `YES` after the dry run. A successful snapshot confirms consistent reads only.

## Boot guard

The startup watcher covers 6WA and isolates its 120-second stability check from the older menu timer on all guided profiles. The navigation binaries are unchanged. The reference X5 completed the 120-second startup check after upgrading. Recovery under failure conditions remains unproven.

6WA without a windshield HUD: choose 3 then 1 for an upgrade preview, then 2 for 6WA and 2 for No. An older 6wa marker can change to 6wa_nohud only during a confirmed upgrade with matching MOST renderer and calibration. The preview leaves the marker unchanged. The renderer still uses hud_car=6wa and hud_box=40 20 140 120. The Windows upgrade applied this correction on the reference X5.

Windows checks the installed renderer against the included current and previous 6WA files or the standard renderer for other profiles. Older profiles without an equipment marker are eligible only for the original 6WA with HUD calibration. Option 2 reads status. Option 6 followed by SAFE asks an installed HUD-only MOST plugin to skip its links on the next startup. It does not reboot or undo active links. If safe mode is set, stop testing, save logs and investigate.

### What boot guard monitors

The watcher checks for the same HmiMain3D process every 10 seconds. After 120 stable seconds it clears `hud_boot_pending`. If stability is never observed within about 15 minutes, the marker stays. Three consecutive uncleared starts trigger safe mode on the next startup. Short power cycles can count. Recognized installer and menu restarts reset the count. This protects startup only. A later crash or a fault before the hook runs can still require professional recovery.

**If iDrive keeps restarting**, avoid further forced restarts. With stable power and a reachable head unit, use option 2 and save the logs privately. If the flag is absent, option 6 can request safe mode. It also works with compatible older scripts that honor `safe_mode`. Leave the car to shut down normally. On the next normal startup, check option 2 again. Guided reinstall stops when the flag is present. Preserve backups and use the [uninstall procedure](#update-or-uninstall) once stable. If SSH is unavailable, the unit stays unstable or activations disappear, stop and seek BMW specialist assistance.

## Choose your cluster

Check the vehicle equipment list before starting. The installer asks two questions and uses the answers to select the files and settings. It cannot identify the physical cluster for you.

1. **Which instrument cluster is installed?** Choose **1** Base, **2** 6WA or **3** 6WB.
2. **Is a factory windshield HUD installed?** Choose **1** Yes or **2** No. If you normally switch the HUD off, still answer Yes if it is fitted.

| Cluster | Factory HUD | Answers | Saved profile | Expected behavior |
| --- | --- | --- | --- | --- |
| Base | No | 1 → 2 | `base` | Looks for a compatible MOST navigation display. Guidance may be unavailable. |
| Base | Yes | 1 → 1 | `base_hud` | Uses upstream analog HUD routing. Check the windshield and cluster separately. |
| **6WA** | **No** | **2 → 2** | `6wa_nohud` | Road-tested cluster graphics. The test car previously used the `6wa` label. |
| 6WA | Yes | 2 → 1 | `6wa` | Same cluster graphics. Windshield output awaits confirmation. |
| 6WB | No | 3 → 2 | `6wb` | Uses the digital cluster layout without a windshield copy. |
| 6WB | Yes | 3 → 1 | `6wb_hud` | Sends guidance to the digital cluster and copies it to the HUD. |

**6WB windshield only** — Start from main menu **5**, then choose 6WB and Yes. This selects `hud_only` and leaves out the cluster copy. Use the same submenu for interrupted calibration. The installer also uses the term *HUD-only installation* for guidance without an HMI patch. That installation mode applies to all six combinations, even cars without a windshield display.

### Base and 6WB

These profiles use the [upstream v1.5.5 MOST renderer](https://github.com/st1ng/nbtevo-carplay-advanced/tree/v1.5.5). Base has no dedicated graphics layout. Check whether factory BMW Navigation already shows directions before testing. A successful software installation cannot add missing display hardware. On Base with HUD, the internal setting `hud_car=6wa` selects upstream analog routing. It does not install the custom 6WA graphics.

On 6WB, the renderer hides road icons on the affected layout and shortens long street names to fit the available width. [Upstream testers confirmed this on an F36](https://github.com/st1ng/nbtevo-carplay-advanced/issues/98). F15 confirmation is pending. [Irregular distance updates reported on another F15 build](https://github.com/st1ng/nbtevo-carplay-advanced/issues/89#issuecomment-7736326034) remain unverified here.

### 6WA guidance preview

Both 6WA profiles use the F15 picture box `40 20 140 120`. During cruise, distance appears beside the upcoming maneuver above the direction marker. When lane guidance takes over, distance moves to the lower left. A countdown bar beside the junction shows the remaining approach. These previews illustrate 6WA only.

| Daytime · White | Nighttime · Amber |
| --- | --- |
| **Cruise**<br>![Daytime cruise. The distance and next turn appear above the current direction marker.](docs/cluster/cruise-day.png) | **Cruise**<br>![Nighttime cruise. The distance and next turn appear above the current direction marker.](docs/cluster/cruise.png) |
| **Lane guidance**<br>![Daytime lane guidance. The right lane is highlighted and the distance moves to the lower left.](docs/cluster/lanes-day.png) | **Lane guidance**<br>![Nighttime lane guidance. The right lane is highlighted and the distance moves to the lower left.](docs/cluster/lanes.png) |
| **Approaching a fork**<br>![Daytime approaching a fork. The junction fills the center and the bar on the left counts down.](docs/cluster/fork-day.png) | **Approaching a fork**<br>![Nighttime approaching a fork. The junction fills the center and the bar on the left counts down.](docs/cluster/fork.png) |

These are simulations. Download [preview.html](preview.html) and open the saved file locally to explore day and night colors, turns, lanes and roundabouts.

- **F15 layout.** The marker clears the odometer line. The next-turn cue sits apart from the lane arrows so it is easier to count lanes.
- **Intersection detail.** When the phone supplies branch angles, the display can show alternative roads alongside the highlighted route. The detailed approach can begin up to 800 m out during guidance phase 3. Other phases use 300 m.
- **Experimental marker rotation.** Recent GPS course changes can tilt the cruise marker by 15° or 30°. It can lag a bend. It returns upright at low speed or when valid samples stop. It does not measure steering angle.

## Install

### Before connecting

- Confirm **NBT Evo iDrive 6**, working CarPlay and authorized root SSH access over ENET at `169.254.199.99`. You need an ENET cable, OpenSSH Client, the head unit password and a trusted fingerprint for your own vehicle. This package does not activate CarPlay, enable SSH or change vehicle coding.
- The reference firmware is `NBTEvo_ID5_2403_Release-ID5_2403-525-2403A-Build-1`. Windows first installation checks the reference 2403A firmware and original files. Mac checks a broader set of builds. Stop if the firmware or installation plan is unexpected.
- Park with stable power, keep the head unit awake, disconnect CarPlay and close coding tools. Keep ENET connected until installation finishes. Changes affect head-unit startup. Preserve all backups.

### Get the package

[Download the Windows and macOS setup ZIP](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases/download/v1.1.0/CarPlayPlus-Setup-v1.1.0.zip). The ZIP contains both installers, the prebuilt plugin and the previews. Extract the entire folder to a new writable location. Read [START-HERE.txt](START-HERE.txt) before opening a launcher.

### Windows installation

1. Use 64-bit Windows 10 or 11 with Windows PowerShell 5.1 and OpenSSH Client. If needed, install **OpenSSH Client** from Windows Optional Features. No WSL or Git is required.
2. Right-click the ZIP, choose **Extract All**, open **CarPlayPlus** and double-click **Start-Windows.cmd**. Approve scripts only if you trust the download. Choose **4 · Verify Package** before connecting.
3. Reopen the launcher, connect ENET and choose **2**. If prompted to choose a wired adapter, select the one connected to the car. Confirm the SSH fingerprint against your own head unit before entering the password. Stop on a mismatch.
4. Follow [the shared installation steps](#install-or-upgrade). Expect two SSH logins during installation, including one for the binary upload. Keep the installer backups in your Windows user folder.

### macOS installation

1. In Finder, double-click the ZIP and open the extracted **CarPlayPlus** folder. Double-click **Start-Mac.command**. Terminal opens automatically. Use normal macOS approval controls for a trusted download and leave system protections enabled.
2. Choose **4 · Verify Package**. Reopen the launcher if it exits. Connect ENET and choose **2**. Verify the fingerprint against your own head unit before entering its password. Stop if it differs.
3. Follow [the shared installation steps](#install-or-upgrade). Setup normally shares one SSH login until the launcher exits. Copy the **BACKUP** folder to private storage before deleting the extracted folder.

### Install or upgrade

1. Complete the [separate FSC and coding backups](#fsc-backup-and-import). Close coding tools. Use **7** for a standalone raw snapshot if desired. Both launchers take another verified snapshot during a confirmed installation or upgrade.
2. On a clean unit choose **1 · First Installation**. For an existing compatible installation choose **3 → 1** to preview, then **3 → 2** to upgrade. For 6WB windshield-only output, start with **5**. Stop on a firmware mismatch, conflicting profile or safe-mode flag.
3. At the backup prompt type `YES` only if you have saved separate FSCs and coding. Choose your actual cluster and factory HUD equipment. For the reference X5 select **2 · 6WA**, then **2 · No**.
4. Review the dry run. Temporary files may be uploaded. Check iDrive 6, guidance with the HUD-only menu, MOST, the selected profile and free space. The term *HUD-only menu* describes the software mode even on a car without windshield HUD. At the final confirmation press **Enter** to cancel or type `YES` to install.
5. Keep power and ENET connected through calibration. Save the installer output. After a normal sleep and wake cycle, allow three minutes for iDrive and run **2 · Vehicle Status** again. If the connection drops, check status before retrying.

**Interrupted calibration** — Only after installation succeeded, select **8 · Complete Interrupted Setup** with the same equipment answers. For windshield-only mode choose **5 → 8**. Type `RESUME` to fill missing settings. Stop if the saved profile is absent or conflicts with the vehicle.

### Check guidance in iDrive

Reconnect CarPlay while parked. Start an Apple Maps route and check the maneuver, street and distance on each display. Cancel the route and confirm guidance clears. Follow road signs and the main navigation display if guidance differs. Have a passenger observe moving tests.

For the optional settings menu, restart iDrive while parked and open **Media/Radio → CarPlay Advanced Settings** from the BMW home screen. The menu requires BMW Apps (A4A) coding. Check **CarPlay directions in HUD**, leave **Car and HUD type** consistent with your selected profile and use **HUD effects → HUD debug log** for temporary diagnostics.

## How it works

The installer sets up a startup hook and a wrapper around `mm-ipod`. The selected MOST library reads CarPlay guidance from the iPhone and sends drawing and text commands to the car’s navigation display. The phone supplies maneuvers and lane recommendations. It cannot identify your actual lane. This integration displays guidance symbols and text. It does not project a live map or patch the iDrive 6 HMI executable.

## Capture logs

Enable debug logging if available. For a BMW comparison, keep CarPlay connected without a phone route. Run BMW Navigation, park and save the BMW log **before disconnecting**. End BMW guidance, reconnect CarPlay and repeat with Apple Maps. Use one capture per leg from the extracted project folder.

| Leg | Mac Terminal | Windows PowerShell |
| --- | --- | --- |
| BMW Navigation | `sh capture.sh bmw` | `.\F15.ps1 bmw` |
| CarPlay | `sh capture.sh carplay` | `.\F15.ps1 carplay` |

The helpers print the saved path. They capture selected settings, startup state and the previous and current raw logs when available. Counts cover only the current segment. Standard base and 6WB logs now report HUD traffic, route and lane messages, drawing requests, text writes and refusals. Tagged 6WA logs also include swaps, junction events and GPS counters. A drawing request alone cannot confirm what appeared on screen.

Disable debug logging after testing. Logs may include precise locations and destinations. Keep raw logs, passwords, VINs and backups private.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Installer stops on existing files | Keep the backup. Windows first install requires a clean unit. Select 3 for a compatible upgrade. |
| No directions on a base cluster | Compare native BMW Navigation and review terminal registration in the log. Some displays lack a compatible navigation surface. |
| 6WB text cuts off or updates lag | Note the road name length, distance, time and affected display. Standard logs lack precise timing. A passenger video can help. |
| No settings menu | Check BMW Apps coding and restart iDrive. Guidance takes effect on the next CarPlay connection. |
| `safe_mode=1` on any profile | Stop testing. Preserve backups and inspect `boot_guard.log` before reinstalling. |
| Existing settings conflict with the selected profile | Check the equipment list and previous installation. Manual `hud_inst` overrides block setup. Do not delete files to bypass a check. |

See [upstream changes and display diagnostics](docs/setup/Upstream-beta8.md) for the evidence behind each profile.

## Update or uninstall

For an update on either platform, extract the new release into a separate folder, retain the previous backups and verify with option 4, preview with 3 → 1 and upgrade with 3 → 2. Recheck saved settings after reconnecting.

For removal use macOS or Linux with the project folder and your backups.

To remove the plugin, choose **one** of the following while parked with stable power and CarPlay disconnected.

```sh
# Remove the installation and its settings
sh carplay-advanced.sh uninstall

# Alternatively, remove it but keep the settings for a later reinstall
sh carplay-advanced.sh uninstall --keep-config
```

Follow the restart prompt and check `sh carplay-advanced.sh status`. If an operation fails, preserve the installer output and backup directories. Avoid manually overwriting head-unit system files.

## Build and test

The prebuilt plugin is included. Developers rebuilding it need Zsh, Clang, LLD and the tools listed in [build.sh](build.sh). The build uses stand-in libraries and requires no BMW firmware files. Run from the project root on macOS or Linux.

```sh
./build.sh
python3 -m unittest discover -s tests
for check in tests/check_*.py; do python3 "$check"; done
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
